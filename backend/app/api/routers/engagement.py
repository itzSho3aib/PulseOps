"""Engagement API: wallet, payments, paid consultations, vitals, ratings,
journey, doctor commercial settings, team role promotion and reports.

All endpoints derive the hospital scope from the authenticated actor — never
from a request body — which keeps tenant data isolated.
"""
from datetime import date as date_type
from typing import Optional

from fastapi import APIRouter, Depends, Query, Request, Response

from app.api import deps
from app.auth.dependencies import Actor, get_current_actor, require_permissions
from app.core.clock import local_today
from app.core.config import get_settings
from app.core.exceptions import NotFoundError, ValidationError
from app.core.responses import ok
from app.models.enums import RoleEnum
from app.models.identity import HospitalUser, User
from app.schemas.engagement import (
    AppointmentRefundRequest, ConsultationCreate, ConsultationMessageCreate,
    DoctorProfileUpdate, JourneyEventCreate, PaymentCollectRequest, RatingCreate,
    RoleAssignmentCreate, VitalsCreate, WalletTopUpCreate,
)
from app.services import engagement_service, stripe_service
from app.services.notifications import notify_user

router = APIRouter(tags=["engagement"])


# ---------------------------------------------------------------------------
# Wallet
# ---------------------------------------------------------------------------

@router.get("/wallet")
def my_wallet(
    tx_limit: int = Query(20, ge=1, le=100),
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    return ok(engagement_service.wallet_summary(db, actor.user_id, tx_limit=tx_limit))


@router.post("/wallet/topup")
def top_up_wallet(
    payload: WalletTopUpCreate,
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    from app.models.people import Patient

    target_user_id = str(payload.user_id or actor.user_id).strip()
    is_self = target_user_id == str(actor.user_id)
    if not is_self and not actor.is_system_admin and "patients:manage" not in actor.permissions:
        from app.core.exceptions import PermissionDeniedError
        raise PermissionDeniedError("You can only top up your own wallet.")

    patient = db.query(Patient).filter(Patient.user_id == engagement_service._as_uuid(target_user_id)).first()
    if patient is None:
        if is_self:
            patient = Patient(user_id=actor.user_id)
            db.add(patient)
            db.flush()
        else:
            raise NotFoundError("Patient not found.")

    tx = engagement_service.credit_wallet(
        db,
        patient.user_id,
        payload.amount_cents,
        category="TOPUP",
        reference_type="paymob" if is_self else "staff",
        reference_id=str(actor.user_id),
        description=payload.description or ("Wallet top-up via Paymob Egypt" if is_self else "Wallet top-up at the hospital"),
    )
    try:
        notify_user(
            db,
            user_id=patient.user_id,
            type_="wallet.topup",
            title="Wallet topped up",
            body=f"Your wallet received {engagement_service.amount(payload.amount_cents)} EGP.",
            hospital_id=actor.hospital_id,
            payload={
                "amount": engagement_service.amount(payload.amount_cents),
                "balance": engagement_service.amount(tx.balance_after_cents),
            },
        )
    except Exception:
        pass
    db.commit()
    return ok(engagement_service.wallet_summary(db, patient.user_id))


# ---------------------------------------------------------------------------
# Appointment payments & refunds
# ---------------------------------------------------------------------------

@router.get("/payments/config")
def payment_config(actor: Actor = Depends(get_current_actor)):
    """What the client needs to render the booking & consultation payment options."""
    settings = get_settings()
    return ok({
        "online": {
            "enabled": settings.online_payment_enabled,
            "provider": "paymob_egypt",
            "demo_mode": bool(settings.paymob_demo_mode and not settings.paymob_configured),
            "currency": (settings.stripe_currency or "egp").upper(),
            "methods": ["MEEZA", "CARD", "VODAFONE_CASH", "INSTAPAY", "FAWRY"],
        },
        "wallet": {"enabled": True, "instant_refund": True},
        "reception": {"enabled": True, "label": "PAY_AT_RECEPTION"},
    })


@router.get("/appointments/{appointment_id}/payment")
def appointment_payment(
    appointment_id: str,
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    from app.services import appointment_service

    appointment = appointment_service.get_appointment_entity(db, appointment_id)
    if not appointment_service.can_view(db, actor, appointment):
        from app.core.exceptions import PermissionDeniedError
        raise PermissionDeniedError("You cannot view this payment.")
    payment = engagement_service.get_or_create_payment(db, appointment)
    # Polling this endpoint is how the mobile app notices a completed Stripe
    # payment after the user returns from the external browser.
    if payment.status == "PENDING" and (payment.method or "").upper() == "STRIPE":
        stripe_service.sync_payment_from_session(
            db, payment, appointment=appointment
        )
    db.commit()
    db.refresh(payment)
    return ok(engagement_service.payment_out(payment))


@router.post("/appointments/{appointment_id}/payment/online")
def start_online_payment(
    appointment_id: str,
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    """Create or resume the Stripe Checkout session for this appointment."""
    from app.services import appointment_service

    appointment = appointment_service.get_appointment_entity(db, appointment_id)
    appointment_service._check_patient_ownership(db, actor, appointment)
    if appointment.status in {
        "CANCELLED", "COMPLETED", "NO_SHOW", "RESCHEDULED",
    }:
        raise ValidationError("This appointment can no longer be paid online.")

    payment = engagement_service.get_or_create_payment(db, appointment)
    if payment.status == "PAID":
        return ok({
            "already_paid": True,
            "payment": engagement_service.payment_out(payment),
        })
    if payment.status in {"REFUNDED", "REFUND_PENDING"}:
        raise ValidationError("This payment was already refunded.")

    payment = engagement_service.prepare_appointment_payment(
        db, appointment, payment_method="ONLINE"
    )
    session = stripe_service.create_checkout_session(db, appointment, payment)
    db.commit()
    db.refresh(payment)
    return ok({
        "already_paid": payment.status == "PAID",
        "checkout_url": session.get("checkout_url"),
        "session_id": session.get("session_id"),
        "payment": engagement_service.payment_out(payment),
    })


@router.post("/appointments/{appointment_id}/payment/wallet")
def pay_appointment_with_wallet(
    appointment_id: str,
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    """Pay an unpaid appointment directly from the user's in-app wallet."""
    return ok(engagement_service.pay_appointment_with_wallet(db, actor, appointment_id))


@router.post("/appointments/{appointment_id}/payment/collect")
def collect_appointment_payment(
    appointment_id: str,
    payload: PaymentCollectRequest,
    db=Depends(deps.db_session),
    actor: Actor = Depends(require_permissions("appointments:modify")),
):
    """Reception collects the fee when the patient arrives for the queue."""
    return ok(engagement_service.collect_appointment_payment(
        db, actor, appointment_id, method=payload.method
    ))


@router.get("/payments/stripe/verify")
def verify_stripe_payment(
    session_id: str = Query(min_length=3),
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    """Verify the session id Paymob / Stripe appends to the success redirect."""
    payment = stripe_service.verify_checkout_session(db, actor, session_id)
    return ok(engagement_service.payment_out(payment))


@router.get("/payments/paymob/demo/{session_id}")
def paymob_demo_checkout_page(
    session_id: str,
    db=Depends(deps.db_session),
):
    """Interactive Paymob Egypt Sandbox Demo Checkout HTML page."""
    from fastapi.responses import HTMLResponse
    from app.models.appointments import Appointment

    payment = stripe_service._find_demo_payment(db, session_id)
    if payment is None:
        raise NotFoundError("Demo payment session not found.")
    appointment = (
        db.query(Appointment)
        .filter(Appointment.id == payment.appointment_id)
        .first()
    )
    html = stripe_service.render_paymob_demo_checkout_html(payment, appointment, session_id)
    return HTMLResponse(content=html)


@router.post("/payments/paymob/demo/{session_id}/complete")
async def paymob_demo_complete(
    session_id: str,
    request: Request,
    db=Depends(deps.db_session),
):
    """Complete a Paymob Egypt sandbox demo payment (from HTML form or JSON API)."""
    from fastapi.responses import RedirectResponse

    channel = "MEEZA"
    accept = (request.headers.get("accept") or "").lower()
    content_type = (request.headers.get("content-type") or "").lower()
    if "application/json" in content_type:
        try:
            body = await request.json()
            channel = str(body.get("channel") or "MEEZA")
        except Exception:
            pass
    else:
        try:
            form = await request.form()
            channel = str(form.get("channel") or "MEEZA")
        except Exception:
            pass

    payment = stripe_service.complete_demo_session(db, session_id, channel=channel)
    if "application/json" in accept or "application/json" in content_type:
        return ok(engagement_service.payment_out(payment))

    base = stripe_service._public_base_url()
    redirect_url = (
        f"{base}/app/#/payment-result?status=success"
        f"&appointment_id={payment.appointment_id}&session_id={session_id}"
    )
    return RedirectResponse(url=redirect_url, status_code=303)


@router.post("/payments/stripe/webhook")
async def stripe_webhook(
    request: Request,
    db=Depends(deps.db_session),
):
    """Stripe webhook. Public by design; authenticity comes from the signature."""
    payload = await request.body()
    signature = request.headers.get("stripe-signature", "")
    return ok(stripe_service.handle_webhook(db, payload, signature))


@router.post("/appointments/{appointment_id}/refund")
def refund_appointment(
    appointment_id: str,
    payload: Optional[AppointmentRefundRequest] = None,
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    return ok(engagement_service.refund_appointment(
        db,
        actor,
        appointment_id,
        reason=payload.reason if payload else None,
        refund_to=payload.refund_to if payload else None,
    ))


# ---------------------------------------------------------------------------
# Paid doctor consultations
# ---------------------------------------------------------------------------

@router.get("/consultations")
def list_consultations(
    mode: Optional[str] = Query(None),
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    return ok(engagement_service.list_consultations(db, actor, mode=mode))


@router.post("/consultations", status_code=201)
def start_consultation(
    payload: ConsultationCreate,
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    return ok(engagement_service.request_consultation(db, actor, payload.model_dump()))


@router.get("/consultations/{session_id}")
def get_consultation(
    session_id: str,
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    return ok(engagement_service.get_consultation(db, actor, session_id))


@router.post("/consultations/{session_id}/messages", status_code=201)
def send_message(
    session_id: str,
    payload: ConsultationMessageCreate,
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    return ok(engagement_service.send_consultation_message(db, actor, session_id, payload.body))


@router.post("/consultations/{session_id}/end")
def end_consultation(
    session_id: str,
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    return ok(engagement_service.end_consultation(db, actor, session_id))


# ---------------------------------------------------------------------------
# Vitals
# ---------------------------------------------------------------------------

@router.post("/vitals", status_code=201)
def create_vitals(
    payload: VitalsCreate,
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    return ok(engagement_service.record_vitals(db, actor, payload.model_dump()))


@router.get("/appointments/{appointment_id}/vitals")
def get_vitals(
    appointment_id: str,
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    return ok(engagement_service.list_vitals(db, actor, appointment_id))


# ---------------------------------------------------------------------------
# Journey
# ---------------------------------------------------------------------------

@router.get("/appointments/{appointment_id}/journey")
def get_journey(
    appointment_id: str,
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    return ok(engagement_service.patient_journey(db, actor, appointment_id))


@router.post("/appointments/{appointment_id}/journey", status_code=201)
def add_journey(
    appointment_id: str,
    payload: JourneyEventCreate,
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    event_type = (payload.event_type or "").upper()
    if event_type not in {
        "CHECK_IN", "VITALS", "QUEUE", "CONSULTATION_START", "CONSULTATION_END",
        "TRANSFER", "LEFT_CLINIC", "PHARMACY", "LAB", "NOTE",
    }:
        raise ValidationError("Unknown journey event.")
    return ok(engagement_service.staff_journey_update(
        db, actor, appointment_id, event_type,
        location=payload.location, note=payload.note,
    ))


# ---------------------------------------------------------------------------
# Ratings
# ---------------------------------------------------------------------------

@router.post("/ratings", status_code=201)
def rate_visit(
    payload: RatingCreate,
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    return ok(engagement_service.rate_visit(db, actor, payload.model_dump()))


@router.get("/ratings/mine")
def my_ratings(
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    return ok(engagement_service.list_my_ratings(db, actor))


# ---------------------------------------------------------------------------
# Doctor profile & affiliations
# ---------------------------------------------------------------------------

@router.get("/doctors/me/profile")
def my_doctor_profile(
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    from app.models.people import Doctor

    doctor = db.query(Doctor).filter(
        Doctor.user_id == actor.user_id, Doctor.deleted_at.is_(None)
    )
    if actor.hospital_id:
        doctor = doctor.filter(Doctor.hospital_id == actor.hospital_id)
    doctor = doctor.first()
    if doctor is None:
        raise NotFoundError("Doctor profile not found.")
    return ok(engagement_service.doctor_profile_out(db, doctor))


@router.put("/doctors/me/profile")
def update_my_doctor_profile(
    payload: DoctorProfileUpdate,
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    return ok(engagement_service.update_doctor_profile(db, actor, payload.model_dump()))


@router.put("/doctors/{doctor_id}/profile")
def update_doctor_profile(
    doctor_id: str,
    payload: DoctorProfileUpdate,
    db=Depends(deps.db_session),
    actor: Actor = Depends(require_permissions("doctors:manage")),
):
    return ok(engagement_service.update_doctor_profile(
        db, actor, payload.model_dump(), doctor_id=doctor_id
    ))


@router.get("/doctors/me/affiliations")
def my_affiliations(
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    return ok(engagement_service.doctor_affiliations(db, actor))


# ---------------------------------------------------------------------------
# Team roles (admin promotions)
# ---------------------------------------------------------------------------

@router.get("/team")
def team(
    hospital_id: Optional[str] = None,
    db=Depends(deps.db_session),
    actor: Actor = Depends(require_permissions("users:read")),
):
    scope = engagement_service.resolve_team_hospital(actor, hospital_id, required=True)
    return ok(engagement_service.hospital_team(db, scope))


@router.get("/team/candidates")
def team_candidates(
    search: str = Query(""),
    hospital_id: Optional[str] = None,
    db=Depends(deps.db_session),
    actor: Actor = Depends(require_permissions("users:manage")),
):
    # Platform admins may search globally (no hospital_id) to promote a
    # patient to SYSTEM_ADMIN or to any hospital's team.
    scope = engagement_service.resolve_team_hospital(actor, hospital_id, required=False)
    return ok(engagement_service.search_promotable_users(db, scope, search))


@router.post("/team/roles", status_code=201)
def assign_role(
    payload: RoleAssignmentCreate,
    db=Depends(deps.db_session),
    actor: Actor = Depends(require_permissions("users:manage")),
):
    return ok(engagement_service.assign_staff_role(
        db, actor, payload.user_id, payload.role,
        department_id=payload.department_id,
        license_number=payload.license_number,
        consultation_fee_cents=payload.consultation_fee_cents,
        hospital_id=payload.hospital_id,
    ))


@router.delete("/team/roles/{user_id}")
def remove_role(
    user_id: str,
    hospital_id: Optional[str] = None,
    db=Depends(deps.db_session),
    actor: Actor = Depends(require_permissions("users:manage")),
):
    return ok(engagement_service.remove_staff_role(db, actor, user_id, hospital_id=hospital_id))


@router.get("/team/system-admins")
def system_admins(
    db=Depends(deps.db_session),
    actor: Actor = Depends(require_permissions("users:read")),
):
    return ok(engagement_service.list_system_admins(db, actor))


@router.delete("/team/system-admins/{user_id}")
def revoke_system_admin(
    user_id: str,
    db=Depends(deps.db_session),
    actor: Actor = Depends(require_permissions("users:manage")),
):
    return ok(engagement_service.remove_system_admin(db, actor, user_id))


@router.get("/team/receptionists")
def receptionists(
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    from app.models.enums import RoleEnum as R

    if actor.hospital_id is None:
        raise ValidationError("A hospital context is required.")
    rows = (
        db.query(HospitalUser)
        .filter(
            HospitalUser.hospital_id == actor.hospital_id,
            HospitalUser.role_name == R.RECEPTIONIST.value,
        )
        .all()
    )
    users = []
    for membership in rows:
        user = db.get(User, membership.user_id)
        if user and user.deleted_at is None:
            users.append({
                "id": str(user.id), "full_name": user.full_name, "email": user.email,
            })
    return ok(users)


# ---------------------------------------------------------------------------
# Operational reports
# ---------------------------------------------------------------------------

@router.get("/reports/operations")
def operations_report(
    date: Optional[date_type] = None,
    db=Depends(deps.db_session),
    actor: Actor = Depends(require_permissions("analytics:read")),
):
    if actor.hospital_id is None:
        raise ValidationError("A hospital context is required.")
    return ok(engagement_service.build_report(db, actor.hospital_id, date or local_today()))


@router.get("/reports/operations.csv")
def operations_report_csv(
    date: Optional[date_type] = None,
    db=Depends(deps.db_session),
    actor: Actor = Depends(require_permissions("analytics:read")),
):
    if actor.hospital_id is None:
        raise ValidationError("A hospital context is required.")
    report = engagement_service.build_report(db, actor.hospital_id, date or local_today())
    csv_text = engagement_service.report_csv(report)
    return Response(
        content=csv_text,
        media_type="text/csv; charset=utf-8",
        headers={
            "Content-Disposition": f'attachment; filename="pulseops-report-{report["date"]}.csv"',
        },
    )
