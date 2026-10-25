import uuid
from typing import List, Optional

from sqlalchemy import or_
from sqlalchemy.orm import Session

from app.core.exceptions import ConflictError, NotFoundError
from app.models.enums import RoleEnum
from app.models.identity import HospitalUser, User
from app.models.people import Doctor
from app.services import audit_service
from app.services import catalog as catalog_service
from app.services import users_service
from app.services.serializers import doctor_out


def list_doctors(db: Session, hospital_id: Optional[uuid.UUID] = None,
                 department_id: Optional[uuid.UUID] = None,
                 search: Optional[str] = None, page: int = 1, page_size: int = 20) -> dict:
    query = db.query(Doctor).filter(
        Doctor.is_active.is_(True), Doctor.deleted_at.is_(None)
    )
    if hospital_id:
        query = query.filter(Doctor.hospital_id == hospital_id)
    if department_id:
        query = query.filter(Doctor.department_id == department_id)
    if search:
        import re
        search_clean = search.strip()
        conditions = [
            User.full_name.ilike(f"%{search_clean}%"),
            Doctor.title.ilike(f"%{search_clean}%"),
        ]
        # Transliterate Arabic names to English tokens
        lower_search = search_clean.lower()
        for ar, en in AR_EN_DOCTOR_NAMES.items():
            if ar in lower_search:
                lower_search = lower_search.replace(ar, f" {en} ")
        tokens = [t for t in re.split(r'[^a-zA-Z0-9\u0600-\u06FF]+', lower_search) if t and t not in DOCTOR_STOP_WORDS]
        for t in tokens:
            conditions.append(User.full_name.ilike(f"%{t}%"))
            conditions.append(Doctor.title.ilike(f"%{t}%"))

        query = query.join(User, Doctor.user_id == User.id).filter(or_(*conditions))
    total = query.count()
    doctors = (
        query.order_by(Doctor.hospital_id, Doctor.department_id, Doctor.user_id)
        .offset((page - 1) * page_size)
        .limit(page_size)
        .all()
    )
    return {"items": [doctor_out(d) for d in doctors], "total": total,
            "page": page, "page_size": page_size}


AR_EN_DOCTOR_NAMES = {
    'دينا': 'dina', 'فؤاد': 'fouad', 'فواد': 'fouad',
    'محمود': 'mahmoud', 'عبد العزيز': 'abdel aziz', 'عبدالعزيز': 'abdel aziz',
    'احمد': 'ahmed', 'أحمد': 'ahmed', 'منى': 'mona', 'زكي': 'zaki',
    'نورهان': 'nourhan', 'سعيد': 'saeed', 'شريف': 'sherif', 'اكرامي': 'ekramy',
    'إكرامي': 'ekramy', 'طارق': 'tarek', 'فهمي': 'fahmy', 'ابراهيم': 'ibrahim',
    'إبراهيم': 'ibrahim', 'فوزي': 'fawzy', 'ريهام': 'reham', 'السيد': 'el-sayed',
    'هاني': 'hany', 'عادل': 'adel', 'سلمى': 'salma', 'الجوهري': 'el-gohary',
    'يوسف': 'youssef', 'الشريف': 'el-sherif', 'خالد': 'khaled', 'الصاوي': 'el-sawy',
    'مي': 'mai', 'عز الدين': 'ezz el-din', 'مصطفى': 'mostafa', 'شعبان': 'shaban',
    'هبة': 'heba', 'مجدي': 'magdy', 'عمرو': 'amr', 'رامي': 'ramy',
    'جمال': 'gamal', 'نيلي': 'nelly', 'نيللي': 'nelly', 'كريم': 'karim',
    'امينة': 'amina', 'أمينة': 'amina', 'خليل': 'khalil', 'حازم': 'hazem',
    'امام': 'imam', 'إمام': 'imam', 'سارة': 'sara', 'منصور': 'mansour',
    'محمد': 'mohamed', 'ناجي': 'nagy', 'ياسمين': 'yasmin', 'صبري': 'sabri',
}

DOCTOR_STOP_WORDS = {
    'dr', 'doctor', 'id', 'derm', 'card', 'orth', 'ped', 'peds', 'gen', 'neur',
    'ent', 'opth', 'clinic', 'specialist', 'consultant', 'دكتور', 'د', 'الدكتور',
    'طبيب', 'استشاري', 'أخصائي', 'اخصائي', 'عيادة', 'قسم'
}


def get_doctor_entity(db: Session, doctor_id, hospital_id: Optional[uuid.UUID] = None) -> Doctor:
    if isinstance(doctor_id, Doctor):
        return doctor_id
    parsed_uuid = None
    if isinstance(doctor_id, uuid.UUID):
        parsed_uuid = doctor_id
    elif isinstance(doctor_id, str):
        try:
            parsed_uuid = uuid.UUID(doctor_id.strip())
        except (ValueError, AttributeError):
            parsed_uuid = None

    if parsed_uuid:
        doctor = db.get(Doctor, parsed_uuid)
        if doctor is not None and doctor.deleted_at is None:
            if hospital_id and doctor.hospital_id != hospital_id:
                pass  # Check other matches before rejecting or allow cross-hospital if uniquely identified
            else:
                return doctor

    # Fallback: doctor_id could be a doctor name, Arabic name, or slug passed by the AI agent
    if isinstance(doctor_id, str) and doctor_id.strip():
        import re
        raw = doctor_id.strip()

        # 1. Direct name match in the given hospital
        base_query = db.query(Doctor).join(User, Doctor.user_id == User.id).filter(
            Doctor.deleted_at.is_(None),
            Doctor.is_active.is_(True),
        )
        hosp_query = base_query.filter(Doctor.hospital_id == hospital_id) if hospital_id else base_query

        clean_direct = (
            raw.replace("الدكتور", "")
            .replace("دكتور", "")
            .replace("د.", "")
            .replace("Dr.", "")
            .replace("Dr", "")
            .strip()
        )
        if clean_direct:
            match = hosp_query.filter(User.full_name.ilike(f"%{clean_direct}%")).first()
            if match:
                return match

        # 2. Transliterate Arabic doctor names into English tokens
        lower_raw = raw.lower()
        for ar, en in AR_EN_DOCTOR_NAMES.items():
            if ar in lower_raw:
                lower_raw = lower_raw.replace(ar, f" {en} ")

        # 3. Tokenize by punctuation/hyphens/underscores/spaces
        tokens = [
            t for t in re.split(r'[^a-zA-Z0-9\u0600-\u06FF]+', lower_raw)
            if t and t not in DOCTOR_STOP_WORDS and len(t) > 1
        ]

        # 4. Search by all tokens in same hospital
        if tokens:
            sub = hosp_query
            for tok in tokens:
                sub = sub.filter(User.full_name.ilike(f"%{tok}%"))
            match = sub.first()
            if match:
                return match

            # 5. Search by all tokens across any hospital if not found in given hospital
            if hospital_id:
                sub = base_query
                for tok in tokens:
                    sub = sub.filter(User.full_name.ilike(f"%{tok}%"))
                match = sub.first()
                if match:
                    return match

            # 6. Search by any prominent token (> 3 chars)
            prominent = [t for t in tokens if len(t) >= 3]
            if prominent:
                conditions = [User.full_name.ilike(f"%{t}%") for t in prominent]
                match = hosp_query.filter(or_(*conditions)).first()
                if match:
                    return match

    raise NotFoundError(f"Doctor '{doctor_id}' not found.")


def get_doctor(db: Session, doctor_id: uuid.UUID, with_availability: bool = False) -> dict:
    doctor = get_doctor_entity(db, doctor_id)
    availability = None
    if with_availability:
        from app.services.schedule_service import next_week_availability
        availability = next_week_availability(db, doctor)
    return doctor_out(doctor, next_availability=availability)


def create_doctor(db: Session, data: dict, actor) -> dict:
    hospital_id = uuid.UUID(data["hospital_id"])
    catalog_service.assert_same_hospital(db, hospital_id, uuid.UUID(data["department_id"]), "Doctor department")
    if db.query(Doctor).filter(Doctor.license_number == data["license_number"],
                               Doctor.hospital_id == hospital_id).first():
        raise ConflictError("License number already registered.")

    staff = users_service.create_staff_user(db, hospital_id, {
        "email": data["user"]["email"], "password": data["user"]["password"],
        "full_name": data["user"]["full_name"], "phone": data["user"].get("phone"),
        "role": RoleEnum.DOCTOR, "department_id": data["department_id"],
    }, actor)
    user = users_service.get_user(db, uuid.UUID(staff["id"]))

    doctor = Doctor(
        user_id=user.id, hospital_id=hospital_id,
        department_id=uuid.UUID(data["department_id"]),
        title=data.get("title", "Specialist"),
        license_number=data["license_number"],
        consultation_minutes=data.get("consultation_minutes", 20),
        bio=data.get("bio"),
    )
    db.add(doctor)
    db.flush()
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=hospital_id,
                               action="doctor.created", resource_type="doctor", resource_id=doctor.id)
    db.commit()
    return doctor_out(doctor)


def update_doctor(db: Session, doctor_id: uuid.UUID, data: dict, actor) -> dict:
    doctor = get_doctor_entity(db, doctor_id)
    if data.get("department_id"):
        catalog_service.assert_same_hospital(
            db, doctor.hospital_id, uuid.UUID(data["department_id"]), "Doctor department")
        doctor.department_id = uuid.UUID(data["department_id"])
    for field in ("title", "consultation_minutes", "bio", "is_active"):
        if field in data and data[field] is not None:
            setattr(doctor, field, data[field])
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=doctor.hospital_id,
                               action="doctor.updated", resource_type="doctor", resource_id=doctor.id)
    db.commit()
    return doctor_out(doctor)


def soft_delete_doctor(db: Session, doctor_id: uuid.UUID, actor) -> None:
    from datetime import datetime, timezone
    doctor = get_doctor_entity(db, doctor_id)
    doctor.is_active = False
    doctor.deleted_at = datetime.now(timezone.utc)
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=doctor.hospital_id,
                               action="doctor.deleted", resource_type="doctor", resource_id=doctor.id)
    db.commit()


def doctors_for_department(db: Session, department_id) -> List[Doctor]:
    return db.query(Doctor).filter(
        Doctor.department_id == department_id, Doctor.is_active.is_(True)
    ).all()
