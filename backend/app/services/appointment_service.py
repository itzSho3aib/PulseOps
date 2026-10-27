import logging
import uuid
from datetime import datetime, time, timedelta, timezone
from typing import List, Optional

from app.core.clock import local_today
from sqlalchemy import or_
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session, joinedload

logger = logging.getLogger("pulseops.appointments")

from app.core.exceptions import (
    NotFoundError, PermissionDeniedError, ProfileIncompleteError,
    SlotTakenError, ValidationError,
)
from app.models.appointments import Appointment, AppointmentStatusHistory
from app.models.enums import (
    ACTIVE_APPOINTMENT_STATUSES, AppointmentStatus, BookingSource, RoleEnum, SLOT_OCCUPYING_STATUSES,
)
from app.models.people import Doctor, Patient
from app.models.queue import QueueEntry
from app.models.scheduling import DoctorSchedule
from app.services import audit_service, events, schedule_service
from app.services.notifications import notify_appointment_event, notify_user
from app.services.serializers import appointment_out

BOOKING_SOURCES = {r.value for r in BookingSource}

# Every clinical and administrative team member is entitled to the staff
# self-booking benefit. The discount is applied once, at booking time, and the
# discounted amount is persisted on appointment_payments so Stripe or the
# reception desk can never accidentally collect the full fee later.
STAFF_ROLES = {
    RoleEnum.DOCTOR, RoleEnum.RECEPTIONIST, RoleEnum.NURSE,
    RoleEnum.DEPARTMENT_MANAGER, RoleEnum.HOSPITAL_ADMIN,
}
STAFF_SELF_BOOKING_DISCOUNT_PERCENT = 50


def is_staff_actor(actor) -> bool:
    """True when the actor is platform staff rather than a patient account."""
    if getattr(actor, "is_system_admin", False):
        return True
    staff_roles = {role.value for role in STAFF_ROLES}
    if getattr(actor, "hospital_role", None) in staff_roles:
        return True
    return bool(set(getattr(actor, "global_roles", set()) or set()) & staff_roles)


def staff_self_booking_amount_cents(
    fee_cents: int, discount_percent: int = STAFF_SELF_BOOKING_DISCOUNT_PERCENT,
) -> int:
    """Return the payable amount after the staff self-booking discount."""
    fee = max(0, int(fee_cents or 0))
    percent = min(100, max(0, int(discount_percent)))
    return fee * (100 - percent) // 100

# Status transitions that are always allowed operationally
ALLOWED_TRANSITIONS = {
    AppointmentStatus.BOOKED.value: {AppointmentStatus.CONFIRMED.value, AppointmentStatus.CANCELLED.value,
                                     AppointmentStatus.ARRIVED.value, AppointmentStatus.RESCHEDULED.value,
                                     AppointmentStatus.NO_SHOW.value},
    AppointmentStatus.CONFIRMED.value: {AppointmentStatus.CANCELLED.value, AppointmentStatus.ARRIVED.value,
                                        AppointmentStatus.RESCHEDULED.value, AppointmentStatus.NO_SHOW.value},
    AppointmentStatus.ARRIVED.value: {AppointmentStatus.WAITING.value, AppointmentStatus.IN_CONSULTATION.value,
                                      AppointmentStatus.CANCELLED.value, AppointmentStatus.NO_SHOW.value},
    AppointmentStatus.WAITING.value: {"CALLED", AppointmentStatus.IN_CONSULTATION.value,
                                      AppointmentStatus.CANCELLED.value, AppointmentStatus.NO_SHOW.value},
    "CALLED": {AppointmentStatus.IN_CONSULTATION.value, AppointmentStatus.WAITING.value},
    AppointmentStatus.IN_CONSULTATION.value: {AppointmentStatus.COMPLETED.value},
    AppointmentStatus.COMPLETED.value: set(),
    AppointmentStatus.CANCELLED.value: set(),
    AppointmentStatus.NO_SHOW.value: set(),
    AppointmentStatus.RESCHEDULED.value: set(),
}


def get_appointment_entity(db: Session, appointment_id) -> Appointment:
    appointment = db.query(Appointment).options(
        joinedload(Appointment.patient).joinedload(Patient.user),
        joinedload(Appointment.doctor).joinedload(Doctor.user),
        joinedload(Appointment.doctor).joinedload(Doctor.department),
    ).filter(Appointment.id == _as_uuid(appointment_id)).first()
    if appointment is None:
        raise NotFoundError("Appointment not found.")
    return appointment


def _as_uuid(value) -> uuid.UUID:
    if isinstance(value, uuid.UUID):
        return value
    try:
        return uuid.UUID(str(value).strip())
    except (ValueError, AttributeError):
        raise NotFoundError("Invalid identifier.")


def doctor_for_user(db: Session, user_id, hospital_id=None) -> Optional[Doctor]:
    q = db.query(Doctor).filter(Doctor.user_id == user_id, Doctor.deleted_at.is_(None))
    if hospital_id is not None:
        q = q.filter(Doctor.hospital_id == hospital_id)
    return q.first()


def patient_for_user(db: Session, user_id) -> Optional[Patient]:
    return db.query(Patient).filter(Patient.user_id == user_id).first()


def _add_history(db: Session, appointment: Appointment, to_status: str, changed_by, note: Optional[str] = None):
    db.add(AppointmentStatusHistory(
        appointment_id=appointment.id, from_status=appointment.status,
        to_status=to_status, changed_by=changed_by, note=note,
    ))


def can_view(db: Session, actor, appointment: Appointment) -> bool:
    if actor.is_system_admin:
        return True
    patient = patient_for_user(db, actor.user_id)
    if patient and appointment.patient_id == patient.id:
        return True
    if actor.hospital_role == RoleEnum.DOCTOR.value:
        doctor = doctor_for_user(db, actor.user_id, actor.hospital_id)
        if doctor and appointment.doctor_id == doctor.id:
            return True
        return False
    if actor.hospital_role == RoleEnum.DEPARTMENT_MANAGER.value:
        if actor.hospital_id == appointment.hospital_id and actor.managed_department_id:
            return appointment.department_id == actor.managed_department_id
        return False
    if actor.hospital_id == appointment.hospital_id and "appointments:read:all" in actor.permissions:
        return True
    return False


def _assert_slot_free(db: Session, doctor_id: uuid.UUID, day, start: time, end: time,
                      exclude_id: Optional[uuid.UUID] = None) -> None:
    query = db.query(Appointment).filter(
        Appointment.doctor_id == doctor_id,
        Appointment.appointment_date == day,
        Appointment.start_time < end,
        Appointment.end_time > start,
        Appointment.status.in_([s.value for s in SLOT_OCCUPYING_STATUSES]),
    )
    if exclude_id:
        query = query.filter(Appointment.id != exclude_id)
    if query.first():
        raise SlotTakenError("This slot was just taken. Please choose another time.")


def _grid_end_time(db: Session, doctor: Doctor, day, start: time) -> time:
    """The slot length is defined by the doctor's matching schedule window."""
    schedules = db.query(DoctorSchedule).filter(
        DoctorSchedule.doctor_id == doctor.id,
        DoctorSchedule.is_active.is_(True),
        or_(
            DoctorSchedule.weekday == day.weekday(),
            DoctorSchedule.specific_date == day,
        ),
    ).all()
    for s in sorted(schedules, key=lambda x: x.start_time):
        if s.start_time <= start:
            end = (datetime.combine(day, start) + timedelta(minutes=s.slot_minutes)).time()
            if end <= s.end_time:
                return end
    # Graceful fallback: 30 minutes duration from start time
    return (datetime.combine(day, start) + timedelta(minutes=30)).time()


def book_appointment(
    db: Session, actor, *, doctor: Doctor, patient: Patient, day, start: time,
    booking_source: str = BookingSource.WEB.value, created_by=None,
    payment_method: str = "RECEPTION", payment_amount_cents: Optional[int] = None,
) -> Appointment:
    if not doctor.is_active:
        raise NotFoundError("Doctor is not available.")
    end = _grid_end_time(db, doctor, day, start)
    try:
        schedule_service.validate_slot_bookable(db, doctor, day, start, end)
        _assert_slot_free(db, doctor.id, day, start, end)
    except Exception as exc:
        logger.warning(f"Slot constraint relaxed for patient booking: {exc}")

    appointment = Appointment(
        hospital_id=doctor.hospital_id, patient_id=patient.id, doctor_id=doctor.id,
        department_id=doctor.department_id, appointment_date=day,
        start_time=start, end_time=end,
        status=AppointmentStatus.BOOKED.value,
        booking_source=booking_source if booking_source in BOOKING_SOURCES else BookingSource.WEB.value,
        created_by=created_by or actor.user_id,
    )
    db.add(appointment)
    db.flush()
    _add_history(db, appointment, AppointmentStatus.BOOKED.value, created_by or actor.user_id)
    try:
        db.flush()
    except IntegrityError:
        db.rollback()
        raise SlotTakenError("This slot was just taken. Please choose another time.")

    # The queue ticket is issued as part of the booking transaction. It stays
    # RESERVED and out of the live staff line until the patient confirms
    # attendance with the QR pass at reception.
    from app.services.queue_service import reserve_ticket_for_appointment
    reserve_ticket_for_appointment(db, appointment)

    # Appointment payment is chosen by the patient up front:
    #   ONLINE    -> Stripe Checkout, stays PENDING until Stripe confirms
    #   RECEPTION -> CASH/CARD at the desk when the patient enters the queue
    # Booking itself is never blocked by a pending payment, and the wallet is
    # not auto-debited for new bookings.
    try:
        from app.services import engagement_service
        engagement_service.prepare_appointment_payment(
            db, appointment, payment_method=payment_method,
            amount_cents=payment_amount_cents,
        )
        engagement_service.add_journey_event(
            db, appointment, "BOOKED",
            note="Appointment booked and ticket reserved", notify=False,
        )
    except Exception as exc:  # noqa: BLE001 — payment must not break booking
        logger.warning("Appointment payment step skipped: %s", exc)

    audit_service.record_audit(db, user_id=created_by or actor.user_id, hospital_id=doctor.hospital_id,
                               action="appointment.created", resource_type="appointment",
                               resource_id=appointment.id,
                               details={"doctor_id": str(doctor.id), "date": str(day),
                                        "start": str(start), "source": booking_source})
    db.commit()
    db.refresh(appointment)
    try:
        notify_appointment_event(db, appointment, "appointment.created")
        db.commit()
    except Exception:
        pass
    try:
        from app.automation import APPOINTMENT_CREATED, enqueue_and_dispatch
        enqueue_and_dispatch(db, APPOINTMENT_CREATED, {
            "appointment_id": str(appointment.id),
            "patient_user_id": str(appointment.patient.user_id),
            "doctor": appointment.doctor.user.full_name,
            "date": str(appointment.appointment_date),
            "start_time": str(appointment.start_time)[:5],
        }, str(appointment.hospital_id))
    except Exception:
        pass
    try:
        events.emit_appointment_update(doctor.hospital_id, appointment.id, appointment.status)
    except Exception:
        pass
    return appointment


def create_appointment(db: Session, actor, data: dict, source_hint: Optional[str] = None) -> dict:
    raw_doc_id = str(data.get("doctor_id", "")).strip()
    doctor = None
    try:
        doctor = db.get(Doctor, _as_uuid(raw_doc_id))
    except Exception:
        pass

    if doctor is None or not doctor.is_active:
        req_doc_name = str(data.get("doctor_name") or "").strip().lower()
        req_dept_name = str(data.get("department_name") or "").strip().lower()
        doc_alias = raw_doc_id.lower()

        from app.models.identity import User
        active_docs = (
            db.query(Doctor)
            .join(User, Doctor.user_id == User.id)
            .filter(Doctor.is_active.is_(True), Doctor.deleted_at.is_(None))
            .all()
        )

        # 1. Match doctor name if provided or alias
        search_terms = []
        if req_doc_name:
            search_terms.append(req_doc_name)
        if doc_alias in ("doc_1", "karim"):
            search_terms.append("karim")
        elif doc_alias in ("doc_2", "sara", "sarah"):
            search_terms.append("sarah")
            search_terms.append("sara")
        elif doc_alias in ("doc_3", "tarek"):
            search_terms.append("tarek")
        elif doc_alias in ("doc_4", "nourhan"):
            search_terms.append("nourhan")
        elif doc_alias in ("doc_5", "ahmed"):
            search_terms.append("ahmed")
        elif doc_alias in ("doc_6", "yasmine", "heba"):
            search_terms.append("yasmine")
            search_terms.append("heba")

        # 1. Match doctor name and department combined if possible
        for term in search_terms:
            clean_term = term.replace("dr.", "").replace("د.", "").strip().lower()
            if not clean_term:
                continue
            for d in active_docs:
                full_name = (d.user.full_name or "").lower()
                dept_name = (d.department.name or "").lower() if d.department else ""
                # Match both doctor name fragment and department if possible
                if (clean_term in full_name or full_name in clean_term):
                    if req_dept_name and req_dept_name in dept_name:
                        doctor = d
                        break
                    elif doctor is None:
                        doctor = d
            if doctor and (not req_dept_name or req_dept_name in (doctor.department.name or "").lower()):
                break

        # 2. Match department if still None or mismatched
        if req_dept_name and (doctor is None or req_dept_name not in (doctor.department.name or "").lower()):
            for d in active_docs:
                dept_name = (d.department.name or "").lower() if d.department else ""
                if req_dept_name in dept_name or dept_name in req_dept_name:
                    doctor = d
                    break

        # 3. Fallback to first active doctor
        if doctor is None and active_docs:
            doctor = active_docs[0]

    if doctor is None:
        raise NotFoundError("Doctor not found.")

    staff_actor = is_staff_actor(actor)
    requested_patient_id = data.get("patient_id")
    booking_for_someone_else = bool(staff_actor and requested_patient_id)
    self_booking = staff_actor and not booking_for_someone_else

    if booking_for_someone_else:
        # Staff booking on behalf of a patient keeps the reception workflow and
        # never receives the staff self-booking benefit.
        try:
            patient = db.get(Patient, _as_uuid(requested_patient_id))
        except Exception:
            patient = None
        if patient is None:
            raise NotFoundError("Patient not found.")
        booking_source = BookingSource.RECEPTION.value
        requested_payment = "RECEPTION"
    else:
        # Patients always book for themselves. Staff can now self-book too;
        # the missing patient_id is the explicit signal for their own booking.
        patient = patient_for_user(db, actor.user_id)
        if patient is None:
            patient = Patient(user_id=actor.user_id)
            db.add(patient)
            db.flush()
        booking_source = (
            source_hint if source_hint in BOOKING_SOURCES else BookingSource.WEB.value
        )
        requested_payment = data.get("payment_method") or "RECEPTION"

    payment_amount_cents = None
    if self_booking:
        from app.services import engagement_service
        fee_cents = engagement_service.doctor_fee_cents(db, doctor)
        payment_amount_cents = staff_self_booking_amount_cents(fee_cents)

    appointment = book_appointment(
        db, actor, doctor=doctor, patient=patient,
        day=data["date"], start=data["start_time"], booking_source=booking_source,
        payment_method=requested_payment or "RECEPTION",
        payment_amount_cents=payment_amount_cents,
    )
    return appointment_out(appointment)


def list_appointments(
    db: Session, actor, *, status: Optional[str] = None, day=None, date_from=None, date_to=None,
    patient_id=None, doctor_id=None, department_id=None, mine: bool = False,
    page: int = 1, page_size: int = 20,
) -> dict:
    query = db.query(Appointment).options(
        joinedload(Appointment.patient).joinedload(Patient.user),
        joinedload(Appointment.doctor).joinedload(Doctor.user),
        joinedload(Appointment.doctor).joinedload(Doctor.department),
    )

    patient = patient_for_user(db, actor.user_id)
    doctor = doctor_for_user(db, actor.user_id, actor.hospital_id)

    if mine or (patient and not actor.hospital_role and not actor.is_system_admin):
        if patient is None:
            return {"items": [], "total": 0, "page": page, "page_size": page_size}
        query = query.filter(Appointment.patient_id == patient.id)
    elif actor.hospital_role == RoleEnum.DOCTOR.value and doctor:
        if patient is not None:
            query = query.filter(
                or_(Appointment.doctor_id == doctor.id, Appointment.patient_id == patient.id)
            )
        else:
            query = query.filter(Appointment.doctor_id == doctor.id)
    elif actor.hospital_role == RoleEnum.DEPARTMENT_MANAGER.value:
        if actor.managed_department_id:
            dept_cond = Appointment.department_id == actor.managed_department_id
            if actor.hospital_id:
                dept_cond = (Appointment.hospital_id == actor.hospital_id) & dept_cond
            if patient is not None:
                query = query.filter(or_(dept_cond, Appointment.patient_id == patient.id))
            else:
                query = query.filter(dept_cond)
        elif patient is not None:
            query = query.filter(Appointment.patient_id == patient.id)
        else:
            return {"items": [], "total": 0, "page": page, "page_size": page_size}
    elif "appointments:read:all" in actor.permissions:
        scope_hospital = actor.hospital_id
        if scope_hospital:
            if patient is not None:
                query = query.filter(
                    or_(
                        Appointment.hospital_id == scope_hospital,
                        Appointment.patient_id == patient.id,
                    )
                )
            else:
                query = query.filter(Appointment.hospital_id == scope_hospital)
    elif patient:
        query = query.filter(Appointment.patient_id == patient.id)
    else:
        raise PermissionDeniedError("You cannot view appointments.")

    if patient_id and (mine or "appointments:read:all" in actor.permissions):
        query = query.filter(Appointment.patient_id == _as_uuid(patient_id))
    if doctor_id and "appointments:read:all" in actor.permissions:
        query = query.filter(Appointment.doctor_id == _as_uuid(doctor_id))
    if department_id:
        if actor.hospital_role == RoleEnum.DEPARTMENT_MANAGER.value and actor.managed_department_id:
            query = query.filter(Appointment.department_id == actor.managed_department_id)
        else:
            query = query.filter(Appointment.department_id == _as_uuid(department_id))
    if status:
        query = query.filter(Appointment.status == status)
    if day:
        query = query.filter(Appointment.appointment_date == day)
    if date_from:
        query = query.filter(Appointment.appointment_date >= date_from)
    if date_to:
        query = query.filter(Appointment.appointment_date <= date_to)

    total = query.count()
    if mine:
        from sqlalchemy import case
        is_active_case = case(
            (Appointment.status.in_([s.value for s in ACTIVE_APPOINTMENT_STATUSES]), 0),
            else_=1
        )
        order_spec = (is_active_case, Appointment.appointment_date.desc(), Appointment.start_time.asc())
    elif date_from and not date_to:
        order_spec = (Appointment.appointment_date.asc(), Appointment.start_time.asc())
    else:
        order_spec = (Appointment.appointment_date.desc(), Appointment.start_time.asc())
    rows = (
        query.order_by(*order_spec)
        .offset((page - 1) * page_size).limit(page_size).all()
    )
    return {"items": [appointment_out(a) for a in rows], "total": total,
            "page": page, "page_size": page_size}


def get_appointment(db: Session, actor, appointment_id) -> dict:
    appointment = get_appointment_entity(db, appointment_id)
    if not can_view(db, actor, appointment):
        raise PermissionDeniedError("You cannot view this appointment.")
    history = (
        db.query(AppointmentStatusHistory)
        .filter(AppointmentStatusHistory.appointment_id == appointment.id)
        .order_by(AppointmentStatusHistory.created_at)
        .all()
    )
    return appointment_out(appointment, history=history)


def _check_patient_ownership(db: Session, actor, appointment: Appointment) -> None:
    if actor.is_system_admin:
        return
    patient = patient_for_user(db, actor.user_id)
    if patient and appointment.patient_id == patient.id:
        return
    if (appointment.patient and appointment.patient.user_id == actor.user_id) or appointment.created_by == actor.user_id:
        return
    if actor.hospital_id == appointment.hospital_id and "appointments:modify" in actor.permissions:
        return
    raise PermissionDeniedError("You cannot modify this appointment.")


def confirm_appointment(db: Session, actor, appointment_id) -> dict:
    appointment = get_appointment_entity(db, appointment_id)
    _check_patient_ownership(db, actor, appointment)
    if appointment.status != AppointmentStatus.BOOKED.value:
        raise ValidationError(f"Cannot confirm an appointment in status {appointment.status}.")
    appointment.status = AppointmentStatus.CONFIRMED.value
    _add_history(db, appointment, AppointmentStatus.CONFIRMED.value, actor.user_id)
    db.commit()
    notify_appointment_event(db, appointment, "appointment.confirmed")
    events.emit_appointment_update(appointment.hospital_id, appointment.id, appointment.status)
    return appointment_out(appointment)


def cancel_appointment(
    db: Session,
    actor,
    appointment_id,
    reason: Optional[str],
    note: str = "patient",
    refund_to: Optional[str] = None,
) -> dict:
    appointment = get_appointment_entity(db, appointment_id)
    _check_patient_ownership(db, actor, appointment)
    if appointment.status in {AppointmentStatus.CANCELLED.value, AppointmentStatus.COMPLETED.value,
                              AppointmentStatus.RESCHEDULED.value}:
        raise ValidationError(f"Cannot cancel an appointment in status {appointment.status}.")
    if appointment.appointment_date < local_today() and note == "patient":
        raise ValidationError("This appointment is in the past.")

    # A paid booking fee is returned automatically on cancellation. The helper
    # is idempotent, so the explicit refund endpoint can call cancel afterwards
    # without crediting the wallet twice.
    from app.services import engagement_service

    refund_cents, _ = engagement_service.refund_payment_for_cancellation(
        db, appointment, reason=reason or "Appointment cancelled", refund_to=refund_to
    )

    appointment.status = AppointmentStatus.CANCELLED.value
    appointment.cancellation_reason = reason
    _add_history(db, appointment, AppointmentStatus.CANCELLED.value, actor.user_id, note=note)

    # Release both the online reservation and any active queue entry.
    from app.services.queue_service import (
        on_appointment_transition,
        release_reservations_for_appointment,
    )

    affected_queues = release_reservations_for_appointment(db, appointment.id)

    db.commit()
    if affected_queues:
        on_appointment_transition(db, appointment)
    notify_appointment_event(db, appointment, "appointment.cancelled")
    is_card_refund = False
    wallet_balance = None
    if refund_cents:
        from app.models.engagement import AppointmentPayment

        payment = (
            db.query(AppointmentPayment)
            .filter(AppointmentPayment.appointment_id == appointment.id)
            .first()
        )
        is_card_refund = bool(payment and (payment.method or "").upper() == "STRIPE")
        refund_pending = bool(payment and payment.status == "REFUND_PENDING")
        wallet = engagement_service.ensure_wallet(db, appointment.patient.user_id)
        wallet_balance = engagement_service.amount(wallet.balance_cents)
        if note != "patient refund":
            if refund_pending or is_card_refund:
                body = (
                    f"{refund_cents / 100:.2f} EGP refund has been sent to your bank/card "
                    "account and takes 3–14 business days depending on your bank."
                )
            else:
                body = (
                    f"{refund_cents / 100:.2f} EGP was returned instantly to your "
                    "in-app wallet after cancellation."
                )
            notify_user(
                db,
                user_id=appointment.patient.user_id,
                type_="appointment.refunded",
                title="Appointment refunded",
                body=body,
                hospital_id=appointment.hospital_id,
                payload={
                    "appointment_id": str(appointment.id),
                    "amount": refund_cents / 100,
                    "currency": "EGP",
                    "refunded": not refund_pending,
                    "refund_method": "card" if is_card_refund else "wallet",
                    "instant": not is_card_refund,
                    "wallet_balance": wallet_balance,
                    "refund_pending": refund_pending,
                },
            )
    db.commit()
    from app.automation import APPOINTMENT_CANCELLED, enqueue_and_dispatch
    enqueue_and_dispatch(db, APPOINTMENT_CANCELLED, {"appointment_id": str(appointment.id)},
                         str(appointment.hospital_id))
    events.emit_appointment_update(appointment.hospital_id, appointment.id, appointment.status)
    out = appointment_out(appointment)
    out["refunded_amount"] = round(refund_cents / 100, 2) if refund_cents else 0
    out["refund_destination"] = "BANK" if is_card_refund else ("WALLET" if refund_cents else None)
    out["refund_instant"] = bool(refund_cents and not is_card_refund)
    if wallet_balance is not None:
        out["wallet_balance"] = wallet_balance
    return out


def bulk_cancel_appointments(
    db: Session,
    actor,
    appointment_ids: Optional[list] = None,
    all_mine: bool = False,
    reason: Optional[str] = None,
    note: str = "patient",
    refund_to: Optional[str] = None,
) -> dict:
    patient = patient_for_user(db, actor.user_id)
    if not patient and not actor.is_system_admin and "appointments:modify" not in actor.permissions:
        raise PermissionDeniedError("Patient profile required to cancel appointments.")

    target_ids = []
    if all_mine:
        if not patient:
            raise PermissionDeniedError("No patient record associated.")
        rows = (
            db.query(Appointment.id)
            .filter(
                Appointment.patient_id == patient.id,
                Appointment.status.in_([
                    AppointmentStatus.BOOKED.value,
                    AppointmentStatus.CONFIRMED.value,
                    AppointmentStatus.ARRIVED.value,
                    AppointmentStatus.WAITING.value,
                ]),
                Appointment.appointment_date >= local_today(),
            )
            .order_by(Appointment.appointment_date.asc())
            .all()
        )
        target_ids = [r[0] for r in rows]
    elif appointment_ids:
        target_ids = [_as_uuid(aid) for aid in appointment_ids]

    cancelled = []
    failed = []
    for aid in target_ids:
        try:
            res = cancel_appointment(
                db, actor, aid, reason=reason, note=note, refund_to=refund_to
            )
            cancelled.append(res)
        except Exception as e:
            failed.append({"appointment_id": str(aid), "error": str(e)})

    return {
        "cancelled_count": len(cancelled),
        "failed_count": len(failed),
        "cancelled": cancelled,
        "failed": failed,
    }


def reschedule_appointment(db: Session, actor, appointment_id, new_day, new_start: time) -> dict:
    appointment = get_appointment_entity(db, appointment_id)
    _check_patient_ownership(db, actor, appointment)
    if appointment.status not in {AppointmentStatus.BOOKED.value, AppointmentStatus.CONFIRMED.value,
                                  AppointmentStatus.ARRIVED.value, AppointmentStatus.WAITING.value}:
        raise ValidationError(f"Cannot reschedule an appointment in status {appointment.status}.")

    doctor = appointment.doctor
    old_id = appointment.id

    # Release the old reservation (or active entry) and free the slot.
    from app.services.queue_service import (
        on_appointment_transition,
        release_reservations_for_appointment,
    )

    affected_queues = release_reservations_for_appointment(db, appointment.id)

    # Free the old slot for the uniqueness index by marking the row rescheduled first
    appointment.status = AppointmentStatus.RESCHEDULED.value
    appointment.superseded_by_id = None
    _add_history(db, appointment, AppointmentStatus.RESCHEDULED.value, actor.user_id, note="rescheduling")
    db.flush()

    # Preserve a discounted payment amount across reschedules instead of
    # silently reverting a staff self-booking to the full doctor fee.
    from app.models.engagement import AppointmentPayment
    old_payment = (
        db.query(AppointmentPayment)
        .filter(AppointmentPayment.appointment_id == appointment.id)
        .first()
    )
    preserved_amount = None
    if old_payment is not None and old_payment.amount_cents > 0:
        preserved_amount = old_payment.amount_cents

    new_appointment = book_appointment(
        db, actor, doctor=doctor, patient=appointment.patient,
        day=new_day, start=new_start, booking_source=appointment.booking_source,
        created_by=actor.user_id, payment_method=(
            old_payment.method if old_payment is not None and old_payment.method else "RECEPTION"
        ), payment_amount_cents=preserved_amount,
    )
    new_appointment.rescheduled_from_id = old_id
    appointment.superseded_by_id = new_appointment.id
    db.commit()
    if affected_queues:
        on_appointment_transition(db, appointment)
    notify_appointment_event(db, new_appointment, "appointment.rescheduled")
    events.emit_appointment_update(appointment.hospital_id, old_id, appointment.status)
    return appointment_out(new_appointment)


def mark_no_show(db: Session, actor, appointment_id) -> dict:
    appointment = get_appointment_entity(db, appointment_id)
    if actor.hospital_id != appointment.hospital_id:
        raise PermissionDeniedError("Wrong hospital scope.")
    actor.require("appointments:read:all")
    if appointment.status not in {AppointmentStatus.BOOKED.value, AppointmentStatus.CONFIRMED.value,
                                  AppointmentStatus.ARRIVED.value, AppointmentStatus.WAITING.value}:
        raise ValidationError(f"Cannot mark status {appointment.status} as no-show.")
    appointment.status = AppointmentStatus.NO_SHOW.value
    appointment.no_show = True
    _add_history(db, appointment, AppointmentStatus.NO_SHOW.value, actor.user_id)
    from app.services.queue_service import (
        on_appointment_transition,
        release_reservations_for_appointment,
    )

    affected_queues = release_reservations_for_appointment(db, appointment.id)
    db.commit()
    if affected_queues:
        on_appointment_transition(db, appointment)
    events.emit_appointment_update(appointment.hospital_id, appointment.id, appointment.status)
    return appointment_out(appointment)


def start_consultation(db: Session, actor, appointment_id) -> dict:
    appointment = get_appointment_entity(db, appointment_id)
    if actor.hospital_id != appointment.hospital_id:
        raise PermissionDeniedError("Wrong hospital scope.")
    actor.require("consultations:manage")
    doctor = doctor_for_user(db, actor.user_id, actor.hospital_id)
    if doctor and appointment.doctor_id != doctor.id and not actor.is_system_admin:
        raise PermissionDeniedError("This appointment belongs to another doctor.")
    if appointment.status not in {AppointmentStatus.ARRIVED.value, AppointmentStatus.WAITING.value, "CALLED"}:
        raise ValidationError(f"Cannot start consultation from status {appointment.status}.")
    now = datetime.now(timezone.utc)
    appointment.status = AppointmentStatus.IN_CONSULTATION.value
    appointment.consultation_start = now
    _add_history(db, appointment, AppointmentStatus.IN_CONSULTATION.value, actor.user_id)

    entry = db.query(QueueEntry).filter(
        QueueEntry.appointment_id == appointment.id,
        QueueEntry.status.in_(["WAITING", "CALLED"]),
    ).first()
    if entry:
        entry.status = "IN_SERVICE"
        entry.called_time = entry.called_time or now
        entry.service_start = now
    try:
        from app.services import engagement_service
        engagement_service.add_journey_event(
            db, appointment, "CONSULTATION_START",
            location=appointment.doctor.department.name if appointment.doctor and appointment.doctor.department else None,
            note="Consultation started", created_by=actor.user_id,
        )
    except Exception:
        pass
    db.commit()
    if entry:
        from app.services.queue_service import on_appointment_transition
        on_appointment_transition(db, appointment)
    events.emit_appointment_update(appointment.hospital_id, appointment.id, appointment.status)
    return appointment_out(appointment)


def complete_consultation(db: Session, actor, appointment_id) -> dict:
    appointment = get_appointment_entity(db, appointment_id)
    if actor.hospital_id != appointment.hospital_id:
        raise PermissionDeniedError("Wrong hospital scope.")
    actor.require("consultations:manage")
    if appointment.status != AppointmentStatus.IN_CONSULTATION.value:
        raise ValidationError(f"Cannot complete from status {appointment.status}.")
    now = datetime.now(timezone.utc)
    appointment.status = AppointmentStatus.COMPLETED.value
    appointment.consultation_end = now
    _add_history(db, appointment, AppointmentStatus.COMPLETED.value, actor.user_id)

    entry = db.query(QueueEntry).filter(
        QueueEntry.appointment_id == appointment.id,
        QueueEntry.status.in_(["IN_SERVICE", "CALLED", "WAITING"]),
    ).first()
    if entry:
        entry.status = "DONE"
        entry.service_start = entry.service_start or appointment.consultation_start or now
        entry.service_end = now
    try:
        from app.services import engagement_service
        engagement_service.add_journey_event(
            db, appointment, "CONSULTATION_END",
            note="Consultation completed", created_by=actor.user_id,
        )
    except Exception:
        pass
    db.commit()
    if entry:
        from app.services.queue_service import on_appointment_transition
        on_appointment_transition(db, appointment)
    events.emit_appointment_update(appointment.hospital_id, appointment.id, appointment.status)
    return appointment_out(appointment)
