import uuid
from typing import Optional

from sqlalchemy import or_
from sqlalchemy.orm import Session

from app.core.exceptions import ConflictError, NotFoundError, ValidationError
from app.core.security import hash_password, password_meets_policy
from app.models.enums import RoleEnum
from app.models.identity import HospitalUser, User, UserRole
from app.models.people import Patient
from app.services import audit_service

STAFF_ROLES = {RoleEnum.DOCTOR, RoleEnum.RECEPTIONIST, RoleEnum.NURSE,
               RoleEnum.DEPARTMENT_MANAGER, RoleEnum.HOSPITAL_ADMIN}


def list_users(db: Session, hospital_id: Optional[uuid.UUID], search: Optional[str],
               role: Optional[str], page: int = 1, page_size: int = 20) -> dict:
    query = db.query(User).filter(User.deleted_at.is_(None))
    if hospital_id:
        query = query.join(HospitalUser, HospitalUser.user_id == User.id).filter(
            HospitalUser.hospital_id == hospital_id
        )
    if search:
        like = f"%{search.lower()}%"
        query = query.filter(or_(User.email.ilike(like), User.full_name.ilike(like)))
    if role:
        if role == RoleEnum.PATIENT.value:
            query = query.join(UserRole, UserRole.user_id == User.id).filter(UserRole.role_name == role)
        else:
            query = query.join(HospitalUser, HospitalUser.user_id == User.id).filter(HospitalUser.role_name == role)
    total = query.count()
    users = query.order_by(User.full_name).offset((page - 1) * page_size).limit(page_size).all()

    items = []
    for user in users:
        entry = {
            "id": str(user.id), "email": user.email, "full_name": user.full_name,
            "phone": user.phone, "is_active": user.is_active,
        }
        if hospital_id:
            membership = next((m for m in user.hospital_memberships if m.hospital_id == hospital_id), None)
            entry["role"] = membership.role_name if membership else None
            entry["department_id"] = str(membership.department_id) if membership and membership.department_id else None
            entry["hospital_id"] = str(hospital_id)
        else:
            membership = user.hospital_memberships[0] if user.hospital_memberships else None
            entry["role"] = membership.role_name if membership else (
                RoleEnum.PATIENT.value if RoleEnum.PATIENT.value in user.global_role_names else None
            )
            entry["department_id"] = str(membership.department_id) if membership and membership.department_id else None
            entry["hospital_id"] = str(membership.hospital_id) if membership else None
        items.append(entry)
    return {"items": items, "total": total, "page": page, "page_size": page_size}


def get_user(db: Session, user_id: uuid.UUID) -> User:
    user = db.get(User, user_id)
    if user is None or user.deleted_at is not None:
        raise NotFoundError("User not found.")
    return user


def create_staff_user(db: Session, hospital_id: uuid.UUID, data: dict, actor) -> dict:
    if data["role"] not in STAFF_ROLES:
        raise ValidationError(f"Role {data['role']} cannot be created through this endpoint.")
    if not password_meets_policy(data["password"]):
        raise ValidationError("Password must be at least 8 characters with lowercase, uppercase and digits.")
    role_value = data["role"].value if isinstance(data["role"], RoleEnum) else data["role"]
    dept_id = uuid.UUID(data["department_id"]) if data.get("department_id") else None
    user = db.query(User).filter(User.email == data["email"].lower()).first()
    if user is not None:
        if user.deleted_at is not None:
            raise ConflictError("An account with this email already exists.")
        if any(m.hospital_id == hospital_id for m in user.hospital_memberships):
            raise ConflictError("This user is already a member of this hospital.")
        db.add(HospitalUser(user_id=user.id, hospital_id=hospital_id,
                            role_name=role_value, department_id=dept_id))
        db.flush()
    else:
        user = User(
            email=data["email"].lower(), full_name=data["full_name"],
            phone=data.get("phone"), password_hash=hash_password(data["password"]),
        )
        db.add(user)
        db.flush()
        db.add(HospitalUser(user_id=user.id, hospital_id=hospital_id,
                            role_name=role_value, department_id=dept_id))
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=hospital_id,
                               action="user.created", resource_type="user", resource_id=user.id,
                               details={"role": str(data["role"])})
    db.commit()
    return {"id": str(user.id), "email": user.email, "full_name": user.full_name,
            "role": str(data["role"]), "hospital_id": str(hospital_id)}


def update_staff_user(db: Session, hospital_id: uuid.UUID, user_id: uuid.UUID, data: dict, actor) -> dict:
    user = get_user(db, user_id)
    membership = next((m for m in user.hospital_memberships if m.hospital_id == hospital_id), None)
    if membership is None:
        raise NotFoundError("User is not a member of this hospital.")

    if data.get("full_name"):
        user.full_name = data["full_name"]
    if "phone" in data:
        user.phone = data["phone"]
    if data.get("is_active") is not None:
        user.is_active = data["is_active"]
    if data.get("role"):
        new_role = data["role"].value if isinstance(data["role"], RoleEnum) else data["role"]
        if new_role not in {r.value for r in STAFF_ROLES}:
            raise ValidationError("Invalid staff role.")
        membership.role_name = new_role
    if "department_id" in data:
        membership.department_id = uuid.UUID(data["department_id"]) if data["department_id"] else None

    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=hospital_id,
                               action="user.updated", resource_type="user", resource_id=user.id)
    db.commit()
    return {"id": str(user.id), "email": user.email, "full_name": user.full_name,
            "role": membership.role_name, "hospital_id": str(hospital_id)}


def deactivate_user(db: Session, hospital_id: Optional[uuid.UUID], user_id: uuid.UUID, actor) -> None:
    from datetime import datetime, timezone
    user = get_user(db, user_id)
    user.is_active = False
    if hospital_id is None:
        user.deleted_at = datetime.now(timezone.utc)
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=hospital_id,
                               action="user.deactivated", resource_type="user", resource_id=user.id)
    db.commit()


def get_or_create_patient_record(db: Session, user: User) -> Patient:
    patient = db.query(Patient).filter(Patient.user_id == user.id).first()
    if patient is None:
        patient = Patient(user_id=user.id)
        db.add(patient)
        db.flush()
    return patient
