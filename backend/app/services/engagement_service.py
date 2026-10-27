"""Patient engagement services.

Everything here is additive to the clinical core: wallet, appointment payments,
paid doctor chat consultations, visit ratings, pre-consultation vitals, visit
journey events, doctor commercial profiles, team role promotion and operational
reports. Each function enforces the hospital scope of the authenticated actor.
"""
from __future__ import annotations

import csv
import io
import json
import logging
import uuid
from datetime import date, datetime, time, timedelta, timezone
from typing import Iterable, Optional

from sqlalchemy import func, or_
from sqlalchemy.orm import Session, joinedload

from app.core.clock import local_today
from app.core.exceptions import (
    ConflictError, InsufficientFundsError, NotFoundError, PermissionDeniedError,
    ValidationError,
)
from app.models.appointments import Appointment, AppointmentStatusHistory
from app.models.engagement import (
    AppointmentPayment, ConsultationMessage, ConsultationSession, DailyReportSnapshot,
    DoctorProfile, JourneyEvent, Rating, VitalSigns, Wallet, WalletTransaction,
)
from app.models.enums import AppointmentStatus, RoleEnum
from app.models.hospital import Department, Hospital
from app.models.identity import HospitalUser, User, UserRole
from app.models.people import Doctor, Patient
from app.models.queue import QueueEntry
from app.services.notifications import notify_user

logger = logging.getLogger("pulseops.engagement")

MONEY = 100  # every amount is stored in minor units (piastres)

OPEN_APPOINTMENT_STATUSES = {
    AppointmentStatus.BOOKED.value,
    AppointmentStatus.CONFIRMED.value,
    AppointmentStatus.ARRIVED.value,
    AppointmentStatus.WAITING.value,
}

CHECKED_IN_STATUSES = {
    AppointmentStatus.ARRIVED.value,
    AppointmentStatus.WAITING.value,
    AppointmentStatus.IN_CONSULTATION.value,
    AppointmentStatus.COMPLETED.value,
}


def _utcnow() -> datetime:
    return datetime.now(timezone.utc)


def _as_uuid(value) -> uuid.UUID:
    if isinstance(value, uuid.UUID):
        return value
    try:
        return uuid.UUID(str(value).strip())
    except (ValueError, AttributeError):
        raise NotFoundError("Invalid identifier.")


def amount(cents: int) -> float:
    return round((cents or 0) / MONEY, 2)


# ---------------------------------------------------------------------------
# Doctor commercial profile
# ---------------------------------------------------------------------------

def _default_fee_cents(doctor: Doctor) -> int:
    title = (doctor.title or "").lower()
    if "consultant" in title or "senior" in title or "professor" in title:
        return 40000
    if "specialist" in title or "special" in title:
        return 30000
    return 25000


def ensure_doctor_profile(db: Session, doctor: Doctor) -> DoctorProfile:
    profile = db.query(DoctorProfile).filter(DoctorProfile.doctor_id == doctor.id).first()
    if profile is None:
        fee = _default_fee_cents(doctor)
        profile = DoctorProfile(
            doctor_id=doctor.id,
            consultation_fee_cents=fee,
            chat_fee_cents=max(10000, int(fee * 0.6)),
            currency="EGP",
            chat_enabled=True,
        )
        db.add(profile)
        db.flush()
    return profile


def doctor_fee_cents(db: Session, doctor: Doctor) -> int:
    return ensure_doctor_profile(db, doctor).consultation_fee_cents


def doctor_profile_out(db: Session, doctor: Doctor) -> dict:
    profile = ensure_doctor_profile(db, doctor)
    average = (profile.rating_sum / profile.rating_count) if profile.rating_count else 0
    return {
        "doctor_id": str(doctor.id),
        "consultation_fee_cents": profile.consultation_fee_cents,
        "consultation_fee": amount(profile.consultation_fee_cents),
        "chat_fee_cents": profile.chat_fee_cents,
        "chat_fee": amount(profile.chat_fee_cents),
        "currency": profile.currency,
        "chat_enabled": profile.chat_enabled,
        "rating": round(average, 2),
        "reviews_count": profile.rating_count,
    }


def update_doctor_profile(db: Session, actor, data: dict, doctor_id=None) -> dict:
    doctor = None
    if doctor_id:
        doctor = db.get(Doctor, _as_uuid(doctor_id))
    else:
        doctor = db.query(Doctor).filter(
            Doctor.user_id == actor.user_id, Doctor.deleted_at.is_(None)
        ).first()
        if actor.hospital_id:
            doctor = doctor or db.query(Doctor).filter(
                Doctor.user_id == actor.user_id,
                Doctor.hospital_id == actor.hospital_id,
                Doctor.deleted_at.is_(None),
            ).first()
    if doctor is None:
        raise NotFoundError("Doctor profile not found.")
    if not actor.is_system_admin and doctor.user_id != actor.user_id:
        if actor.hospital_id != doctor.hospital_id or "doctors:manage" not in actor.permissions:
            raise PermissionDeniedError("You can only edit your own consultation fee.")
    profile = ensure_doctor_profile(db, doctor)
    if data.get("consultation_fee_cents") is not None:
        fee = int(data["consultation_fee_cents"])
        if fee < 0 or fee > 5_000_000:
            raise ValidationError("Invalid consultation fee.")
        profile.consultation_fee_cents = fee
    if data.get("chat_fee_cents") is not None:
        fee = int(data["chat_fee_cents"])
        if fee < 0 or fee > 5_000_000:
            raise ValidationError("Invalid chat consultation fee.")
        profile.chat_fee_cents = fee
    if data.get("chat_enabled") is not None:
        profile.chat_enabled = bool(data["chat_enabled"])
    if data.get("currency"):
        profile.currency = str(data["currency"])[:8].upper()
    db.commit()
    return doctor_profile_out(db, doctor)


# ---------------------------------------------------------------------------
# Wallet
# ---------------------------------------------------------------------------

def ensure_wallet(db: Session, user_id) -> Wallet:
    wallet = db.query(Wallet).filter(Wallet.user_id == _as_uuid(user_id)).first()
    if wallet is None:
        wallet = Wallet(user_id=_as_uuid(user_id), balance_cents=0, currency="EGP")
        db.add(wallet)
        db.flush()
    return wallet


def _record_transaction(
    db: Session,
    wallet: Wallet,
    direction: str,
    amount_cents: int,
    category: str,
    reference_type: Optional[str] = None,
    reference_id: Optional[str] = None,
    description: Optional[str] = None,
) -> WalletTransaction:
    if amount_cents < 0:
        raise ValidationError("Transaction amount cannot be negative.")
    if direction == "CREDIT":
        wallet.balance_cents += amount_cents
    else:
        if wallet.balance_cents < amount_cents:
            raise InsufficientFundsError("Insufficient wallet balance.")
        wallet.balance_cents -= amount_cents
    tx = WalletTransaction(
        wallet_id=wallet.id,
        user_id=wallet.user_id,
        direction=direction,
        amount_cents=amount_cents,
        balance_after_cents=wallet.balance_cents,
        category=category,
        reference_type=reference_type,
        reference_id=reference_id,
        description=description,
    )
    db.add(tx)
    db.flush()
    return tx


def wallet_transaction_out(tx: WalletTransaction) -> dict:
    return {
        "id": str(tx.id),
        "direction": tx.direction,
        "amount_cents": tx.amount_cents,
        "amount": amount(tx.amount_cents),
        "balance_after_cents": tx.balance_after_cents,
        "balance_after": amount(tx.balance_after_cents),
        "category": tx.category,
        "reference_type": tx.reference_type,
        "reference_id": tx.reference_id,
        "description": tx.description,
        "created_at": tx.created_at.isoformat() if tx.created_at else None,
    }


def wallet_summary(db: Session, user_id, tx_limit: int = 20) -> dict:
    wallet = ensure_wallet(db, user_id)
    transactions = (
        db.query(WalletTransaction)
        .filter(WalletTransaction.wallet_id == wallet.id)
        .order_by(WalletTransaction.created_at.desc())
        .limit(tx_limit)
        .all()
    )
    return {
        "balance_cents": wallet.balance_cents,
        "balance": amount(wallet.balance_cents),
        "currency": wallet.currency,
        "transactions": [wallet_transaction_out(t) for t in transactions],
    }


def credit_wallet(
    db: Session, user_id, amount_cents: int, category: str = "TOPUP",
    reference_type: Optional[str] = None, reference_id: Optional[str] = None,
    description: Optional[str] = None,
) -> WalletTransaction:
    wallet = ensure_wallet(db, user_id)
    return _record_transaction(
        db, wallet, "CREDIT", int(amount_cents), category,
        reference_type=reference_type, reference_id=reference_id, description=description,
    )


def debit_wallet(
    db: Session, user_id, amount_cents: int, category: str = "PAYMENT",
    reference_type: Optional[str] = None, reference_id: Optional[str] = None,
    description: Optional[str] = None,
) -> WalletTransaction:
    wallet = ensure_wallet(db, user_id)
    return _record_transaction(
        db, wallet, "DEBIT", int(amount_cents), category,
        reference_type=reference_type, reference_id=reference_id, description=description,
    )


# ---------------------------------------------------------------------------
# Appointment payments & refunds
# ---------------------------------------------------------------------------

def normalize_payment_method(raw: Optional[str]) -> str:
    """Map the patient-facing choice to the stored payment method.

    ONLINE -> STRIPE (Stripe Checkout)
    RECEPTION -> CASH (collected at the desk)
    """
    clean = (raw or "").strip().upper().replace("-", "_")
    if clean in {"ONLINE", "STRIPE", "CARD", "CARD_ONLINE", "PAY_ONLINE"}:
        return "STRIPE"
    if clean in {"WALLET"}:
        return "WALLET"
    return "CASH"


def payment_out(payment: Optional[AppointmentPayment]) -> Optional[dict]:
    if payment is None:
        return None
    return {
        "id": str(payment.id),
        "appointment_id": str(payment.appointment_id),
        "amount_cents": payment.amount_cents,
        "amount": amount(payment.amount_cents),
        "refunded_cents": payment.refunded_cents,
        "refunded": amount(payment.refunded_cents),
        "currency": payment.currency,
        "status": payment.status,
        "method": payment.method,
        "online": (payment.method or "").upper() == "STRIPE",
        "refund_pending": payment.status == "REFUND_PENDING",
        "stripe_checkout_url": payment.stripe_checkout_url,
        "paid_at": payment.paid_at.isoformat() if payment.paid_at else None,
        "created_at": payment.created_at.isoformat() if payment.created_at else None,
    }


def get_or_create_payment(db: Session, appointment: Appointment) -> AppointmentPayment:
    payment = db.query(AppointmentPayment).filter(
        AppointmentPayment.appointment_id == appointment.id
    ).first()
    if payment is not None:
        return payment
    fee = doctor_fee_cents(db, appointment.doctor)
    payment = AppointmentPayment(
        appointment_id=appointment.id,
        patient_id=appointment.patient_id,
        hospital_id=appointment.hospital_id,
        amount_cents=fee,
        currency="EGP",
        status="PENDING",
        method="CASH",
    )
    db.add(payment)
    db.flush()
    return payment


def prepare_appointment_payment(
    db: Session, appointment: Appointment, payment_method: Optional[str] = None,
    amount_cents: Optional[int] = None,
) -> AppointmentPayment:
    """Record the patient's chosen payment option without charging anything.

    The fee is only marked PAID by Stripe (online) or by reception staff
    (pay-at-reception). This deliberately replaces the old automatic wallet
    debit so the patient explicitly chooses one of the two options.

    ``amount_cents`` lets booking apply a benefit (for example the 50% staff
    self-booking discount) once. Later Stripe/reception steps preserve the
    stored amount instead of overwriting it with the doctor's full fee.
    """
    payment = get_or_create_payment(db, appointment)
    if payment.status in {"PAID", "REFUNDED", "REFUND_PENDING"}:
        return payment
    if amount_cents is not None and amount_cents >= 0:
        payment.amount_cents = int(amount_cents)
    elif payment.amount_cents <= 0:
        payment.amount_cents = doctor_fee_cents(db, appointment.doctor)
    method = normalize_payment_method(payment_method)
    if method == "WALLET":
        # Explicit legacy wallet payment remains available to callers that ask
        # for it, but no booking flow uses it any more.
        return charge_appointment(db, appointment)
    payment.method = method
    payment.status = "PENDING"
    db.flush()
    return payment


def collect_appointment_payment(
    db: Session, actor, appointment_id, method: str = "CASH"
) -> dict:
    """Reception marks an appointment as paid when the patient arrives.

    Allowed for staff with ``appointments:modify`` inside the same hospital.
    This covers both reception-choice bookings and online bookings where the
    patient decided to pay at the desk instead.
    """
    from app.services import appointment_service

    appointment = appointment_service.get_appointment_entity(db, appointment_id)
    if not actor.is_system_admin:
        if actor.hospital_id != appointment.hospital_id:
            raise PermissionDeniedError("You cannot collect payment for this appointment.")
        actor.require("appointments:modify")
    if appointment.status in {
        AppointmentStatus.CANCELLED.value,
        AppointmentStatus.NO_SHOW.value,
        AppointmentStatus.RESCHEDULED.value,
    }:
        raise ValidationError("Cannot collect payment for a cancelled appointment.")

    payment = get_or_create_payment(db, appointment)
    if payment.status == "PAID":
        return payment_out(payment)
    if payment.status == "REFUNDED":
        raise ConflictError("This payment was already refunded.")
    if payment.amount_cents <= 0:
        payment.amount_cents = doctor_fee_cents(db, appointment.doctor)

    clean_method = (method or "CASH").strip().upper()
    if clean_method not in {"CASH", "CARD", "INSURANCE"}:
        clean_method = "CASH"
    payment.method = clean_method
    payment.status = "PAID"
    payment.paid_at = _utcnow()
    db.flush()

    try:
        from app.services.audit_service import record_audit
        record_audit(
            db,
            user_id=actor.user_id,
            hospital_id=appointment.hospital_id,
            action="appointment.payment_collected",
            resource_type="appointment",
            resource_id=appointment.id,
            details={
                "amount_cents": payment.amount_cents,
                "method": clean_method,
            },
        )
    except Exception:
        pass

    try:
        notify_user(
            db,
            user_id=appointment.patient.user_id,
            type_="appointment.payment_received",
            title="Appointment payment received",
            body=(
                f"{amount(payment.amount_cents)} {payment.currency} was received "
                f"at reception for your appointment."
            ),
            hospital_id=appointment.hospital_id,
            payload={
                "appointment_id": str(appointment.id),
                "amount": amount(payment.amount_cents),
                "currency": payment.currency,
                "method": "RECEPTION",
            },
        )
    except Exception:
        pass

    try:
        add_journey_event(
            db, appointment, "PAYMENT_RECEIVED",
            note="Appointment paid at reception", notify=False,
        )
    except Exception:
        pass

    db.commit()
    db.refresh(payment)
    return payment_out(payment)


def charge_appointment(db: Session, appointment: Appointment) -> AppointmentPayment:
    """Charge the appointment fee from the patient wallet when possible.

    Patients with an insufficient balance keep a PENDING payment and pay at the
    hospital, so the booking flow is never blocked by a missing top-up.
    """
    payment = get_or_create_payment(db, appointment)
    if payment.status in {"PAID", "REFUNDED"}:
        return payment
    wallet = ensure_wallet(db, appointment.patient.user_id)
    if wallet.balance_cents >= payment.amount_cents and payment.amount_cents > 0:
        tx = _record_transaction(
            db, wallet, "DEBIT", payment.amount_cents, "APPOINTMENT",
            reference_type="appointment", reference_id=str(appointment.id),
            description="Appointment booking fee",
        )
        payment.status = "PAID"
        payment.method = "WALLET"
        payment.debit_transaction_id = tx.id
    else:
        payment.status = "PENDING"
        payment.method = "CASH"
    db.flush()
    return payment


def pay_appointment_with_wallet(db: Session, actor, appointment_id) -> dict:
    """Pay an unpaid appointment immediately from the patient's in-app wallet."""
    from app.services import appointment_service

    appointment = appointment_service.get_appointment_entity(db, appointment_id)
    appointment_service._check_patient_ownership(db, actor, appointment)
    if appointment.status in {
        AppointmentStatus.CANCELLED.value,
        AppointmentStatus.COMPLETED.value,
        AppointmentStatus.NO_SHOW.value,
        AppointmentStatus.RESCHEDULED.value,
    }:
        raise ValidationError("This appointment can no longer be paid.")

    payment = get_or_create_payment(db, appointment)
    if payment.status == "PAID":
        return payment_out(payment)
    if payment.status in {"REFUNDED", "REFUND_PENDING"}:
        raise ConflictError("This payment was already refunded.")
    if payment.amount_cents <= 0:
        payment.amount_cents = doctor_fee_cents(db, appointment.doctor)

    wallet = ensure_wallet(db, appointment.patient.user_id)
    if wallet.balance_cents < payment.amount_cents:
        raise InsufficientFundsError("Insufficient wallet balance. Please top up or pay via Paymob.")

    tx = _record_transaction(
        db,
        wallet,
        "DEBIT",
        payment.amount_cents,
        "APPOINTMENT",
        reference_type="appointment",
        reference_id=str(appointment.id),
        description="Appointment booking fee paid from wallet",
    )
    payment.status = "PAID"
    payment.method = "WALLET"
    payment.paid_at = _utcnow()
    payment.debit_transaction_id = tx.id
    db.flush()

    try:
        add_journey_event(
            db,
            appointment,
            "PAYMENT_RECEIVED",
            note="Appointment paid instantly from app wallet",
            notify=False,
        )
    except Exception:
        pass

    db.commit()
    db.refresh(payment)
    out = payment_out(payment) or {}
    out["wallet_balance"] = amount(wallet.balance_cents)
    out["wallet_balance_cents"] = wallet.balance_cents
    return out


def refund_payment_for_cancellation(
    db: Session,
    appointment: Appointment,
    reason: Optional[str] = None,
    refund_to: Optional[str] = None,
) -> tuple[int, Optional[str]]:
    """Refund a paid booking fee exactly once.

    Patients can explicitly choose ``refund_to='WALLET'`` for an instant in-app
    wallet credit, or ``refund_to='BANK'`` to return the funds to their bank/card
    account (which takes 3–14 business days depending on the issuing bank).
    When ``refund_to`` is omitted, the original payment channel is used.
    """
    payment = (
        db.query(AppointmentPayment)
        .filter(AppointmentPayment.appointment_id == appointment.id)
        .first()
    )
    if payment is None or payment.status not in {"PAID", "REFUND_PENDING"}:
        return 0, None
    if payment.status == "REFUND_PENDING":
        return 0, None
    if payment.amount_cents <= payment.refunded_cents:
        return 0, None

    refund_cents = payment.amount_cents - payment.refunded_cents
    method = (getattr(payment, "method", "WALLET") or "WALLET").upper()
    clean_dest = (refund_to or "").strip().upper()

    use_bank = False
    if clean_dest in {"WALLET", "APP_WALLET", "INSTANT_WALLET"}:
        use_bank = False
    elif clean_dest in {"BANK", "CARD", "PAYMOB", "STRIPE"}:
        use_bank = True
    else:
        use_bank = method == "STRIPE"

    if use_bank:
        from app.services import stripe_service

        try:
            refund_id = stripe_service.refund_payment(db, payment, refund_cents)
        except Exception as exc:  # noqa: BLE001 — cancellation must not fail
            logger.warning("Gateway refund failed for %s: %s", appointment.id, exc)
            payment.status = "REFUND_PENDING"
            db.flush()
            return refund_cents, None
        payment.refunded_cents += refund_cents
        payment.status = "REFUNDED"
        payment.method = "STRIPE"
        db.flush()
        try:
            add_journey_event(
                db,
                appointment,
                "REFUND_BANK",
                note="Refund submitted to bank/card account (takes 3-14 business days depending on bank)",
                notify=False,
            )
        except Exception:
            pass
        return refund_cents, refund_id

    target_user_id = (
        appointment.patient.user_id
        if (appointment.patient and appointment.patient.user_id)
        else appointment.created_by
    )
    tx = credit_wallet(
        db,
        target_user_id,
        refund_cents,
        category="REFUND",
        reference_type="appointment",
        reference_id=str(appointment.id),
        description=reason or "Instant appointment cancellation refund to wallet",
    )
    payment.refunded_cents += refund_cents
    payment.status = "REFUNDED"
    payment.method = "WALLET"
    db.flush()
    try:
        add_journey_event(
            db,
            appointment,
            "REFUND_WALLET",
            note="Instant refund credited to app wallet",
            notify=False,
        )
    except Exception:
        pass
    return refund_cents, str(tx.id)


def refund_appointment(
    db: Session,
    actor,
    appointment_id,
    reason: Optional[str] = None,
    refund_to: Optional[str] = None,
) -> dict:
    from app.services import appointment_service

    appointment = appointment_service.get_appointment_entity(db, appointment_id)
    appointment_service._check_patient_ownership(db, actor, appointment)
    if appointment.status not in OPEN_APPOINTMENT_STATUSES:
        raise ValidationError("Refunds are only available before the consultation starts.")
    if appointment.appointment_date < local_today():
        raise ValidationError("This appointment is already in the past.")

    payment = get_or_create_payment(db, appointment)
    if payment.status == "REFUNDED":
        raise ConflictError("This appointment was already refunded.")

    refund_cents, refunded_tx_id = refund_payment_for_cancellation(
        db, appointment, reason, refund_to=refund_to
    )

    db.commit()

    # Cancellation keeps the ticket/queue bookkeeping consistent and notifies
    # the patient; the refund was already credited above.
    appointment_service.cancel_appointment(
        db, actor, appointment.id,
        reason=reason or "Wrong doctor - refund requested",
        note="patient refund",
        refund_to=refund_to,
    )

    db.refresh(payment)
    wallet = ensure_wallet(db, appointment.patient.user_id)
    is_card = (payment.method or "").upper() == "STRIPE"
    refund_pending = payment.status == "REFUND_PENDING"
    if refund_pending or (refund_cents and is_card):
        body = (
            f"{amount(refund_cents)} {payment.currency} refund has been sent to your "
            "bank/card account and takes 3–14 business days depending on your bank."
        )
    elif refund_cents:
        body = (
            f"{amount(refund_cents)} {payment.currency} was refunded instantly to your "
            "in-app wallet and is available immediately."
        )
    else:
        body = "The appointment was cancelled. No paid amount was found for this booking."
    notify_user(
        db,
        user_id=appointment.patient.user_id,
        type_="appointment.refunded",
        title="Appointment refunded",
        body=body,
        hospital_id=appointment.hospital_id,
        payload={
            "appointment_id": str(appointment.id),
            "amount": amount(refund_cents),
            "currency": payment.currency,
            "wallet_balance": amount(wallet.balance_cents),
            "refunded": refund_cents > 0 and not refund_pending,
            "refund_method": "card" if is_card else "wallet",
            "instant": not is_card,
            "refund_pending": refund_pending,
        },
    )
    db.commit()
    return {
        "appointment_id": str(appointment.id),
        "refunded_cents": refund_cents,
        "refunded": amount(refund_cents),
        "refunded_transaction_id": refunded_tx_id,
        "refund_method": "card" if is_card else "wallet",
        "instant": not is_card,
        "estimated_bank_days": "3-14" if is_card else None,
        "refund_pending": refund_pending,
        "currency": payment.currency,
        "wallet_balance_cents": wallet.balance_cents,
        "wallet_balance": amount(wallet.balance_cents),
        "status": appointment.status,
    }


# ---------------------------------------------------------------------------
# Vitals
# ---------------------------------------------------------------------------

def _appointment_for_actor(db: Session, actor, appointment_id) -> Appointment:
    from app.services import appointment_service

    appointment = appointment_service.get_appointment_entity(db, appointment_id)
    if not appointment_service.can_view(db, actor, appointment):
        raise PermissionDeniedError("You cannot access this appointment.")
    return appointment


def vitals_out(v: VitalSigns) -> dict:
    return {
        "id": str(v.id),
        "appointment_id": str(v.appointment_id) if v.appointment_id else None,
        "patient_id": str(v.patient_id),
        "systolic": v.systolic,
        "diastolic": v.diastolic,
        "pulse": v.pulse,
        "temperature_c": (v.temperature_c / 10) if v.temperature_c is not None else None,
        "spo2": v.spo2,
        "weight_kg": (v.weight_g / 1000) if v.weight_g is not None else None,
        "height_cm": v.height_cm,
        "notes": v.notes,
        "recorded_by": str(v.recorded_by) if v.recorded_by else None,
        "recorded_at": v.recorded_at.isoformat() if v.recorded_at else None,
    }


def record_vitals(db: Session, actor, payload: dict) -> dict:
    appointment = _appointment_for_actor(db, actor, payload["appointment_id"])
    if not (
        actor.is_system_admin
        or actor.hospital_role in {
            RoleEnum.NURSE.value, RoleEnum.RECEPTIONIST.value, RoleEnum.DOCTOR.value,
            RoleEnum.HOSPITAL_ADMIN.value, RoleEnum.DEPARTMENT_MANAGER.value,
        }
        or {"patients:manage", "consultations:manage", "checkin:perform"} & actor.permissions
    ):
        raise PermissionDeniedError("Only clinical staff can record vitals.")

    now = _utcnow()
    vital = VitalSigns(
        hospital_id=appointment.hospital_id,
        appointment_id=appointment.id,
        patient_id=appointment.patient_id,
        systolic=payload.get("systolic"),
        diastolic=payload.get("diastolic"),
        pulse=payload.get("pulse"),
        temperature_c=payload.get("temperature_c"),
        spo2=payload.get("spo2"),
        weight_g=payload.get("weight_g"),
        height_cm=payload.get("height_cm"),
        notes=payload.get("notes"),
        recorded_by=actor.user_id,
        recorded_at=now,
    )
    db.add(vital)
    db.add(JourneyEvent(
        hospital_id=appointment.hospital_id,
        appointment_id=appointment.id,
        patient_id=appointment.patient_id,
        event_type="VITALS",
        location=(payload.get("location") or "Vitals room"),
        note=(
            f"BP {vital.systolic}/{vital.diastolic}" if vital.systolic and vital.diastolic else None
        ),
        created_by=actor.user_id,
    ))
    db.commit()
    try:
        notify_user(
            db,
            user_id=appointment.patient.user_id,
            type_="journey.vitals",
            title="Vitals recorded",
            body="Your vital signs were recorded. You can now proceed to the doctor.",
            hospital_id=appointment.hospital_id,
            payload={
                "appointment_id": str(appointment.id),
                "systolic": vital.systolic,
                "diastolic": vital.diastolic,
                "location": payload.get("location") or "Vitals room",
            },
        )
        db.commit()
    except Exception:
        db.rollback()
    return vitals_out(vital)


def list_vitals(db: Session, actor, appointment_id) -> list[dict]:
    appointment = _appointment_for_actor(db, actor, appointment_id)
    rows = (
        db.query(VitalSigns)
        .filter(VitalSigns.appointment_id == appointment.id)
        .order_by(VitalSigns.recorded_at.desc())
        .all()
    )
    return [vitals_out(v) for v in rows]


# ---------------------------------------------------------------------------
# Journey
# ---------------------------------------------------------------------------

def add_journey_event(
    db: Session, appointment: Appointment, event_type: str,
    location: Optional[str] = None, note: Optional[str] = None,
    created_by=None, notify: bool = True,
) -> JourneyEvent:
    event = JourneyEvent(
        hospital_id=appointment.hospital_id,
        appointment_id=appointment.id,
        patient_id=appointment.patient_id,
        event_type=event_type,
        location=location,
        note=note,
        created_by=created_by,
    )
    db.add(event)
    db.flush()
    if notify:
        try:
            notify_user(
                db,
                user_id=appointment.patient.user_id,
                type_="journey.updated",
                title="Visit journey updated",
                body=note or f"Your visit status changed: {event_type}.",
                hospital_id=appointment.hospital_id,
                payload={
                    "appointment_id": str(appointment.id),
                    "event_type": event_type,
                    "location": location,
                    "note": note,
                },
            )
        except Exception:
            pass
    return event


def staff_journey_update(db: Session, actor, appointment_id, event_type: str,
                         location: Optional[str] = None, note: Optional[str] = None) -> dict:
    from app.services import appointment_service

    appointment = appointment_service.get_appointment_entity(db, appointment_id)
    if actor.hospital_id != appointment.hospital_id and not actor.is_system_admin:
        raise PermissionDeniedError("Wrong hospital scope.")
    if not (
        actor.hospital_role in {
            RoleEnum.DOCTOR.value, RoleEnum.RECEPTIONIST.value, RoleEnum.NURSE.value,
            RoleEnum.HOSPITAL_ADMIN.value, RoleEnum.DEPARTMENT_MANAGER.value,
        }
        or {"consultations:manage", "appointments:modify", "patients:manage"} & actor.permissions
    ):
        raise PermissionDeniedError("You cannot update this journey.")
    if actor.hospital_role == RoleEnum.DOCTOR.value:
        doctor = appointment_service.doctor_for_user(db, actor.user_id, actor.hospital_id)
        if doctor and appointment.doctor_id != doctor.id:
            raise PermissionDeniedError("This appointment belongs to another doctor.")
    event = add_journey_event(
        db, appointment, event_type, location=location, note=note, created_by=actor.user_id,
    )
    db.commit()
    return journey_event_out(event)


def journey_event_out(event) -> dict:
    """Accepts JourneyEvent, AppointmentStatusHistory or a synthetic dict."""
    if isinstance(event, dict):
        return event
    return {
        "id": str(event.id),
        "appointment_id": str(event.appointment_id),
        "event_type": event.event_type,
        "location": event.location,
        "note": event.note,
        "created_at": event.created_at.isoformat() if event.created_at else None,
        "source": "journey",
    }


def patient_journey(db: Session, actor, appointment_id) -> dict:
    from app.services import appointment_service

    appointment = appointment_service.get_appointment_entity(db, appointment_id)
    if not appointment_service.can_view(db, actor, appointment):
        raise PermissionDeniedError("You cannot view this journey.")

    items: list[dict] = []
    base = appointment.created_at
    if base:
        items.append({
            "id": f"booked-{appointment.id}",
            "appointment_id": str(appointment.id),
            "event_type": "BOOKED",
            "location": None,
            "note": None,
            "created_at": base.isoformat(),
            "source": "appointment",
        })

    history = (
        db.query(AppointmentStatusHistory)
        .filter(AppointmentStatusHistory.appointment_id == appointment.id)
        .order_by(AppointmentStatusHistory.created_at)
        .all()
    )
    status_map = {
        AppointmentStatus.CONFIRMED.value: "CONFIRMED",
        AppointmentStatus.ARRIVED.value: "CHECK_IN",
        AppointmentStatus.WAITING.value: "QUEUE",
        AppointmentStatus.IN_CONSULTATION.value: "CONSULTATION_START",
        AppointmentStatus.COMPLETED.value: "CONSULTATION_END",
        AppointmentStatus.CANCELLED.value: "CANCELLED",
        AppointmentStatus.NO_SHOW.value: "NO_SHOW",
        AppointmentStatus.RESCHEDULED.value: "RESCHEDULED",
    }
    for h in history:
        items.append({
            "id": str(h.id),
            "appointment_id": str(appointment.id),
            "event_type": status_map.get(h.to_status, h.to_status),
            "location": None,
            "note": h.note,
            "created_at": h.created_at.isoformat() if h.created_at else None,
            "source": "status",
        })

    journeys = (
        db.query(JourneyEvent)
        .filter(JourneyEvent.appointment_id == appointment.id)
        .order_by(JourneyEvent.created_at)
        .all()
    )
    items.extend(journey_event_out(j) for j in journeys)

    vitals = (
        db.query(VitalSigns)
        .filter(VitalSigns.appointment_id == appointment.id)
        .order_by(VitalSigns.recorded_at.desc())
        .first()
    )
    if vitals:
        items.append({
            "id": str(vitals.id),
            "appointment_id": str(appointment.id),
            "event_type": "VITALS_RECORDED",
            "location": None,
            "note": (
                f"BP {vitals.systolic}/{vitals.diastolic}"
                if vitals.systolic and vitals.diastolic else None
            ),
            "created_at": vitals.recorded_at.isoformat() if vitals.recorded_at else None,
            "source": "vitals",
        })

    entry = (
        db.query(QueueEntry)
        .filter(QueueEntry.appointment_id == appointment.id)
        .order_by(QueueEntry.created_at)
        .first()
    )
    if entry and entry.arrival_time:
        items.append({
            "id": f"queue-arrival-{entry.id}",
            "appointment_id": str(appointment.id),
            "event_type": "QUEUE_ARRIVAL",
            "location": None,
            "note": f"Ticket {entry.ticket_number}",
            "created_at": entry.arrival_time.isoformat(),
            "source": "queue",
        })

    def _key(item):
        return item.get("created_at") or ""

    items.sort(key=_key)
    return {
        "appointment": appointment_service.appointment_out(appointment, history=history),
        "events": items,
        "status": appointment.status,
    }


# ---------------------------------------------------------------------------
# Paid doctor consultations
# ---------------------------------------------------------------------------

def _session_query(db: Session):
    return db.query(ConsultationSession).options(
        joinedload(ConsultationSession.doctor).joinedload(Doctor.user),
        joinedload(ConsultationSession.doctor).joinedload(Doctor.department),
        joinedload(ConsultationSession.patient).joinedload(Patient.user),
    )


def session_out(session: ConsultationSession) -> dict:
    doctor = session.doctor
    patient = session.patient
    data = {
        "id": str(session.id),
        "hospital_id": str(session.hospital_id),
        "doctor_id": str(session.doctor_id),
        "doctor_user_id": str(doctor.user_id) if doctor and doctor.user_id else None,
        "doctor_name": doctor.user.full_name if doctor and doctor.user else None,
        "doctor_department": doctor.department.name if doctor and doctor.department else None,
        "patient_id": str(session.patient_id),
        "patient_user_id": str(patient.user_id) if patient and patient.user_id else None,
        "patient_name": patient.user.full_name if patient and patient.user else None,
        "appointment_id": str(session.appointment_id) if session.appointment_id else None,
        "status": session.status,
        "fee_cents": session.fee_cents,
        "fee": amount(session.fee_cents),
        "currency": session.currency,
        "started_at": session.started_at.isoformat() if session.started_at else None,
        "ended_at": session.ended_at.isoformat() if session.ended_at else None,
        "last_message_at": session.last_message_at.isoformat() if session.last_message_at else None,
    }
    return data


def message_out(message: ConsultationMessage) -> dict:
    return {
        "id": str(message.id),
        "session_id": str(message.session_id),
        "sender_id": str(message.sender_id),
        "body": message.body,
        "created_at": message.created_at.isoformat() if message.created_at else None,
    }


def _load_session(db: Session, session_id) -> ConsultationSession:
    session = _session_query(db).filter(
        ConsultationSession.id == _as_uuid(session_id)
    ).first()
    if session is None:
        raise NotFoundError("Consultation not found.")
    return session


def _can_access_session(db: Session, actor, session: ConsultationSession) -> bool:
    if actor.is_system_admin:
        return True
    patient = db.query(Patient).filter(Patient.user_id == actor.user_id).first()
    if patient and patient.id == session.patient_id:
        return True
    doctor = db.query(Doctor).filter(
        Doctor.user_id == actor.user_id,
        Doctor.id == session.doctor_id,
        Doctor.deleted_at.is_(None),
    ).first()
    if doctor is not None:
        return True
    if actor.hospital_id == session.hospital_id and "appointments:read:all" in actor.permissions:
        return True
    return False


def request_consultation(db: Session, actor, payload: dict) -> dict:
    from app.services import appointment_service

    patient = db.query(Patient).filter(Patient.user_id == actor.user_id).first()
    if patient is None:
        patient = Patient(user_id=actor.user_id)
        db.add(patient)
        db.flush()

    doctor = db.query(Doctor).options(
        joinedload(Doctor.user), joinedload(Doctor.department)
    ).filter(Doctor.id == _as_uuid(payload["doctor_id"])).first()
    if doctor is None or not doctor.is_active:
        raise NotFoundError("Doctor not found.")
    if doctor.user_id == actor.user_id:
        raise ValidationError("You cannot start an online consultation with yourself.")

    profile = ensure_doctor_profile(db, doctor)
    if not profile.chat_enabled:
        raise ValidationError("This doctor does not accept online consultations right now.")

    appointment = None
    if payload.get("appointment_id"):
        appointment = db.query(Appointment).filter(
            Appointment.id == _as_uuid(payload["appointment_id"])
        ).first()
        if appointment is None:
            raise NotFoundError("Appointment not found.")
        if appointment.patient_id != patient.id:
            raise PermissionDeniedError("This appointment belongs to another patient.")
        if appointment.doctor_id != doctor.id:
            raise ValidationError("The appointment is with another doctor.")

    existing = _session_query(db).filter(
        ConsultationSession.patient_id == patient.id,
        ConsultationSession.doctor_id == doctor.id,
        ConsultationSession.status == "ACTIVE",
    ).order_by(ConsultationSession.started_at.desc()).first()
    if existing is not None:
        data = session_out(existing)
        data["messages"] = session_messages(existing, db)
        return data

    fee = profile.chat_fee_cents
    if appointment_service.is_staff_actor(actor):
        fee = appointment_service.staff_self_booking_amount_cents(fee)

    session_id = uuid.uuid4()
    req_method = (payload.get("payment_method") or "").strip().upper()
    tx_id = None
    if req_method == "WALLET" and fee > 0:
        tx = debit_wallet(
            db,
            actor.user_id,
            fee,
            category="CONSULTATION",
            reference_type="consultation",
            reference_id=str(session_id),
            description=f"Online consultation with {doctor.user.full_name}",
        )
        tx_id = tx.id

    session = ConsultationSession(
        id=session_id,
        hospital_id=doctor.hospital_id,
        doctor_id=doctor.id,
        patient_id=patient.id,
        appointment_id=appointment.id if appointment else None,
        status="ACTIVE",
        fee_cents=fee,
        currency=profile.currency,
        debit_transaction_id=tx_id,
        started_at=_utcnow(),
    )
    db.add(session)
    db.add(JourneyEvent(
        hospital_id=doctor.hospital_id,
        appointment_id=appointment.id if appointment else None,
        patient_id=patient.id,
        event_type="ONLINE_CONSULTATION",
        location="PulseOps chat",
        note="Online consultation started via Wallet" if tx_id else "Online consultation started via Paymob Egypt",
        created_by=actor.user_id,
    ))
    db.commit()
    db.refresh(session)
    try:
        patient_name = patient.user.full_name if patient.user else "Patient"
        notify_user(
            db,
            user_id=doctor.user_id,
            type_="consultation.requested",
            title="New online consultation",
            body=f"{patient_name} started an online consultation.",
            hospital_id=doctor.hospital_id,
            payload={
                "session_id": str(session.id),
                "patient": patient_name,
                "fee": amount(fee),
            },
        )
        db.commit()
    except Exception:
        db.rollback()
    return session_out(_load_session(db, session.id))


def list_consultations(db: Session, actor, mode: Optional[str] = None) -> list[dict]:
    query = _session_query(db)
    patient = db.query(Patient).filter(Patient.user_id == actor.user_id).first()
    doctor_rows = db.query(Doctor).filter(
        Doctor.user_id == actor.user_id, Doctor.deleted_at.is_(None)
    ).all()
    doctor_ids = [d.id for d in doctor_rows]
    clean_mode = (mode or "").strip().lower()

    if clean_mode == "patient":
        if patient is None:
            return []
        query = query.filter(ConsultationSession.patient_id == patient.id)
    elif clean_mode == "doctor":
        if not doctor_ids:
            return []
        query = query.filter(ConsultationSession.doctor_id.in_(doctor_ids))
    elif doctor_ids:
        if patient is not None:
            query = query.filter(
                or_(
                    ConsultationSession.doctor_id.in_(doctor_ids),
                    ConsultationSession.patient_id == patient.id,
                )
            )
        else:
            query = query.filter(ConsultationSession.doctor_id.in_(doctor_ids))
    elif patient is not None and not actor.hospital_role:
        query = query.filter(ConsultationSession.patient_id == patient.id)
    elif actor.hospital_id and "appointments:read:all" in actor.permissions:
        if patient is not None:
            query = query.filter(
                or_(
                    ConsultationSession.hospital_id == actor.hospital_id,
                    ConsultationSession.patient_id == patient.id,
                )
            )
        else:
            query = query.filter(ConsultationSession.hospital_id == actor.hospital_id)
    elif patient is not None:
        query = query.filter(ConsultationSession.patient_id == patient.id)
    else:
        return []
    sessions = query.order_by(ConsultationSession.started_at.desc()).limit(100).all()
    return [session_out(s) for s in sessions]


def session_messages(session: ConsultationSession, db: Session) -> list[dict]:
    rows = (
        db.query(ConsultationMessage)
        .filter(ConsultationMessage.session_id == session.id)
        .order_by(ConsultationMessage.created_at)
        .all()
    )
    return [message_out(m) for m in rows]


def get_consultation(db: Session, actor, session_id) -> dict:
    session = _load_session(db, session_id)
    if not _can_access_session(db, actor, session):
        raise PermissionDeniedError("You cannot view this consultation.")
    data = session_out(session)
    data["messages"] = session_messages(session, db)
    return data


def send_consultation_message(db: Session, actor, session_id, body: str) -> dict:
    session = _load_session(db, session_id)
    if not _can_access_session(db, actor, session):
        raise PermissionDeniedError("You cannot send messages in this consultation.")
    if session.status != "ACTIVE":
        raise ValidationError("This consultation has ended.")
    text = (body or "").strip()
    if not text:
        raise ValidationError("Message cannot be empty.")
    message = ConsultationMessage(
        session_id=session.id, sender_id=actor.user_id, body=text[:4000],
    )
    db.add(message)
    session.last_message_at = _utcnow()
    db.commit()
    db.refresh(message)

    patient = db.query(Patient).filter(Patient.id == session.patient_id).first()
    doctor = db.query(Doctor).filter(Doctor.id == session.doctor_id).first()
    recipient = None
    if doctor and doctor.user_id != actor.user_id:
        recipient = doctor.user_id
    elif patient and patient.user_id != actor.user_id:
        recipient = patient.user_id
    if recipient:
        try:
            notify_user(
                db,
                user_id=recipient,
                type_="consultation.message",
                title="New consultation message",
                body=text[:120],
                hospital_id=session.hospital_id,
                payload={
                    "session_id": str(session.id),
                    "preview": text[:120],
                    "sender_role": (
                        "DOCTOR"
                        if doctor and doctor.user_id == actor.user_id
                        else "PATIENT"
                    ),
                },
            )
            db.commit()
        except Exception:
            db.rollback()
    return message_out(message)


def end_consultation(db: Session, actor, session_id) -> dict:
    session = _load_session(db, session_id)
    if not _can_access_session(db, actor, session):
        raise PermissionDeniedError("You cannot end this consultation.")
    if session.status != "ACTIVE":
        return session_out(session)
    session.status = "ENDED"
    session.ended_at = _utcnow()
    db.commit()

    patient = db.query(Patient).filter(Patient.id == session.patient_id).first()
    doctor = db.query(Doctor).filter(Doctor.id == session.doctor_id).first()
    if doctor and doctor.user_id == actor.user_id:
        ended_by = "DOCTOR"
    elif patient and patient.user_id == actor.user_id:
        ended_by = "PATIENT"
    else:
        ended_by = "STAFF"
    recipients = []
    if doctor is not None:
        recipients.append(doctor.user_id)
    if patient is not None:
        recipients.append(patient.user_id)
    try:
        for recipient in dict.fromkeys(recipients):
            if recipient == actor.user_id:
                continue
            notify_user(
                db,
                user_id=recipient,
                type_="consultation.ended",
                title="Consultation ended",
                body="This paid consultation has ended.",
                hospital_id=session.hospital_id,
                payload={
                    "session_id": str(session.id),
                    "ended_by": ended_by,
                },
            )
        db.commit()
    except Exception:
        db.rollback()
    return session_out(session)


# ---------------------------------------------------------------------------
# Ratings
# ---------------------------------------------------------------------------

def rating_out(r: Rating) -> dict:
    return {
        "id": str(r.id),
        "appointment_id": str(r.appointment_id) if r.appointment_id else None,
        "doctor_id": str(r.doctor_id) if r.doctor_id else None,
        "receptionist_user_id": str(r.receptionist_user_id) if r.receptionist_user_id else None,
        "doctor_stars": r.doctor_stars,
        "receptionist_stars": r.receptionist_stars,
        "comment": r.comment,
        "created_at": r.created_at.isoformat() if r.created_at else None,
    }


def rate_visit(db: Session, actor, payload: dict) -> dict:
    patient = db.query(Patient).filter(Patient.user_id == actor.user_id).first()
    if patient is None:
        raise PermissionDeniedError("Only patients can rate a visit.")

    doctor_stars = payload.get("doctor_stars")
    receptionist_stars = payload.get("receptionist_stars")
    if doctor_stars is None and receptionist_stars is None:
        raise ValidationError("Choose at least one rating.")
    for value in (doctor_stars, receptionist_stars):
        if value is not None and (int(value) < 1 or int(value) > 5):
            raise ValidationError("Ratings must be between 1 and 5 stars.")

    appointment = None
    hospital_id = None
    doctor_id = None
    if payload.get("appointment_id"):
        appointment = db.query(Appointment).filter(
            Appointment.id == _as_uuid(payload["appointment_id"]),
            Appointment.patient_id == patient.id,
        ).first()
        if appointment is None:
            raise NotFoundError("Appointment not found.")
        if appointment.status != AppointmentStatus.COMPLETED.value:
            raise ValidationError("You can rate a visit after it is completed.")
        hospital_id = appointment.hospital_id
        doctor_id = appointment.doctor_id
    if payload.get("doctor_id"):
        doctor = db.get(Doctor, _as_uuid(payload["doctor_id"]))
        if doctor is None:
            raise NotFoundError("Doctor not found.")
        doctor_id = doctor.id
        hospital_id = hospital_id or doctor.hospital_id
    if payload.get("receptionist_user_id"):
        receptionist = db.get(User, _as_uuid(payload["receptionist_user_id"]))
        if receptionist is None:
            raise NotFoundError("Receptionist not found.")
    if hospital_id is None:
        raise ValidationError("A hospital context is required.")

    existing = db.query(Rating).filter(
        Rating.patient_id == patient.id,
        Rating.appointment_id == (appointment.id if appointment else None),
    ).first()
    rating = existing or Rating(
        hospital_id=hospital_id,
        patient_id=patient.id,
        appointment_id=appointment.id if appointment else None,
        doctor_id=doctor_id,
    )
    rating.hospital_id = hospital_id
    rating.doctor_id = doctor_id
    rating.receptionist_user_id = (
        _as_uuid(payload["receptionist_user_id"]) if payload.get("receptionist_user_id") else rating.receptionist_user_id
    )
    rating.doctor_stars = int(doctor_stars) if doctor_stars is not None else rating.doctor_stars
    rating.receptionist_stars = (
        int(receptionist_stars) if receptionist_stars is not None else rating.receptionist_stars
    )
    rating.comment = (payload.get("comment") or rating.comment or "")[:1000] or None
    if existing is None:
        db.add(rating)
        db.flush()

    # Recompute the doctor aggregates from source of truth.
    if rating.doctor_id:
        doctor = db.get(Doctor, rating.doctor_id)
        if doctor is not None:
            profile = ensure_doctor_profile(db, doctor)
            rows = db.query(Rating.doctor_stars).filter(
                Rating.doctor_id == doctor.id,
                Rating.doctor_stars.isnot(None),
            ).all()
            values = [r[0] for r in rows]
            profile.rating_sum = sum(values)
            profile.rating_count = len(values)
    db.commit()
    return rating_out(rating)


def list_my_ratings(db: Session, actor) -> list[dict]:
    patient = db.query(Patient).filter(Patient.user_id == actor.user_id).first()
    if patient is None:
        return []
    rows = (
        db.query(Rating)
        .filter(Rating.patient_id == patient.id)
        .order_by(Rating.created_at.desc())
        .all()
    )
    return [rating_out(r) for r in rows]


# ---------------------------------------------------------------------------
# Doctor multi-hospital affiliations
# ---------------------------------------------------------------------------

def doctor_affiliations(db: Session, actor) -> list[dict]:
    query = db.query(Doctor).options(
        joinedload(Doctor.department).joinedload(Department.hospital),
    ).filter(Doctor.user_id == actor.user_id, Doctor.deleted_at.is_(None))
    doctors = query.all()
    today = local_today()
    result = []
    for doctor in doctors:
        today_count = db.query(func.count(Appointment.id)).filter(
            Appointment.doctor_id == doctor.id,
            Appointment.appointment_date == today,
            Appointment.status.notin_([
                AppointmentStatus.CANCELLED.value,
                AppointmentStatus.RESCHEDULED.value,
            ]),
        ).scalar() or 0
        upcoming = db.query(func.count(Appointment.id)).filter(
            Appointment.doctor_id == doctor.id,
            Appointment.appointment_date >= today,
            Appointment.status.in_(list(OPEN_APPOINTMENT_STATUSES)),
        ).scalar() or 0
        hospital = doctor.department.hospital if doctor.department else None
        result.append({
            "doctor_id": str(doctor.id),
            "hospital": {
                "id": str(hospital.id), "name": hospital.name, "code": hospital.code,
                "city": hospital.city,
            } if hospital else None,
            "department": doctor.department.name if doctor.department else None,
            "is_active": doctor.is_active,
            "today_appointments": today_count,
            "upcoming_appointments": upcoming,
            "is_current": actor.hospital_id == doctor.hospital_id,
            "profile": doctor_profile_out(db, doctor),
        })
    return result


# ---------------------------------------------------------------------------
# Team role promotion (patients -> staff)
# ---------------------------------------------------------------------------

PROMOTABLE_ROLES = {
    RoleEnum.DOCTOR.value, RoleEnum.RECEPTIONIST.value, RoleEnum.NURSE.value,
    RoleEnum.DEPARTMENT_MANAGER.value, RoleEnum.HOSPITAL_ADMIN.value,
    RoleEnum.SYSTEM_ADMIN.value,
}
HOSPITAL_SCOPED_ROLES = PROMOTABLE_ROLES - {RoleEnum.SYSTEM_ADMIN.value}


def resolve_team_hospital(
    actor, requested_hospital_id=None, *, required: bool = True,
) -> Optional[uuid.UUID]:
    """Resolve the tenant scope for team and role operations.

    Hospital admins are permanently pinned to their own hospital. Platform
    administrators may act on any hospital and must pass one explicitly when a
    hospital-scoped operation requires it.
    """
    requested = _as_uuid(requested_hospital_id) if requested_hospital_id else None
    if actor.is_system_admin:
        if requested is None and required:
            raise ValidationError("A hospital context is required.")
        return requested
    if actor.hospital_id is None:
        raise PermissionDeniedError("A hospital context is required.")
    if requested is not None and requested != actor.hospital_id:
        raise PermissionDeniedError("You cannot manage another hospital's team.")
    return actor.hospital_id


def resolve_assignment_hospital(actor, requested_hospital_id, role: str) -> Optional[uuid.UUID]:
    """Return the target hospital for a role assignment.

    ``SYSTEM_ADMIN`` is a global grant with no hospital scope. Every other
    promotable role belongs to exactly one hospital.
    """
    role = (role or "").upper()
    if role == RoleEnum.SYSTEM_ADMIN.value:
        if not actor.is_system_admin:
            raise PermissionDeniedError(
                "Only a platform administrator can grant system admin access."
            )
        return None
    return resolve_team_hospital(actor, requested_hospital_id, required=True)


def search_promotable_users(
    db: Session, hospital_id: Optional[uuid.UUID], search: str,
) -> list[dict]:
    like = f"%{(search or '').lower()}%"
    members = set()
    if hospital_id is not None:
        members = {
            row.user_id for row in db.query(HospitalUser.user_id).filter(
                HospitalUser.hospital_id == hospital_id
            ).all()
        }
    users = db.query(User).filter(
        User.deleted_at.is_(None),
        or_(User.email.ilike(like), User.full_name.ilike(like)),
    ).order_by(User.full_name).limit(20).all()
    result = []
    for user in users:
        if user.id in members:
            continue
        membership_roles = sorted({
            m.role_name for m in user.hospital_memberships
            if hospital_id is None or m.hospital_id == hospital_id
        })
        global_roles = set(user.global_role_names)
        if user.is_system_admin:
            global_roles.add(RoleEnum.SYSTEM_ADMIN.value)
        current_roles = sorted(global_roles | set(membership_roles))
        current_role = next(
            (r for r in (RoleEnum.SYSTEM_ADMIN.value, *membership_roles)
             if r in current_roles and r != RoleEnum.PATIENT.value),
            RoleEnum.PATIENT.value if RoleEnum.PATIENT.value in current_roles else None,
        )
        result.append({
            "id": str(user.id),
            "full_name": user.full_name,
            "email": user.email,
            "phone": user.phone,
            "current_role": current_role,
            "current_roles": current_roles,
        })
    return result


def assign_staff_role(
    db: Session, actor, user_id, role: str, department_id=None,
    license_number: Optional[str] = None, consultation_fee_cents: Optional[int] = None,
    hospital_id=None,
) -> dict:
    role = (role or "").upper()
    if role not in PROMOTABLE_ROLES:
        raise ValidationError("This role cannot be assigned.")
    user = db.get(User, _as_uuid(user_id))
    if user is None or user.deleted_at is not None:
        raise NotFoundError("User not found.")

    resolved_hospital = resolve_assignment_hospital(actor, hospital_id, role)
    if role == RoleEnum.SYSTEM_ADMIN.value:
        if not user.is_system_admin:
            user.is_system_admin = True
        if RoleEnum.SYSTEM_ADMIN.value not in {r.role_name for r in user.global_roles}:
            db.add(UserRole(user_id=user.id, role_name=RoleEnum.SYSTEM_ADMIN.value))
        if RoleEnum.PATIENT.value not in {r.role_name for r in user.global_roles}:
            db.add(UserRole(user_id=user.id, role_name=RoleEnum.PATIENT.value))
        db.commit()
        from app.services import audit_service
        audit_service.record_audit(
            db, user_id=actor.user_id, hospital_id=None,
            action="user.system_admin_granted", resource_type="user", resource_id=user.id,
            details={"role": role},
        )
        return {
            "user_id": str(user.id),
            "full_name": user.full_name,
            "email": user.email,
            "role": role,
            "hospital_id": None,
            "department_id": None,
        }

    hospital_id = resolved_hospital
    if hospital_id is None:
        raise ValidationError("A hospital context is required.")
    hospital = db.get(Hospital, hospital_id)
    if hospital is None:
        raise NotFoundError("Hospital not found.")
    membership = next(
        (m for m in user.hospital_memberships if m.hospital_id == hospital_id), None
    )
    dept = None
    if department_id:
        dept = db.get(Department, _as_uuid(department_id))
        if dept is None or dept.hospital_id != hospital_id:
            raise NotFoundError("Department not found in this hospital.")
    if role == RoleEnum.DOCTOR.value:
        if dept is None:
            raise ValidationError("Choose a department for the doctor.")
        doctor = db.query(Doctor).filter(
            Doctor.user_id == user.id, Doctor.hospital_id == hospital_id
        ).first()
        if doctor is None:
            doctor = Doctor(
                user_id=user.id,
                hospital_id=hospital_id,
                department_id=dept.id,
                title="Specialist",
                license_number=license_number or f"PROMO-{user.id.hex[:10].upper()}",
                consultation_minutes=20,
                bio=None,
                is_active=True,
            )
            db.add(doctor)
            db.flush()
        else:
            doctor.is_active = True
            doctor.deleted_at = None
            doctor.department_id = dept.id
        profile = ensure_doctor_profile(db, doctor)
        if consultation_fee_cents is not None:
            profile.consultation_fee_cents = int(consultation_fee_cents)
            profile.chat_fee_cents = max(10000, int(int(consultation_fee_cents) * 0.6))

    if membership is None:
        membership = HospitalUser(
            user_id=user.id, hospital_id=hospital_id,
            role_name=role, department_id=dept.id if dept else None,
        )
        db.add(membership)
    else:
        membership.role_name = role
        if dept is not None:
            membership.department_id = dept.id

    if RoleEnum.PATIENT.value not in {r.role_name for r in user.global_roles}:
        db.add(UserRole(user_id=user.id, role_name=RoleEnum.PATIENT.value))
    db.commit()

    from app.services import audit_service
    audit_service.record_audit(
        db, user_id=actor.user_id, hospital_id=hospital_id,
        action="user.role_promoted", resource_type="user", resource_id=user.id,
        details={"role": role},
    )
    return {
        "user_id": str(user.id),
        "full_name": user.full_name,
        "email": user.email,
        "role": role,
        "hospital_id": str(hospital_id),
        "department_id": str(dept.id) if dept else None,
    }


def remove_staff_role(db: Session, actor, user_id, hospital_id=None) -> dict:
    hospital_id = resolve_team_hospital(actor, hospital_id, required=True)
    user = db.get(User, _as_uuid(user_id))
    if user is None:
        raise NotFoundError("User not found.")
    membership = next(
        (m for m in user.hospital_memberships if m.hospital_id == hospital_id), None
    )
    if membership is None:
        raise NotFoundError("This user is not a member of this hospital.")
    db.delete(membership)
    doctor = db.query(Doctor).filter(
        Doctor.user_id == user.id, Doctor.hospital_id == hospital_id
    ).first()
    if doctor is not None:
        doctor.is_active = False
    db.commit()
    from app.services import audit_service
    audit_service.record_audit(
        db, user_id=actor.user_id, hospital_id=hospital_id,
        action="user.role_removed", resource_type="user", resource_id=user.id,
        details={"role": membership.role_name},
    )
    return {"user_id": str(user.id), "role": RoleEnum.PATIENT.value}


def list_system_admins(db: Session, actor) -> list[dict]:
    if not actor.is_system_admin:
        raise PermissionDeniedError("Only a platform administrator can view system admins.")
    users = (
        db.query(User)
        .options(joinedload(User.global_roles))
        .filter(User.deleted_at.is_(None))
        .order_by(User.full_name)
        .all()
    )
    return [
        {
            "user_id": str(user.id),
            "full_name": user.full_name,
            "email": user.email,
            "phone": user.phone,
            "is_active": user.is_active,
            "is_self": user.id == actor.user_id,
        }
        for user in users
        if user.is_system_admin
        or RoleEnum.SYSTEM_ADMIN.value in {r.role_name for r in user.global_roles}
    ]


def remove_system_admin(db: Session, actor, user_id) -> dict:
    if not actor.is_system_admin:
        raise PermissionDeniedError("Only a platform administrator can revoke system admin access.")
    target_id = _as_uuid(user_id)
    if target_id == actor.user_id:
        raise ValidationError("You cannot remove your own platform administrator access.")
    user = db.get(User, _as_uuid(user_id))
    if user is None or user.deleted_at is not None:
        raise NotFoundError("User not found.")
    admins = list_system_admins(db, actor)
    if len(admins) <= 1:
        raise ValidationError("At least one platform administrator must remain.")
    user.is_system_admin = False
    remaining_global = []
    for role in list(user.global_roles):
        if role.role_name == RoleEnum.SYSTEM_ADMIN.value:
            db.delete(role)
        else:
            remaining_global.append(role.role_name)
    if not remaining_global:
        db.add(UserRole(user_id=user.id, role_name=RoleEnum.PATIENT.value))
    db.commit()
    from app.services import audit_service
    audit_service.record_audit(
        db, user_id=actor.user_id, hospital_id=None,
        action="user.system_admin_revoked", resource_type="user", resource_id=user.id,
        details={"role": RoleEnum.SYSTEM_ADMIN.value},
    )
    return {"user_id": str(user.id), "role": RoleEnum.PATIENT.value}


def hospital_team(db: Session, hospital_id: uuid.UUID) -> list[dict]:
    memberships = (
        db.query(HospitalUser)
        .options(joinedload(HospitalUser.user))
        .filter(HospitalUser.hospital_id == hospital_id)
        .order_by(HospitalUser.role_name, HospitalUser.created_at)
        .all()
    )
    result = []
    for m in memberships:
        user = m.user
        if user is None or user.deleted_at is not None:
            continue
        result.append({
            "user_id": str(user.id),
            "full_name": user.full_name,
            "email": user.email,
            "phone": user.phone,
            "role": m.role_name,
            "department_id": str(m.department_id) if m.department_id else None,
            "is_active": user.is_active,
        })
    return result


# ---------------------------------------------------------------------------
# Operational reports
# ---------------------------------------------------------------------------

def build_report(db: Session, hospital_id: uuid.UUID, day: date) -> dict:
    appointments = (
        db.query(Appointment)
        .options(
            joinedload(Appointment.doctor).joinedload(Doctor.department),
        )
        .filter(
            Appointment.hospital_id == hospital_id,
            Appointment.appointment_date == day,
        )
        .all()
    )
    status_counts = {s.value: 0 for s in AppointmentStatus}
    department_counts: dict[str, dict] = {}
    completed_durations: list[float] = []
    wait_minutes: list[float] = []
    for a in appointments:
        status_counts[a.status] = status_counts.get(a.status, 0) + 1
        dept_name = a.doctor.department.name if a.doctor and a.doctor.department else "Unknown"
        bucket = department_counts.setdefault(dept_name, {
            "department": dept_name, "total": 0, "waiting": 0,
            "in_consultation": 0, "completed": 0, "cancelled": 0,
        })
        bucket["total"] += 1
        if a.status in {AppointmentStatus.ARRIVED.value, AppointmentStatus.WAITING.value, "CALLED"}:
            bucket["waiting"] += 1
        elif a.status == AppointmentStatus.IN_CONSULTATION.value:
            bucket["in_consultation"] += 1
        elif a.status == AppointmentStatus.COMPLETED.value:
            bucket["completed"] += 1
        elif a.status in {AppointmentStatus.CANCELLED.value, AppointmentStatus.NO_SHOW.value}:
            bucket["cancelled"] += 1
        if a.consultation_start and a.consultation_end:
            completed_durations.append(
                (a.consultation_end - a.consultation_start).total_seconds() / 60
            )
        if a.arrival_time and a.consultation_start:
            wait_minutes.append(
                (a.consultation_start - a.arrival_time).total_seconds() / 60
            )

    revenue = (
        db.query(func.coalesce(func.sum(AppointmentPayment.amount_cents), 0))
        .join(Appointment, Appointment.id == AppointmentPayment.appointment_id)
        .filter(
            AppointmentPayment.hospital_id == hospital_id,
            AppointmentPayment.status == "PAID",
            Appointment.appointment_date == day,
        )
        .scalar() or 0
    )
    refunds = (
        db.query(func.coalesce(func.sum(AppointmentPayment.refunded_cents), 0))
        .join(Appointment, Appointment.id == AppointmentPayment.appointment_id)
        .filter(
            AppointmentPayment.hospital_id == hospital_id,
            Appointment.appointment_date == day,
        )
        .scalar() or 0
    )
    ratings = (
        db.query(func.avg(Rating.doctor_stars), func.count(Rating.id))
        .filter(Rating.hospital_id == hospital_id, Rating.doctor_stars.isnot(None))
        .first()
    )
    departments = sorted(department_counts.values(), key=lambda x: x["total"], reverse=True)
    bottlenecks = [
        d["department"] for d in departments
        if d["waiting"] >= max(3, d["total"] // 2)
    ]
    report = {
        "hospital_id": str(hospital_id),
        "date": day.isoformat(),
        "total_appointments": len(appointments),
        "checked_in": sum(
            status_counts.get(s.value, 0) for s in (
                AppointmentStatus.ARRIVED, AppointmentStatus.WAITING,
                AppointmentStatus.IN_CONSULTATION, AppointmentStatus.COMPLETED,
            )
        ),
        "status_counts": status_counts,
        "departments": departments,
        "average_wait_minutes": round(sum(wait_minutes) / len(wait_minutes), 1) if wait_minutes else 0,
        "average_consultation_minutes": (
            round(sum(completed_durations) / len(completed_durations), 1)
            if completed_durations else 0
        ),
        "bottlenecks": bottlenecks,
        "revenue_cents": int(revenue),
        "revenue": amount(int(revenue)),
        "refunds_cents": int(refunds),
        "refunds": amount(int(refunds)),
        "average_rating": round(float(ratings[0]), 2) if ratings and ratings[0] is not None else 0,
        "ratings_count": int(ratings[1]) if ratings else 0,
        "generated_at": _utcnow().isoformat(),
    }
    snapshot = db.query(DailyReportSnapshot).filter(
        DailyReportSnapshot.hospital_id == hospital_id,
        DailyReportSnapshot.report_date == day,
    ).first()
    if snapshot is None:
        snapshot = DailyReportSnapshot(
            hospital_id=hospital_id, report_date=day, payload=json.dumps(report)
        )
        db.add(snapshot)
    else:
        snapshot.payload = json.dumps(report)
    db.commit()
    return report


def report_csv(report: dict) -> str:
    buffer = io.StringIO()
    writer = csv.writer(buffer)
    writer.writerow(["PulseOps operational report", report["date"]])
    writer.writerow(["Metric", "Value"])
    writer.writerow(["Total appointments", report["total_appointments"]])
    writer.writerow(["Checked in", report["checked_in"]])
    writer.writerow(["Average wait (minutes)", report["average_wait_minutes"]])
    writer.writerow(["Average consultation (minutes)", report["average_consultation_minutes"]])
    writer.writerow(["Average rating", report["average_rating"]])
    writer.writerow(["Revenue", report["revenue"]])
    writer.writerow(["Refunds", report["refunds"]])
    writer.writerow([])
    writer.writerow(["Department", "Total", "Waiting", "In consultation", "Completed", "Cancelled"])
    for dept in report["departments"]:
        writer.writerow([
            dept["department"], dept["total"], dept["waiting"],
            dept["in_consultation"], dept["completed"], dept["cancelled"],
        ])
    return buffer.getvalue()


def serialize_payment_for_appointment(payment: Optional[AppointmentPayment]) -> Optional[dict]:
    return payment_out(payment)
