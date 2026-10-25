import uuid
from typing import Optional

from fastapi import APIRouter, Depends, Query

from app.api import deps
from app.auth.dependencies import Actor, get_current_actor, require_permissions
from app.core.exceptions import PermissionDeniedError
from app.core.responses import ok
from app.models.identity import UserRole
from app.models.notifications import Notification
from app.models.people import Patient
from app.schemas.notifications import NotificationOut, ProfileUpdateRequest
from app.schemas.users import StaffCreateRequest, StaffUpdateRequest
from app.services import users_service
from app.services.serializers import notification_out

router = APIRouter(tags=["users"])


@router.get("/users")
def list_users(search: Optional[str] = None, role: Optional[str] = None,
               page: int = Query(1, ge=1), page_size: int = Query(20, ge=1, le=100),
               db=Depends(deps.db_session),
               actor: Actor = Depends(require_permissions("users:read"))):
    if actor.is_system_admin:
        return ok(users_service.list_users(db, None, search, role, page, page_size))
    return ok(users_service.list_users(db, actor.require_hospital(), search, role, page, page_size))


@router.post("/users", status_code=201)
def create_staff(payload: StaffCreateRequest, db=Depends(deps.db_session),
                 actor: Actor = Depends(require_permissions("users:manage"))):
    if actor.is_system_admin:
        raise PermissionDeniedError("System admins create hospital admins via hospital endpoints; pick a hospital context.")
    return ok(users_service.create_staff_user(db, actor.require_hospital(), payload.model_dump(), actor))


@router.put("/users/{user_id}")
def update_staff(user_id: uuid.UUID, payload: StaffUpdateRequest, db=Depends(deps.db_session),
                 actor: Actor = Depends(require_permissions("users:manage"))):
    if actor.is_system_admin:
        raise PermissionDeniedError("System admins manage users per-hospital through hospital admins.")
    data = payload.model_dump(exclude_none=True)
    return ok(users_service.update_staff_user(db, actor.require_hospital(), user_id, data, actor))


@router.delete("/users/{user_id}")
def deactivate(user_id: uuid.UUID, db=Depends(deps.db_session),
               actor: Actor = Depends(require_permissions("users:manage"))):
    if actor.is_system_admin:
        users_service.deactivate_user(db, None, user_id, actor)
    else:
        users_service.deactivate_user(db, actor.require_hospital(), user_id, actor)
# ---------- Patients search & management ----------

@router.get("/patients")
def search_patients(
    search: Optional[str] = None,
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=100),
    db=Depends(deps.db_session),
    actor: Actor = Depends(require_permissions("patients:read")),
):
    from sqlalchemy import or_
    from app.models.identity import User
    query = db.query(Patient).join(User, Patient.user_id == User.id)
    if search and search.strip():
        term = f"%{search.strip()}%"
        query = query.filter(
            or_(
                User.full_name.ilike(term),
                User.phone.ilike(term),
                User.email.ilike(term),
            )
        )
    total = query.count()
    rows = query.order_by(User.full_name).offset((page - 1) * page_size).limit(page_size).all()
    items = []
    for p in rows:
        items.append({
            "id": str(p.id),
            "user_id": str(p.user_id),
            "name": p.user.full_name,
            "email": p.user.email,
            "phone": p.user.phone,
            "gender": p.gender,
            "date_of_birth": str(p.date_of_birth) if p.date_of_birth else None,
            "insurance_provider": p.insurance_provider,
        })
    return ok({"items": items, "total": total, "page": page, "page_size": page_size})


@router.post("/patients", status_code=201)
def create_patient_record(
    payload: dict,
    db=Depends(deps.db_session),
    actor: Actor = Depends(require_permissions("patients:manage")),
):
    from app.core.exceptions import ValidationError
    from app.services import auth_service
    name = payload.get("full_name") or payload.get("name")
    phone = payload.get("phone")
    email = payload.get("email") or f"patient.{uuid.uuid4().hex[:8]}@pulseops.dev"
    if not name or not str(name).strip():
        raise ValidationError("Patient name is required.")
    reg = auth_service.register_patient(db, email, "Password@123!", str(name).strip(), phone=phone, date_of_birth=None, gender=None)
    patient = db.query(Patient).filter(Patient.user_id == uuid.UUID(reg["user"]["id"])).first()
    return ok({
        "id": str(patient.id),
        "user_id": str(patient.user_id),
        "name": reg["user"]["full_name"],
        "phone": reg["user"].get("phone"),
        "email": reg["user"]["email"],
    })


# ---------- Profile (self) ----------

@router.get("/profile")
def get_profile(db=Depends(deps.db_session), actor: Actor = Depends(get_current_actor)):
    user = users_service.get_user(db, actor.user_id)
    profile = {"id": str(user.id), "email": user.email, "full_name": user.full_name,
               "phone": user.phone}
    patient = db.query(Patient).filter(Patient.user_id == user.id).first()
    if patient:
        profile.update({
            "date_of_birth": str(patient.date_of_birth) if patient.date_of_birth else None,
            "gender": patient.gender,
            "insurance_provider": patient.insurance_provider,
            "insurance_number": patient.insurance_number,
            "emergency_contact_name": patient.emergency_contact_name,
            "emergency_contact_phone": patient.emergency_contact_phone,
            "address": patient.address,
        })
    return ok(profile)


@router.put("/profile")
def update_profile(payload: ProfileUpdateRequest, db=Depends(deps.db_session),
                   actor: Actor = Depends(get_current_actor)):
    user = users_service.get_user(db, actor.user_id)
    data = payload.model_dump(exclude_none=True)
    if "full_name" in data:
        user.full_name = data.pop("full_name")
    if "phone" in data:
        user.phone = data.pop("phone")
    patient = users_service.get_or_create_patient_record(db, user)
    for field in ("date_of_birth", "gender", "insurance_provider", "insurance_number",
                  "emergency_contact_name", "emergency_contact_phone", "address"):
        if field in data:
            setattr(patient, field, data[field])
    db.commit()
    return ok({"updated": True})


# ---------- Notifications ----------

@router.get("/notifications")
def list_notifications(unread_only: bool = False, page: int = Query(1, ge=1),
                       page_size: int = Query(20, ge=1, le=100),
                       db=Depends(deps.db_session), actor: Actor = Depends(get_current_actor)):
    query = db.query(Notification).filter(Notification.user_id == actor.user_id)
    if unread_only:
        query = query.filter(Notification.is_read.is_(False))
    total = query.count()
    rows = query.order_by(Notification.created_at.desc()).offset((page - 1) * page_size).limit(page_size).all()
    unread = db.query(Notification).filter(
        Notification.user_id == actor.user_id, Notification.is_read.is_(False)).count()
    return ok({"items": [notification_out(n) for n in rows], "total": total,
               "page": page, "page_size": page_size, "unread": unread})


@router.post("/notifications/{notification_id}/read")
def mark_read(notification_id: uuid.UUID, db=Depends(deps.db_session),
              actor: Actor = Depends(get_current_actor)):
    notification = db.get(Notification, notification_id)
    if notification is None or notification.user_id != actor.user_id:
        from app.core.exceptions import NotFoundError
        raise NotFoundError("Notification not found.")
    notification.is_read = True
    db.commit()
    return ok({"read": True})


@router.post("/notifications/read-all")
def mark_all_read(db=Depends(deps.db_session), actor: Actor = Depends(get_current_actor)):
    db.query(Notification).filter(
        Notification.user_id == actor.user_id, Notification.is_read.is_(False)
    ).update({"is_read": True})
    db.commit()
    return ok({"read": True})
