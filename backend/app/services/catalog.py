import uuid
from typing import List, Optional

from sqlalchemy.orm import Session

from app.core.exceptions import ConflictError, NotFoundError
from app.models.hospital import Clinic, Department, Hospital
from app.services import audit_service
from app.services import hospitals as hospital_service
from app.services.serializers import clinic_out, department_out


# ---------------- Departments ----------------

def list_departments(db: Session, hospital_id: uuid.UUID, include_inactive: bool = False) -> List[dict]:
    query = db.query(Department).filter(Department.hospital_id == hospital_id)
    if not include_inactive:
        query = query.filter(Department.is_active.is_(True), Department.deleted_at.is_(None))
    rows = query.order_by(Department.name).all()
    if not rows and db.get(Hospital, hospital_id) is not None:
        hospital_service.ensure_default_departments(db, hospital_id)
        db.commit()
        rows = query.order_by(Department.name).all()
    return [department_out(d) for d in rows]


def get_department_entity(db: Session, department_id) -> Department:
    department = db.get(Department, department_id if isinstance(department_id, uuid.UUID) else uuid.UUID(str(department_id)))
    if department is None:
        raise NotFoundError("Department not found.")
    return department


def assert_same_hospital(db: Session, hospital_id: uuid.UUID, department_id: uuid.UUID, what: str = "Department") -> None:
    department = get_department_entity(db, department_id)
    if department.hospital_id != hospital_id:
        raise NotFoundError(f"{what} not found in this hospital.")
    return department


def create_department(db: Session, data: dict, actor) -> dict:
    hospital_id = uuid.UUID(data["hospital_id"])
    hospital_service.get_hospital_entity(db, hospital_id)
    if db.query(Department).filter(
        Department.hospital_id == hospital_id, Department.code == data["code"].upper()
    ).first():
        raise ConflictError("Department code already exists in this hospital.")
    department = Department(
        hospital_id=hospital_id, name=data["name"], code=data["code"].upper(),
        description=data.get("description"), location=data.get("location"),
    )
    db.add(department)
    db.flush()
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=hospital_id,
                               action="department.created", resource_type="department", resource_id=department.id)
    db.commit()
    return department_out(department)


def update_department(db: Session, department_id: uuid.UUID, data: dict, actor) -> dict:
    department = get_department_entity(db, department_id)
    for field in ("name", "description", "location", "is_active"):
        if field in data and data[field] is not None:
            setattr(department, field, data[field])
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=department.hospital_id,
                               action="department.updated", resource_type="department", resource_id=department.id)
    db.commit()
    return department_out(department)


def soft_delete_department(db: Session, department_id: uuid.UUID, actor) -> None:
    from datetime import datetime, timezone
    department = get_department_entity(db, department_id)
    department.is_active = False
    department.deleted_at = datetime.now(timezone.utc)
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=department.hospital_id,
                               action="department.deleted", resource_type="department", resource_id=department.id)
    db.commit()


# ---------------- Clinics ----------------

def list_clinics(db: Session, hospital_id: Optional[uuid.UUID] = None,
                 department_id: Optional[uuid.UUID] = None) -> List[dict]:
    query = db.query(Clinic).filter(Clinic.is_active.is_(True), Clinic.deleted_at.is_(None))
    if hospital_id:
        query = query.filter(Clinic.hospital_id == hospital_id)
    if department_id:
        query = query.filter(Clinic.department_id == department_id)
    return [clinic_out(c) for c in query.order_by(Clinic.name).all()]


def get_clinic_entity(db: Session, clinic_id) -> Clinic:
    clinic = db.get(Clinic, clinic_id if isinstance(clinic_id, uuid.UUID) else uuid.UUID(str(clinic_id)))
    if clinic is None:
        raise NotFoundError("Clinic not found.")
    return clinic


def create_clinic(db: Session, data: dict, actor) -> dict:
    hospital_id = uuid.UUID(data["hospital_id"])
    department = assert_same_hospital(db, hospital_id, uuid.UUID(data["department_id"]), "Clinic department")
    clinic = Clinic(
        hospital_id=hospital_id, department_id=department.id,
        name=data["name"], room_number=data.get("room_number"), capacity=data.get("capacity"),
    )
    db.add(clinic)
    db.flush()
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=hospital_id,
                               action="clinic.created", resource_type="clinic", resource_id=clinic.id)
    db.commit()
    return clinic_out(clinic)


def update_clinic(db: Session, clinic_id: uuid.UUID, data: dict, actor) -> dict:
    clinic = get_clinic_entity(db, clinic_id)
    for field in ("name", "room_number", "capacity", "is_active"):
        if field in data and data[field] is not None:
            setattr(clinic, field, data[field])
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=clinic.hospital_id,
                               action="clinic.updated", resource_type="clinic", resource_id=clinic.id)
    db.commit()
    return clinic_out(clinic)


def soft_delete_clinic(db: Session, clinic_id: uuid.UUID, actor) -> None:
    from datetime import datetime, timezone
    clinic = get_clinic_entity(db, clinic_id)
    clinic.is_active = False
    clinic.deleted_at = datetime.now(timezone.utc)
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=clinic.hospital_id,
                               action="clinic.deleted", resource_type="clinic", resource_id=clinic.id)
    db.commit()
