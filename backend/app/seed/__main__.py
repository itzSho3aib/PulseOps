"""PulseOps database seeder.

Generates realistic demo data with intentional operational patterns:
- some departments busier than others
- more no-shows for late-afternoon slots and for certain departments
- varied consultation durations per doctor
- queue congestion patterns
All analytics are computed from this data — nothing is hardcoded in the UI.

Run:  python -m app.seed            (full seed, refuses if data exists)
      python -m app.seed --if-empty (used by the docker entrypoint)
"""
import argparse
import random
import uuid
from datetime import date, datetime, time, timedelta, timezone
from pathlib import Path

from app.core.config import get_settings
from app.core.security import hash_password
from app.database.session import SessionLocal, engine
from app.models.appointments import Appointment, AppointmentStatusHistory
from app.models.documents import HospitalDocument
from app.models.enums import AppointmentStatus, BookingSource, DocumentStatus, DocumentType, RoleEnum
from app.models.hospital import Department, Hospital
from app.models.identity import HospitalUser, Permission, Role, User, UserRole
from app.models.notifications import Notification
from app.models.people import Doctor, Patient
from app.models.queue import Queue, QueueEntry
from app.models.scheduling import DoctorSchedule, DoctorTimeOff, ScheduleBreak
from app.permissions.registry import PERMISSIONS, ROLE_PERMISSIONS
from app.seed.pdfgen import make_pdf

random.seed(42)

DEMO_PASSWORD = "Password@123!"

DEPARTMENTS = [
    ("CARD", "Cardiology", "Heart and cardiovascular care.", 1.6),
    ("DERM", "Dermatology", "Skin, hair and nail conditions.", 1.2),
    ("ORTH", "Orthopedics", "Bones, joints and musculoskeletal care.", 1.3),
    ("PEDS", "Pediatrics", "Medical care for children.", 1.5),
    ("GEN", "General Medicine", "Primary care and general consultations.", 1.8),
    ("ENT", "Ear, Nose and Throat", "ENT conditions and care.", 0.8),
    ("NEUR", "Neurology", "Nervous system consultations.", 0.7),
    ("OPTH", "Ophthalmology", "Eye care and vision.", 0.9),
]

DEPARTMENT_TITLES = {
    "CARD": "Consultant Cardiologist",
    "DERM": "Consultant Dermatologist",
    "ORTH": "Consultant Orthopedic Surgeon",
    "PEDS": "Consultant Pediatrician",
    "GEN": "Family Medicine Consultant",
    "ENT": "ENT Consultant",
    "NEUR": "Consultant Neurologist",
    "OPTH": "Consultant Ophthalmologist",
}

DEPARTMENT_CONSULT_MINUTES = {
    "CARD": 25,
    "DERM": 20,
    "ORTH": 25,
    "PEDS": 20,
    "GEN": 15,
    "ENT": 20,
    "NEUR": 30,
    "OPTH": 20,
}

# The directory and booking flow must offer every department at every
# hospital. The explicit doctors below remain stable for existing demos; the
# seeder fills any missing department coverage from this deterministic pool.
EXTRA_FIRST_NAMES = [
    "Farida", "Omar", "Nada", "Sameh", "Yasmine", "Rania", "Hassan",
    "Tamer", "Dalia", "Sherif", "Salma", "Hany", "Mariam", "Adel",
    "Nour", "Kareem", "Aya", "Mostafa", "Laila", "Ziad", "Hoda",
    "Amr", "Rasha", "Khaled",
]

EXTRA_LAST_NAMES = [
    "Kamel", "El-Banna", "Sobhy", "El-Masry", "Farid", "Adel", "Allam",
    "Nabil", "Gad", "Fahmy", "Hegazy", "El-Din", "Hamed", "Salah",
    "Rashad", "Fouad", "Mansour", "Sabry", "Khalil", "Nagy", "Sami",
    "Tawfik", "Aziz", "Ragab",
]

DOCTOR_NAMES = {
    "Cairo General Hospital": [
        ("Dr. Ahmed Hassan", "CARD", "Senior Consultant Cardiologist", 30),
        ("Dr. Mona Zaki", "CARD", "Consultant Cardiologist", 20),
        ("Dr. Mahmoud Abdel Aziz", "DERM", "Consultant Dermatologist", 20),
        ("Dr. Nourhan Saeed", "PEDS", "Consultant Pediatrician", 20),
        ("Dr. Sherif Ekramy", "ORTH", "Consultant Orthopedic Surgeon", 25),
        ("Dr. Tarek Fahmy", "GEN", "Family Medicine Consultant", 15),
        ("Dr. Ibrahim Fawzy", "GEN", "General Practitioner", 15),
        ("Dr. Reham El-Sayed", "ENT", "ENT Specialist", 20),
        ("Dr. Hany Adel", "NEUR", "Consultant Neurologist", 30),
        ("Dr. Salma El-Gohary", "OPTH", "Ophthalmology Specialist", 20),
    ],
    "Al-Shifa International Hospital": [
        ("Dr. Youssef El-Sherif", "CARD", "Senior Consultant Cardiologist", 25),
        ("Dr. Dina Fouad", "DERM", "Dermatology Specialist", 20),
        ("Dr. Khaled El-Sawy", "ORTH", "Orthopedic Consultant", 25),
        ("Dr. Mai Ezz El-Din", "PEDS", "Pediatric Consultant", 20),
        ("Dr. Mostafa Shaban", "GEN", "Family Physician", 15),
        ("Dr. Heba Magdy", "NEUR", "Neurology Specialist", 30),
    ],
    "Nile Medical Center": [
        ("Dr. Amr Youssef", "CARD", "Cardiology Specialist", 30),
        ("Dr. Ramy Gamal", "DERM", "Dermatologist", 20),
        ("Dr. Nelly Karim", "PEDS", "Pediatrician", 20),
        ("Dr. Karim Abdel Aziz", "ORTH", "Orthopedic Specialist", 25),
        ("Dr. Amina Khalil", "NEUR", "Neurology Consultant", 30),
    ],
    "Alexandria Medical Group": [
        ("Dr. Hazem Imam", "CARD", "Cardiology Specialist", 25),
        ("Dr. Sara Mansour", "DERM", "Dermatology Specialist", 20),
        ("Dr. Mohamed Nagy", "ORTH", "Orthopedic Consultant", 25),
        ("Dr. Yasmin Sabri", "PEDS", "Pediatric Consultant", 20),
    ],
}

STAFF_SEED = {
    "Cairo General Hospital": [
        ("admin.cairo@pulseops.dev", "Mahmoud Salem", RoleEnum.HOSPITAL_ADMIN, None),
        ("manager.cardio.cairo@pulseops.dev", "Diana Ross", RoleEnum.DEPARTMENT_MANAGER, "CARD"),
        ("reception.tamer@pulseops.dev", "Tamer Refaat", RoleEnum.RECEPTIONIST, None),
        ("nurse.mariam@pulseops.dev", "Mariam Adel", RoleEnum.NURSE, None),
    ],
    "Al-Shifa International Hospital": [
        ("admin.alshifa@pulseops.dev", "Ahmed Radwan", RoleEnum.HOSPITAL_ADMIN, None),
        ("manager.cardio.alshifa@pulseops.dev", "Walid El-Amri", RoleEnum.DEPARTMENT_MANAGER, "CARD"),
        ("manager.derm.alshifa@pulseops.dev", "Salma El-Zahrani", RoleEnum.DEPARTMENT_MANAGER, "DERM"),
        ("reception.karim@pulseops.dev", "Karim Mostafa", RoleEnum.RECEPTIONIST, None),
        ("reception.lina@pulseops.dev", "Lina Haddad", RoleEnum.RECEPTIONIST, None),
        ("nurse.huda@pulseops.dev", "Huda Nasser", RoleEnum.NURSE, None),
        ("nurse.amal@pulseops.dev", "Amal Saeed", RoleEnum.NURSE, None),
    ],
    "Nile Medical Center": [
        ("admin.nile@pulseops.dev", "Nadia Kawash", RoleEnum.HOSPITAL_ADMIN, None),
        ("reception.omar@pulseops.dev", "Omar Diab", RoleEnum.RECEPTIONIST, None),
        ("nurse.sara.m@pulseops.dev", "Sara Mansour", RoleEnum.NURSE, None),
    ],
    "Alexandria Medical Group": [
        ("admin.alex@pulseops.dev", "Hossam Hassan", RoleEnum.HOSPITAL_ADMIN, None),
        ("reception.ali@pulseops.dev", "Ali Farag", RoleEnum.RECEPTIONIST, None),
        ("nurse.nour@pulseops.dev", "Nour El-Sherbini", RoleEnum.NURSE, None),
    ],
    "Giza Specialist Hospital": [
        ("admin.giza@pulseops.dev", "Rania Mostafa", RoleEnum.HOSPITAL_ADMIN, None),
        ("reception.giza@pulseops.dev", "Hazem Nabil", RoleEnum.RECEPTIONIST, None),
        ("nurse.giza@pulseops.dev", "Mona Ashraf", RoleEnum.NURSE, None),
    ],
    "Delta Medical Center": [
        ("admin.delta@pulseops.dev", "Sherif Kamal", RoleEnum.HOSPITAL_ADMIN, None),
        ("reception.delta@pulseops.dev", "Dina Samir", RoleEnum.RECEPTIONIST, None),
        ("nurse.delta@pulseops.dev", "Ahmed Fathy", RoleEnum.NURSE, None),
    ],
}

PATIENT_SEED = [
    ("patient.sara@pulseops.dev", "Sara Ahmed", "+201011111111", 1994, "female", "MedPlus", 0.10),
    ("patient.mohammed@pulseops.dev", "Mohammed Ali", "+201022222222", 1988, "male", "self_pay", 0.45),
    ("patient.fatima@pulseops.dev", "Fatima Zahra", "+201133333333", 2001, "female", "MedPlus", 0.08),
    ("patient.yousef@pulseops.dev", "Yousef Kareem", "+201244444444", 1975, "male", "AmanCare", 0.30),
    ("patient.noor@pulseops.dev", "Noor Abdullah", "+201055555555", 1999, "female", "self_pay", 0.20),
    ("patient.khalid@pulseops.dev", "Khalid Saad", "+201166666666", 1968, "male", "AmanCare", 0.35),
    ("patient.mariam@pulseops.dev", "Mariam Taha", "+201277777777", 1996, "female", "MedPlus", 0.12),
    ("patient.hassan@pulseops.dev", "Hassan Ibrahim", "+201088888888", 1983, "male", "self_pay", 0.40),
    ("patient.aisha@pulseops.dev", "Aisha Rahman", "+201199999999", 1992, "female", "MedPlus", 0.10),
    ("patient.zaid@pulseops.dev", "Zaid Marwan", "+201201010101", 2005, "male", "self_pay", 0.50),
    ("patient.laila@pulseops.dev", "Laila Fawzi", "+201011112111", 1980, "female", "AmanCare", 0.25),
    ("patient.bilal@pulseops.dev", "Bilal Anwar", "+201112122212", 1971, "male", "self_pay", 0.38),
]

HOSPITALS = [
    ("Cairo General Hospital", "CAIRO", "Ramses Street, Downtown", "Cairo", "Egypt",
     "+20-2-2578-0000", {"emergency_contact_phone": "123"}),
    ("Al-Shifa International Hospital", "SHIFA", "90th Street North, 5th Settlement", "Cairo", "Egypt",
     "+20-2-2810-0000", {"emergency_contact_phone": "123"}),
    ("Nile Medical Center", "NILE", "Corniche El Nile, Maadi", "Cairo", "Egypt",
     "+20-2-2358-0000", {"emergency_contact_phone": "123"}),
    ("Alexandria Medical Group", "ALEX", "Tariq El Horreya, Smouha", "Alexandria", "Egypt",
     "+20-3-420-0000", {"emergency_contact_phone": "123"}),
    ("Giza Specialist Hospital", "GIZA", "Pyramids Road, Giza", "Giza", "Egypt",
     "+20-2-3387-0000", {"emergency_contact_phone": "123"}),
    ("Delta Medical Center", "DELTA", "El-Gaish Street, Mansoura", "Mansoura", "Egypt",
     "+20-50-230-0000", {"emergency_contact_phone": "123"}),
]

POLICY_DOCUMENTS = {
    "Visit Instructions.pdf": (DocumentType.VISIT_INSTRUCTIONS.value, [
        ["Visit Instructions", "",
         "1. Please arrive 15 minutes before your appointment time.",
         "2. Bring a valid ID and your insurance card.",
         "3. Check in at the kiosk or reception desk on the ground floor.",
         "",
         "What to bring:",
         "- National ID or Passport",
         "- Insurance card (if insured)",
         "- Previous test results relevant to your visit",
         "- List of current medications",
         "",
         "Late arrivals: patients more than 20 minutes late may be",
         "rescheduled to the next available slot."],
    ]),
    "Required Documents.pdf": (DocumentType.REQUIRED_DOCUMENTS.value, [
        ["Required Documents", "",
         "For a standard outpatient appointment you need:",
         "1. Government-issued ID (National ID or Passport).",
         "2. Valid insurance card, if you are insured.",
         "3. Referral letter from a GP, only for specialist visits",
         "   covered by insurance plans that require referrals.",
         "",
         "For children: bring the vaccination record booklet.",
         "",
         "Self-paying patients do not need an insurance card but",
         "must register at reception before the visit."],
    ]),
    "Cancellation Policy.pdf": (DocumentType.CANCELLATION_POLICY.value, [
        ["Cancellation Policy", "",
         "Appointments can be cancelled free of charge up to 4 hours",
         "before the scheduled time through the app or by phone.",
         "",
         "Repeated no-shows (3 or more in 6 months) may limit online",
         "booking privileges and require phone booking instead.",
         "",
         "Cancelled appointments release the slot immediately for",
         "other patients."],
    ]),
    "Emergency Policy.pdf": (DocumentType.EMERGENCY_POLICY.value, [
        ["Emergency Policy", "",
         "If you have a medical emergency, do NOT wait for an",
         "appointment. Go directly to the Emergency Department or",
         "call the emergency number listed by the hospital.",
         "",
         "Emergency Department is open 24 hours, 7 days a week.",
         "",
         "Signs that need urgent care include chest pain with",
         "breathing difficulty, heavy bleeding, loss of consciousness,",
         "stroke signs and severe allergic reactions."],
    ]),
    "Insurance Guide.pdf": (DocumentType.INSURANCE.value, [
        ["Insurance Guide", "",
         "We work with the following insurance networks:",
         "- MedPlus: direct billing for outpatient clinics.",
         "- AmanCare: direct billing, copay 20% for specialists.",
         "",
         "Self-pay patients receive a 15% discount on consultation",
         "fees when booking through the mobile app."],
    ]),
}

# (weekday, start, end, slot_minutes, break_start, break_end)
SCHEDULE_TEMPLATES = [
    (0, time(9, 0), time(14, 0), None, time(11, 0), time(11, 30)),
    (2, time(9, 0), time(14, 0), None, time(11, 0), time(11, 30)),
    (4, time(13, 0), time(18, 0), None, time(15, 0), time(15, 30)),
]


def _create_user(db, email, full_name, password=DEMO_PASSWORD, phone=None, role_patient=False):
    user = User(email=email, full_name=full_name, phone=phone,
                password_hash=hash_password(password))
    db.add(user)
    db.flush()
    if role_patient:
        db.add(UserRole(user_id=user.id, role_name=RoleEnum.PATIENT.value))
    return user


def seed_permissions(db):
    for code, description in PERMISSIONS.items():
        db.add(Permission(code=code, description=description))
    for role_enum, perms in ROLE_PERMISSIONS.items():
        role = Role(name=role_enum.value, description=f"{role_enum.value} role")
        role.permissions = db.query(Permission).filter(Permission.code.in_(perms)).all()
        db.add(role)
    db.flush()


def seed_hospitals(db):
    hospital_ids = {}
    department_ids = {}
    for name, code, address, city, country, phone, settings in HOSPITALS:
        hospital = Hospital(
            name=name, code=code, address=address, city=city, country=country,
            phone=phone, email=f"info@{code.lower()}.pulseops.dev",
            timezone="Africa/Cairo", is_active=True,
            settings={"emergency_contact_phone": settings.get("emergency_contact_phone"),
                      "reminder_hours": 2, "checkin_window_minutes": 120, "walkin_enabled": True},
        )
        db.add(hospital)
        db.flush()
        hospital_ids[name] = hospital.id
        for dept_code, dept_name, description, _busy in DEPARTMENTS:
            department = Department(
                hospital_id=hospital.id, name=dept_name, code=dept_code,
                description=description, location=f"Floor {random.randint(1, 3)}",
            )
            db.add(department)
            db.flush()
            department_ids[(name, dept_code)] = department.id
    return hospital_ids, department_ids


def seed_staff(db, hospital_ids, department_ids):
    for hospital_name, staff in STAFF_SEED.items():
        hospital_id = hospital_ids[hospital_name]
        for email, full_name, role, dept_code in staff:
            user = _create_user(db, email, full_name)
            db.add(HospitalUser(
                user_id=user.id, hospital_id=hospital_id, role_name=role.value,
                department_id=department_ids.get((hospital_name, dept_code)) if dept_code else None,
            ))


def _generated_doctor_name(index: int, used_names: set) -> str:
    """Stable, human-looking name for coverage doctors (no random collision)."""
    first_count = len(EXTRA_FIRST_NAMES)
    last_count = len(EXTRA_LAST_NAMES)
    for offset in range(first_count * last_count):
        cursor = index + offset
        candidate = (
            f"Dr. {EXTRA_FIRST_NAMES[cursor % first_count]} "
            f"{EXTRA_LAST_NAMES[(cursor // first_count) % last_count]}"
        )
        if candidate not in used_names:
            return candidate
    raise RuntimeError("Doctor name pool exhausted")


def _doctor_specs():
    """Existing demo doctors plus deterministic coverage for every department."""
    specs = []
    used_names = {
        name
        for doctors in DOCTOR_NAMES.values()
        for name, _code, _title, _minutes in doctors
    }
    generated_index = 0
    for hospital_name, *_hospital_meta in HOSPITALS:
        doctors = list(DOCTOR_NAMES.get(hospital_name, []))
        for dept_code, _dept_name, _description, _busy in DEPARTMENTS:
            count = sum(1 for _name, code, _title, _minutes in doctors if code == dept_code)
            while count < 2:
                name = _generated_doctor_name(generated_index, used_names)
                generated_index += 1
                used_names.add(name)
                doctors.append((
                    name,
                    dept_code,
                    DEPARTMENT_TITLES[dept_code],
                    DEPARTMENT_CONSULT_MINUTES[dept_code],
                ))
                count += 1
        specs.extend((hospital_name, name, code, title, minutes)
                     for name, code, title, minutes in doctors)
    return specs


def seed_doctors(db, hospital_ids, department_ids):
    doctor_ids = {}
    used_emails = set()
    counter = 0
    for hospital_name, name, dept_code, title, consult_minutes in _doctor_specs():
        hospital_id = hospital_ids[hospital_name]
        counter += 1
        first = name.split()[1].lower()
        email = f"doctor.{first}@pulseops.dev"
        suffix = 2
        while email in used_emails:
            email = f"doctor.{first}{suffix}@pulseops.dev"
            suffix += 1
        used_emails.add(email)
        user = _create_user(db, email, name)
        db.add(HospitalUser(user_id=user.id, hospital_id=hospital_id,
                            role_name=RoleEnum.DOCTOR.value))
        department_id = department_ids[(hospital_name, dept_code)]
        doctor = Doctor(
            user_id=user.id, hospital_id=hospital_id, department_id=department_id,
            title=title, license_number=f"LIC-{counter:05d}",
            consultation_minutes=consult_minutes,
        )
        db.add(doctor)
        db.flush()
        doctor_ids[(hospital_name, name)] = doctor.id
        for weekday, start, end, slot, break_start, break_end in SCHEDULE_TEMPLATES:
            schedule = DoctorSchedule(
                doctor_id=doctor.id, weekday=weekday, start_time=start, end_time=end,
                slot_minutes=slot or consult_minutes, max_daily_appointments=24,
            )
            db.add(schedule)
            db.flush()
            db.add(ScheduleBreak(schedule_id=schedule.id, start_time=break_start,
                                 end_time=break_end, reason="Rest break"))
    return doctor_ids


def seed_patients(db):
    patient_ids = {}
    for email, full_name, phone, birth_year, gender, insurance, no_show_bias in PATIENT_SEED:
        user = _create_user(db, email, full_name, phone=phone, role_patient=True)
        patient = Patient(
            user_id=user.id,
            date_of_birth=date(birth_year, random.randint(1, 12), random.randint(1, 28)),
            gender=gender,
            insurance_provider=None if insurance == "self_pay" else insurance,
            emergency_contact_name="Family Contact",
            emergency_contact_phone=f"+9665{random.randint(10000000, 99999999)}",
        )
        db.add(patient)
        db.flush()
        patient_ids[email] = (patient.id, no_show_bias)
    return patient_ids


def _appointment_outcome(patient_bias: float, hour: int, department_code: str, doctor_slowness: float):
    """Decides the historical outcome using intentional demo patterns."""
    no_show_probability = patient_bias
    if hour >= 16:
        no_show_probability += 0.18
    if department_code == "DERM":
        no_show_probability += 0.10
    if department_code == "GEN":
        no_show_probability += 0.05
    if random.random() < min(0.85, no_show_probability):
        return AppointmentStatus.NO_SHOW.value, None, None
    if random.random() < 0.10:
        return AppointmentStatus.CANCELLED.value, None, None
    arrival_offset = random.randint(-12, 22)
    consult_base = 12 * doctor_slowness
    duration = max(8, int(random.gauss(consult_base, 5)))
    return AppointmentStatus.COMPLETED.value, arrival_offset, duration


def seed_history(db, hospital_ids, department_ids, doctor_ids, patient_ids, days=90):
    """Historical completed/cancelled/no-show appointments over `days` days."""
    from sqlalchemy import func
    all_doctors = []
    for (hospital_name, doctor_name), doctor_id in doctor_ids.items():
        doctor = db.get(Doctor, doctor_id)
        all_doctors.append((hospital_name, doctor, doctor.consultation_minutes))

    status_counts = {}
    for day_offset in range(days, 4, -1):
        day = datetime.now(timezone.utc).date() - timedelta(days=day_offset)
        weekday = day.weekday()
        if weekday in (5, 6):  # weekend: fewer bookings
            if random.random() < 0.7:
                continue
        for hospital_name, doctor, consult_minutes in all_doctors:
            if doctor.hospital_id != hospital_ids[hospital_name]:
                continue
            schedules = db.query(DoctorSchedule).filter(
                DoctorSchedule.doctor_id == doctor.id,
                DoctorSchedule.weekday == weekday,
            ).all()
            for schedule in schedules:
                slots = []
                cursor = datetime.combine(day, schedule.start_time)
                end = datetime.combine(day, schedule.end_time)
                while cursor + timedelta(minutes=schedule.slot_minutes) <= end:
                    slots.append(cursor.time())
                    cursor += timedelta(minutes=schedule.slot_minutes)
                # busyness pattern: higher for CARD/GEN, lower for NEUR/ENT
                dept = db.get(Department, doctor.department_id)
                busy = next((m for c, _, _, m in DEPARTMENTS if c == dept.code), 1.0)
                fill_ratio = min(0.95, 0.45 * busy)
                chosen = random.sample(slots, k=int(len(slots) * fill_ratio))
                patient_emails = random.sample(list(patient_ids), k=min(3, len(patient_ids)))
                for slot_time in chosen:
                    email = random.choice(patient_emails)
                    patient_id, bias = patient_ids[email]
                    status, arrival_offset, duration = _appointment_outcome(
                        bias, slot_time.hour, dept.code, consult_minutes / 20.0)
                    end_time = (datetime.combine(day, slot_time)
                                + timedelta(minutes=schedule.slot_minutes)).time()
                    created = datetime.combine(
                        day - timedelta(days=random.randint(2, 20)), time(random.randint(8, 21)),
                        tzinfo=timezone.utc)
                    start_dt = datetime.combine(day, slot_time, tzinfo=timezone.utc)
                    appointment = Appointment(
                        hospital_id=doctor.hospital_id, patient_id=patient_id,
                        doctor_id=doctor.id, department_id=doctor.department_id,
                        appointment_date=day, start_time=slot_time, end_time=end_time,
                        status=status,
                        booking_source=random.choice([BookingSource.WEB.value, BookingSource.MOBILE.value,
                                                      BookingSource.RECEPTION.value]),
                        created_at=created,
                        no_show=status == AppointmentStatus.NO_SHOW.value,
                    )
                    if status == AppointmentStatus.COMPLETED.value:
                        appointment.arrival_time = start_dt + timedelta(minutes=arrival_offset)
                        appointment.consultation_start = start_dt + timedelta(
                            minutes=max(arrival_offset, random.randint(0, 25)))
                        appointment.consultation_end = appointment.consultation_start + timedelta(minutes=duration)
                    if status == AppointmentStatus.CANCELLED.value:
                        appointment.cancellation_reason = random.choice(
                            ["Schedule conflict", "Felt better", "Travel", "Work commitment"])
                    db.add(appointment)
                    db.flush()
                    db.add(AppointmentStatusHistory(
                        appointment_id=appointment.id, from_status=None,
                        to_status=AppointmentStatus.BOOKED.value, created_at=created))
                    db.add(AppointmentStatusHistory(
                        appointment_id=appointment.id, from_status=AppointmentStatus.BOOKED.value,
                        to_status=status, created_at=start_dt))
                    status_counts[status] = status_counts.get(status, 0) + 1
    return status_counts


def seed_today(db, hospital_ids, department_ids, doctor_ids, patient_ids):
    """Today's live operations: booked upcoming + a busy queue in a couple of departments."""
    today = datetime.now(timezone.utc).date()
    now = datetime.now(timezone.utc)
    queue_today = {}
    results = []
    for (hospital_name, doctor_name), doctor_id in list(doctor_ids.items())[:8]:
        doctor = db.get(Doctor, doctor_id)
        weekday = today.weekday()
        schedules = db.query(DoctorSchedule).filter(
            DoctorSchedule.doctor_id == doctor.id, DoctorSchedule.weekday == weekday).all()
        for schedule in schedules:
            cursor = datetime.combine(today, schedule.start_time)
            end = datetime.combine(today, schedule.end_time)
            slots = []
            while cursor + timedelta(minutes=schedule.slot_minutes) <= end:
                slots.append(cursor.time())
                cursor += timedelta(minutes=schedule.slot_minutes)
            for slot_time in slots:
                if datetime.combine(today, slot_time, tzinfo=timezone.utc) < now:
                    continue  # past slots stay empty
                if random.random() < 0.4:
                    continue
                email = random.choice(list(patient_ids))
                patient_id, _ = patient_ids[email]
                end_time = (datetime.combine(today, slot_time)
                            + timedelta(minutes=schedule.slot_minutes)).time()
                appointment = Appointment(
                    hospital_id=doctor.hospital_id, patient_id=patient_id,
                    doctor_id=doctor.id, department_id=doctor.department_id,
                    appointment_date=today, start_time=slot_time, end_time=end_time,
                    status=AppointmentStatus.BOOKED.value,
                    booking_source=BookingSource.WEB.value,
                    created_at=now - timedelta(days=random.randint(1, 10)),
                )
                db.add(appointment)
                db.flush()
                db.add(AppointmentStatusHistory(
                    appointment_id=appointment.id, from_status=None,
                    to_status=AppointmentStatus.BOOKED.value))
                results.append(appointment)
    return results


def seed_documents(db, hospital_ids):
    """Stores the policy PDFs as PENDING; app.seed.process_pending indexes them
    once Gemini is configured (or on container startup)."""
    settings = get_settings()
    upload_dir = Path(settings.upload_dir)
    upload_dir.mkdir(parents=True, exist_ok=True)
    for hospital_name in hospital_ids:
        hospital_id = hospital_ids[hospital_name]
        for filename, (doc_type, pages) in POLICY_DOCUMENTS.items():
            content = make_pdf(pages)
            stored = f"seed_{uuid.uuid4().hex[:8]}_{filename.replace(' ', '_')}"
            (upload_dir / stored).write_bytes(content)
            document = HospitalDocument(
                hospital_id=hospital_id, filename=filename, stored_filename=stored,
                document_type=doc_type, version=1, mime_type="application/pdf",
                size_bytes=len(content), page_count=len(pages),
                status=DocumentStatus.PENDING.value,
            )
            db.add(document)
            db.flush()
    db.commit()


def train_no_show_model(db):
    from app.ml.no_show import history_query, train_from_dataframe
    frame = history_query(db)
    if frame.empty:
        return {"skipped": "no history"}
    return train_from_dataframe(frame)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--if-empty", action="store_true")
    parser.add_argument("--force", action="store_true")
    args = parser.parse_args()

    from app.database.base import Base

    if args.force:
        print(">> Force reseed requested: dropping existing tables...")
        Base.metadata.drop_all(bind=engine)

    Base.metadata.create_all(bind=engine)

    db = SessionLocal()
    try:
        existing = db.query(User).count()
        if existing and args.if_empty:
            print("Database already seeded — skipping.")
            return
        if existing and not args.force:
            print("Database already contains users. Refusing to seed again.")
            sys.exit(1)

        print(">> Seeding permissions and roles")
        seed_permissions(db)
        print(">> Seeding hospitals and departments")
        hospital_ids, department_ids = seed_hospitals(db)
        print(">> Seeding staff users")
        seed_staff(db, hospital_ids, department_ids)
        print(">> Seeding doctors and schedules")
        doctor_ids = seed_doctors(db, hospital_ids, department_ids)
        print(">> Seeding patients")
        patient_ids = seed_patients(db)
        print(">> Generating 90 days of appointment history (this takes a moment)")
        status_counts = seed_history(db, hospital_ids, department_ids, doctor_ids, patient_ids)
        print(">> Seeding today's appointments")
        seed_today(db, hospital_ids, department_ids, doctor_ids, patient_ids)
        print(">> Seeding policy documents (PDFs)")
        seed_documents(db, hospital_ids)
        db.commit()

        # System admin (has no hospital)
        sysadmin = _create_user(db, "sysadmin@pulseops.dev", "System Administrator")
        db.add(UserRole(user_id=sysadmin.id, role_name=RoleEnum.SYSTEM_ADMIN.value))
        sysadmin.is_system_admin = True
        db.commit()

        print(">> Training no-show model on seeded history")
        metrics = train_no_show_model(db)
        print(f"   model metrics: {metrics}")

        print(">> Done. Status counts:", status_counts)
        print("   Demo password for all accounts:", DEMO_PASSWORD)
    finally:
        db.close()


if __name__ == "__main__":
    main()
