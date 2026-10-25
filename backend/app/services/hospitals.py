import uuid
from typing import List, Optional

from sqlalchemy import or_
from sqlalchemy.orm import Session

from app.core.exceptions import ConflictError, NotFoundError
from app.models.hospital import Department, Hospital
from app.services import audit_service
from app.services.serializers import hospital_brief, hospital_out

DEFAULT_SETTINGS = {
    "emergency_contact_phone": None,
    "reminder_hours": 2,
    "checkin_window_minutes": 120,
    "walkin_enabled": True,
}

DEFAULT_DEPARTMENTS = [
    ("Cardiology", "CARD", "Heart & Vascular Care", "Floor 2 - Wing A"),
    ("Internal Medicine", "IMED", "General Internal Medicine", "Floor 1 - Wing B"),
    ("Pediatrics", "PEDS", "Child & Adolescent Health", "Floor 3 - Wing A"),
    ("Orthopedics", "ORTH", "Bone & Joint Surgery", "Floor 2 - Wing B"),
    ("Dermatology", "DERM", "Skin & Laser Clinic", "Floor 4 - Wing A"),
    ("Emergency & Triage", "EMER", "24/7 Acute Care & Triage", "Ground Floor"),
]


def ensure_default_departments(db: Session, hospital_id: uuid.UUID) -> None:
    existing_count = (
        db.query(Department)
        .filter(Department.hospital_id == hospital_id)
        .count()
    )
    if existing_count > 0:
        return
    for name, code, desc, loc in DEFAULT_DEPARTMENTS:
        db.add(
            Department(
                hospital_id=hospital_id,
                name=name,
                code=code,
                description=desc,
                location=loc,
                is_active=True,
            )
        )
    db.flush()


def list_hospitals(db: Session, search: Optional[str] = None, city: Optional[str] = None,
                   page: int = 1, page_size: int = 20) -> dict:
    query = db.query(Hospital).filter(Hospital.is_active.is_(True))
    if search:
        like = f"%{search.lower()}%"
        query = query.filter(or_(
            Hospital.name.ilike(like), Hospital.code.ilike(like), Hospital.city.ilike(like)
        ))
    if city:
        query = query.filter(Hospital.city.ilike(f"%{city}%"))
    total = query.count()
    hospitals = (
        query.order_by(Hospital.name)
        .offset((page - 1) * page_size).limit(page_size).all()
    )
    return {"items": [hospital_out(h) for h in hospitals], "total": total,
            "page": page, "page_size": page_size}


def get_hospital(db: Session, hospital_id: uuid.UUID, with_departments: bool = True) -> dict:
    hospital = db.get(Hospital, hospital_id)
    if hospital is None or not hospital.is_active:
        raise NotFoundError("Hospital not found.")
    return hospital_out(hospital, with_departments=with_departments)


def get_hospital_entity(db: Session, hospital_id) -> Hospital:
    hospital = db.get(Hospital, hospital_id if isinstance(hospital_id, uuid.UUID) else uuid.UUID(str(hospital_id)))
    if hospital is None:
        raise NotFoundError("Hospital not found.")
    return hospital


def create_hospital(db: Session, data: dict, actor) -> dict:
    if db.query(Hospital).filter(Hospital.code == data["code"].upper()).first():
        raise ConflictError("Hospital code already exists.")
    settings = data.get("settings") or {}
    merged = {**DEFAULT_SETTINGS, **settings}
    hospital = Hospital(
        name=data["name"], code=data["code"].upper(), address=data.get("address"),
        city=data.get("city"), country=data.get("country"), phone=data.get("phone"),
        email=data.get("email"), timezone=data.get("timezone", "UTC"),
        settings=merged,
    )
    db.add(hospital)
    db.flush()
    ensure_default_departments(db, hospital.id)
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=hospital.id,
                               action="hospital.created", resource_type="hospital", resource_id=hospital.id)
    db.commit()
    db.refresh(hospital)
    return hospital_out(hospital, with_departments=True)


def update_hospital(db: Session, hospital_id: uuid.UUID, data: dict, actor) -> dict:
    hospital = get_hospital_entity(db, hospital_id)
    for field in ("name", "address", "city", "country", "phone", "email", "timezone", "is_active"):
        if field in data and data[field] is not None:
            setattr(hospital, field, data[field])
    if isinstance(data.get("settings"), dict):
        merged = {**DEFAULT_SETTINGS, **(hospital.settings or {}), **data["settings"]}
        hospital.settings = merged
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=hospital.id,
                               action="hospital.updated", resource_type="hospital", resource_id=hospital.id)
    db.commit()
    return hospital_out(hospital)


def deactivate_hospital(db: Session, hospital_id: uuid.UUID, actor) -> None:
    hospital = get_hospital_entity(db, hospital_id)
    hospital.is_active = False
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=hospital.id,
                               action="hospital.deactivated", resource_type="hospital", resource_id=hospital.id)
    db.commit()


def hospitals_for_user(db: Session, memberships) -> List[dict]:
    return [hospital_brief(m.hospital) for m in memberships]
