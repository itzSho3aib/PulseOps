import uuid
from typing import Optional

from fastapi import APIRouter, Depends, Request, Response

from app.api import deps
from app.auth.dependencies import Actor, get_current_actor
from app.core.responses import ok
from app.core.security import password_meets_policy
from app.core.exceptions import ValidationError
from app.schemas.auth import (
    UpdateProfileRequest,
    ForgotPasswordRequest, LoginRequest, LogoutRequest, MeResponse,
    RefreshRequest, RegisterRequest, ResendPhoneVerificationRequest,
    ResendVerificationRequest, ResetPasswordRequest, SwitchHospitalRequest,
    UserOut, VerifyEmailRequest, VerifyPhoneRequest,
)
from app.services import auth_service
from app.core.ratelimit import client_ip

router = APIRouter(prefix="/auth", tags=["auth"])


def _login_payload(result: dict) -> dict:
    from app.services.serializers import hospital_brief
    managed_dept_id = None
    if result.get("hospital") and result.get("user"):
        for m in result["user"].hospital_memberships:
            if m.hospital_id == result["hospital"].id and m.department_id:
                managed_dept_id = str(m.department_id)
                break
    return {
        "user": UserOut.model_validate(result["user"]).model_dump(mode="json"),
        "active_hospital": hospital_brief(result["hospital"]) if result.get("hospital") else None,
        "hospitals": [hospital_brief(h) for h in result.get("memberships", [])],
        "roles": result["roles"],
        "tokens": result["tokens"],
        "managed_department_id": managed_dept_id,
    }


@router.post("/register", status_code=201)
def register(payload: RegisterRequest, request: Request, db=Depends(deps.db_session)):
    if not password_meets_policy(payload.password):
        raise ValidationError("Password must be at least 8 characters with lowercase, uppercase and digits.")
    dob = payload.date_of_birth.date() if payload.date_of_birth else None
    result = auth_service.register_patient(
        db, payload.email, payload.password, payload.full_name,
        payload.phone, dob, payload.gender, ip_address=client_ip(request),
    )
    return ok({
        "user": UserOut.model_validate(result["user"]).model_dump(mode="json"),
        "tokens": result["tokens"],
        "requires_verification": result.get("requires_verification", True),
        "step": result.get("step", "EMAIL_VERIFICATION"),
        "phone_masked": result.get("phone_masked"),
        "email_masked": result.get("email_masked"),
        "message": result.get("message", "Registration successful. Please verify your email."),
    })


@router.post("/email/verify")
def verify_email(payload: VerifyEmailRequest, db=Depends(deps.db_session),
                 _rl=Depends(deps.rate_limit_auth)):
    result = auth_service.verify_email_code(db, payload.target, payload.code)
    if result.get("phone_verification_required"):
        return ok(result)
    return ok(_login_payload(result))


@router.post("/email/resend")
def resend_verification_email(payload: ResendVerificationRequest, db=Depends(deps.db_session),
                              _rl=Depends(deps.rate_limit_auth)):
    result = auth_service.resend_email_verification_code(db, payload.target)
    return ok(result)


@router.post("/phone/verify")
def verify_phone(payload: VerifyPhoneRequest, db=Depends(deps.db_session),
                 _rl=Depends(deps.rate_limit_auth)):
    result = auth_service.verify_phone_code(db, payload.target, payload.code)
    return ok(_login_payload(result))


@router.post("/phone/resend")
def resend_verification_phone(payload: ResendPhoneVerificationRequest, db=Depends(deps.db_session),
                              _rl=Depends(deps.rate_limit_auth)):
    result = auth_service.resend_phone_verification_code(db, payload.target)
    return ok(result)


@router.post("/login")
def login(payload: LoginRequest, request: Request, db=Depends(deps.db_session),
          _rl=Depends(deps.rate_limit_auth)):
    hospital_id = uuid.UUID(payload.hospital_id) if payload.hospital_id else None
    result = auth_service.authenticate(db, payload.email, payload.password,
                                       hospital_id, ip_address=client_ip(request))
    return ok(_login_payload(result))


@router.post("/refresh")
def refresh(payload: RefreshRequest, db=Depends(deps.db_session)):
    result = auth_service.rotate_refresh_token(db, payload.refresh_token)
    from app.services.serializers import hospital_brief
    active_hospital = None
    if result["hospital_id"]:
        for m in result["user"].hospital_memberships:
            if m.hospital_id == result["hospital_id"]:
                active_hospital = hospital_brief(m.hospital)
                break
    return ok({
        "user": UserOut.model_validate(result["user"]).model_dump(mode="json"),
        "active_hospital": active_hospital,
        "tokens": result["tokens"],
    })


@router.post("/logout")
def logout(payload: Optional[LogoutRequest] = None, db=Depends(deps.db_session)):
    if payload and payload.refresh_token:
        auth_service.revoke_refresh_token(db, payload.refresh_token)
    return ok({"logged_out": True})


@router.get("/me")
def me(db=Depends(deps.db_session), actor: Actor = Depends(get_current_actor)):
    result = auth_service.build_me_response(db, actor)
    from app.services.serializers import hospital_brief
    return ok({
        "user": UserOut.model_validate(result["user"]).model_dump(mode="json"),
        "roles": result["roles"],
        "permissions": sorted(result["permissions"]),
        "active_hospital": hospital_brief(result["active_hospital"]) if result["active_hospital"] else None,
        "doctor_profile": result["doctor_profile"],
        "hospitals": [hospital_brief(h) for h in result.get("hospitals", [])],
        "patient_profile": result["patient_profile"],
        "managed_department_id": result["managed_department_id"],
    })

@router.patch("/me")
@router.put("/me")
def update_me(
    payload: UpdateProfileRequest,
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    from app.models.identity import User
    from app.models.people import Patient
    from app.core.errors import NotFoundError, ConflictError

    user = db.get(User, actor.user_id)
    if not user:
        raise NotFoundError("المستخدم غير موجود.")

    new_name = payload.name or payload.full_name
    if new_name and new_name.strip():
        user.full_name = new_name.strip()
    if payload.phone and payload.phone.strip():
        user.phone = payload.phone.strip()
    if payload.email and payload.email.strip():
        clean_email = payload.email.strip().lower()
        conflict = db.query(User).filter(User.email == clean_email, User.id != user.id, User.deleted_at.is_(None)).first()
        if conflict:
            raise ConflictError("البريد الإلكتروني مستخدم بالفعل لحساب آخر.")
        user.email = clean_email

    patient = db.query(Patient).filter(Patient.user_id == user.id).first()
    emergency = payload.emergency_contact or payload.emergency_contact_phone
    if emergency:
        if patient:
            patient.emergency_contact_phone = emergency.strip()
        else:
            patient = Patient(user_id=user.id, emergency_contact_phone=emergency.strip())
            db.add(patient)

    db.commit()
    db.refresh(user)

    result = auth_service.build_me_response(db, actor)
    from app.services.serializers import hospital_brief
    return ok({
        "user": UserOut.model_validate(result["user"]).model_dump(mode="json"),
        "roles": result["roles"],
        "permissions": sorted(result["permissions"]),
        "active_hospital": hospital_brief(result["active_hospital"]) if result["active_hospital"] else None,
        "doctor_profile": result["doctor_profile"],
        "patient_profile": result["patient_profile"],
        "message": "تم تحديث الملف الشخصي بنجاح.",
    })


@router.post("/switch-hospital")
def switch_hospital(payload: SwitchHospitalRequest, db=Depends(deps.db_session),
                    actor: Actor = Depends(get_current_actor)):
    tokens = auth_service.switch_hospital(db, actor, uuid.UUID(payload.hospital_id))
    return ok({"tokens": tokens})


@router.post("/password/forgot")
def forgot_password(payload: ForgotPasswordRequest, request: Request, db=Depends(deps.db_session),
                    _rl=Depends(deps.rate_limit_auth)):
    result = auth_service.request_password_reset(db, payload.target)
    return ok(result)


@router.post("/password/reset")
def reset_password(payload: ResetPasswordRequest, db=Depends(deps.db_session),
                   _rl=Depends(deps.rate_limit_auth)):
    auth_service.reset_password(db, payload.token, payload.new_password, identifier=payload.target)
    return ok({"message": "Password updated. Please log in again."})
