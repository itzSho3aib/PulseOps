"""Idempotently add the expanded demo hospital/doctor catalogue.

This is safe to run against an existing database: it creates only missing
hospitals, departments, staff members, doctors, and schedules, and never
touches existing appointments or users.

Run from the backend directory:
    python scripts/ensure_catalog_coverage.py
"""
from __future__ import annotations

import re
import uuid

from app.core.security import hash_password
from app.database.session import SessionLocal
from app.models.enums import RoleEnum
from app.models.hospital import Department, Hospital
from app.models.identity import HospitalUser, User
from app.models.people import Doctor
from app.models.scheduling import DoctorSchedule, ScheduleBreak
from app.seed.__main__ import (
    DEMO_PASSWORD,
    DEPARTMENTS,
    HOSPITALS,
    SCHEDULE_TEMPLATES,
    STAFF_SEED,
    _doctor_specs,
)


def _slug(value: str) -> str:
    slug = re.sub(r"[^a-z0-9]+", ".", value.lower()).strip(".")
    return slug or uuid.uuid4().hex[:10]


def _ensure_hospital(db, spec):
    name, code, address, city, country, phone, settings = spec
    hospital = db.query(Hospital).filter(Hospital.code == code).first()
    if hospital is None:
        hospital = Hospital(
            name=name,
            code=code,
            address=address,
            city=city,
            country=country,
            phone=phone,
            email=f"info@{code.lower()}.pulseops.dev",
            timezone="Africa/Cairo",
            is_active=True,
            settings={
                "emergency_contact_phone": settings.get("emergency_contact_phone"),
                "reminder_hours": 2,
                "checkin_window_minutes": 120,
                "walkin_enabled": True,
            },
        )
        db.add(hospital)
        db.flush()
    return hospital


def _ensure_departments(db, hospital):
    departments = {}
    for code, name, description, _busy in DEPARTMENTS:
        department = (
            db.query(Department)
            .filter(Department.hospital_id == hospital.id, Department.code == code)
            .first()
        )
        if department is None:
            department = Department(
                hospital_id=hospital.id,
                code=code,
                name=name,
                description=description,
                location="Floor 1",
                is_active=True,
            )
            db.add(department)
            db.flush()
        departments[code] = department
    return departments


def _ensure_staff(db, hospital, staff_rows):
    created = 0
    for email, full_name, role, _dept_code in staff_rows:
        user = db.query(User).filter(User.email == email).first()
        if user is None:
            user = User(
                email=email,
                full_name=full_name,
                password_hash=hash_password(DEMO_PASSWORD),
                is_active=True,
            )
            db.add(user)
            db.flush()
            created += 1
        membership = (
            db.query(HospitalUser)
            .filter(
                HospitalUser.user_id == user.id,
                HospitalUser.hospital_id == hospital.id,
            )
            .first()
        )
        if membership is None:
            db.add(
                HospitalUser(
                    user_id=user.id,
                    hospital_id=hospital.id,
                    role_name=role.value,
                )
            )
    return created


def _ensure_doctor(db, hospital, department, name, title, consult_minutes):
    user = db.query(User).filter(User.full_name == name).first()
    if user is None:
        email = f"doctor.{_slug(name.removeprefix('Dr. '))}@pulseops.dev"
        if db.query(User).filter(User.email == email).first():
            email = f"doctor.{_slug(name.removeprefix('Dr. '))}.{uuid.uuid4().hex[:6]}@pulseops.dev"
        user = User(
            email=email,
            full_name=name,
            password_hash=hash_password(DEMO_PASSWORD),
            is_active=True,
        )
        db.add(user)
        db.flush()

    membership = (
        db.query(HospitalUser)
        .filter(
            HospitalUser.user_id == user.id,
            HospitalUser.hospital_id == hospital.id,
        )
        .first()
    )
    if membership is None:
        db.add(
            HospitalUser(
                user_id=user.id,
                hospital_id=hospital.id,
                role_name=RoleEnum.DOCTOR.value,
            )
        )

    doctor = (
        db.query(Doctor)
        .filter(Doctor.user_id == user.id, Doctor.hospital_id == hospital.id)
        .first()
    )
    if doctor is not None:
        return False

    doctor = Doctor(
        user_id=user.id,
        hospital_id=hospital.id,
        department_id=department.id,
        title=title,
        license_number=f"LIC-COV-{uuid.uuid4().hex[:10].upper()}",
        consultation_minutes=consult_minutes,
        is_active=True,
    )
    db.add(doctor)
    db.flush()
    for weekday, start, end, slot, break_start, break_end in SCHEDULE_TEMPLATES:
        schedule = DoctorSchedule(
            doctor_id=doctor.id,
            weekday=weekday,
            start_time=start,
            end_time=end,
            slot_minutes=slot or consult_minutes,
            max_daily_appointments=24,
        )
        db.add(schedule)
        db.flush()
        db.add(
            ScheduleBreak(
                schedule_id=schedule.id,
                start_time=break_start,
                end_time=break_end,
                reason="Rest break",
            )
        )
    return True


def main() -> None:
    db = SessionLocal()
    try:
        hospital_by_name = {}
        for spec in HOSPITALS:
            hospital_by_name[spec[0]] = _ensure_hospital(db, spec)

        departments_by_hospital = {
            name: _ensure_departments(db, hospital)
            for name, hospital in hospital_by_name.items()
        }

        staff_created = 0
        for hospital_name, staff_rows in STAFF_SEED.items():
            hospital = hospital_by_name.get(hospital_name)
            if hospital is not None:
                staff_created += _ensure_staff(db, hospital, staff_rows)

        doctors_created = 0
        for hospital_name, name, dept_code, title, consult_minutes in _doctor_specs():
            hospital = hospital_by_name[hospital_name]
            department = departments_by_hospital[hospital_name][dept_code]
            if _ensure_doctor(
                db, hospital, department, name, title, consult_minutes
            ):
                doctors_created += 1

        db.commit()

        print(f"Hospitals: {len(hospital_by_name)}")
        print(f"New staff users added: {staff_created}")
        print(f"New doctors added: {doctors_created}")
        for hospital_name, hospital in hospital_by_name.items():
            counts = []
            for dept_code, _name, _description, _busy in DEPARTMENTS:
                department = departments_by_hospital[hospital_name][dept_code]
                count = (
                    db.query(Doctor)
                    .filter(
                        Doctor.hospital_id == hospital.id,
                        Doctor.department_id == department.id,
                        Doctor.is_active.is_(True),
                        Doctor.deleted_at.is_(None),
                    )
                    .count()
                )
                counts.append(f"{dept_code}={count}")
            print(f"- {hospital_name}: {', '.join(counts)}")
    finally:
        db.close()


if __name__ == "__main__":
    main()
