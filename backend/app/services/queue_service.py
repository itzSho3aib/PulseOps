"""Live clinic queue.

Model: one Queue per department per (hospital-local) day. Inside it, every
doctor has their own line — a patient waiting for Dr. A is never blocked by
Dr. B's patients. Positions/ETAs are recomputed on every mutation from real
data (measured consultation durations today, remaining time of the patient
currently inside), and every change is pushed over WebSocket to staff (hospital
channel) and to each affected patient (user channel).
"""
import uuid
from datetime import date, datetime, timezone
from typing import Dict, List, Optional

from sqlalchemy.orm import Session, joinedload

from app.core.clock import local_datetime, local_now, local_today
from app.core.exceptions import (
    NotFoundError, PermissionDeniedError, ValidationError,
)
from app.models.appointments import Appointment, AppointmentStatusHistory
from app.models.enums import AppointmentStatus, QueueEntryStatus, RoleEnum
from app.models.hospital import Hospital
from app.models.identity import User
from app.models.people import Doctor, Patient
from app.models.queue import Queue, QueueEntry
from app.services import audit_service, events
from app.services.serializers import queue_entry_out, queue_out

ACTIVE = ("WAITING", "CALLED", "IN_SERVICE")
RESERVED = QueueEntryStatus.RESERVED.value
DEFAULT_SERVICE_MINUTES = 20.0


# ---------------------------------------------------------------- helpers

def _hospital(db: Session, hospital_id) -> Optional[Hospital]:
    return db.get(Hospital, hospital_id) if hospital_id else None


def _get_or_create_queue(db: Session, department_id: uuid.UUID, day: date, hospital_id: uuid.UUID) -> Queue:
    queue = db.query(Queue).filter(Queue.department_id == department_id, Queue.queue_date == day).first()
    if queue is None:
        queue = Queue(hospital_id=hospital_id, department_id=department_id, queue_date=day)
        db.add(queue)
        db.flush()
    return queue


def _active_entries(db: Session, queue: Queue) -> List[QueueEntry]:
    return (
        db.query(QueueEntry)
        .options(joinedload(QueueEntry.appointment))
        .filter(QueueEntry.queue_id == queue.id, QueueEntry.status.in_(ACTIVE))
        .order_by(QueueEntry.position, QueueEntry.arrival_time)
        .all()
    )


def _resequence(db: Session, queue: Queue) -> None:
    """Compact positions 1..n in the department queue (in service first, then
    called, then waiting by arrival order)."""
    rank = {"IN_SERVICE": 0, "CALLED": 1, "WAITING": 2}
    entries = _active_entries(db, queue)
    entries.sort(key=lambda e: (rank.get(e.status, 3), e.position or 0, e.arrival_time))
    for index, entry in enumerate(entries, start=1):
        entry.position = index
    db.flush()


def _avg_service_minutes(db: Session, doctor_id, day: date, fallback: float) -> float:
    """Average real consultation length for this doctor today, blended with the
    configured consultation_minutes until we have enough samples."""
    if doctor_id is None:
        return fallback
    rows = (
        db.query(QueueEntry.service_start, QueueEntry.service_end)
        .join(Queue, Queue.id == QueueEntry.queue_id)
        .filter(
            QueueEntry.doctor_id == doctor_id,
            Queue.queue_date == day,
            QueueEntry.status == "DONE",
            QueueEntry.service_start.isnot(None),
            QueueEntry.service_end.isnot(None),
        )
        .all()
    )
    samples = [
        (end - start).total_seconds() / 60
        for start, end in rows
        if end and start and end > start
    ]
    samples = [min(max(s, 2.0), 120.0) for s in samples]
    if not samples:
        return fallback
    measured = sum(samples) / len(samples)
    weight = min(len(samples), 5) / 5  # trust measurements more as they accumulate
    return measured * weight + fallback * (1 - weight)


def _estimate_waits(db: Session, queue: Queue) -> None:
    """Per-doctor line ETA:
    Calculates distinct:
    1. Appointment timing: appointment_date, appointment_time, time_until_appointment_minutes, is_future_appointment.
    2. Queue metrics: people_ahead, queue_ahead_wait_minutes, avg_service_minutes.
    3. Doctor delay: doctor_delay_minutes (if consultations are running behind schedule).
    4. Queue state label: "BEFORE_APPOINTMENT" | "CALLED" | "IN_CONSULTATION" | "DOCTOR_DELAYED" | "WAITING" | "ESTIMATING".
    5. Actionable eligibility: can_enter_now (True ONLY when called or authorized to enter right now).
    6. Estimated wait: estimated_wait_minutes. Never misleadingly 0 when appointment is in future!
    """
    hospital = _hospital(db, queue.hospital_id)
    now_local = local_now(hospital)
    today_local = now_local.date()

    entries = _active_entries(db, queue)
    lines: Dict[Optional[uuid.UUID], List[QueueEntry]] = {}
    for entry in entries:
        lines.setdefault(entry.doctor_id, []).append(entry)

    for doctor_id, line in lines.items():
        doc = db.get(Doctor, doctor_id) if doctor_id else None
        fallback = float(doc.consultation_minutes) if doc and doc.consultation_minutes else DEFAULT_SERVICE_MINUTES
        avg = _avg_service_minutes(db, doctor_id, queue.queue_date, fallback)

        accumulated_ahead_minutes = 0.0
        ahead_people = 0

        for entry in line:  # already ordered: IN_SERVICE, CALLED, WAITING
            entry.avg_service_minutes = round(avg)

            # Eagerly inspect appointment
            appt = entry.appointment
            if appt is None and entry.appointment_id:
                appt = db.get(Appointment, entry.appointment_id)
                entry.appointment = appt

            mins_until_appt = None
            entry.appointment_date = None
            entry.appointment_time = None
            entry.appointment_end_time = None
            entry.time_until_appointment_minutes = None
            entry.is_future_appointment = False
            mins_past_appt = 0.0

            if appt and appt.appointment_date == queue.queue_date:
                entry.appointment_date = appt.appointment_date.isoformat()
                entry.appointment_time = appt.start_time.isoformat()[:5]
                if appt.end_time:
                    entry.appointment_end_time = appt.end_time.isoformat()[:5]

                appt_start_dt = local_datetime(appt.appointment_date, appt.start_time, hospital)
                diff_seconds = (appt_start_dt - now_local).total_seconds()
                diff_mins = diff_seconds / 60.0

                if diff_mins > 1.0:
                    mins_until_appt = round(diff_mins)
                    entry.time_until_appointment_minutes = mins_until_appt
                    entry.is_future_appointment = True
                else:
                    entry.time_until_appointment_minutes = 0
                    entry.is_future_appointment = False
                    mins_past_appt = max(0.0, -diff_mins)

            # Dynamic elapsed waiting time since arrival (وقت الانتظار المنقضي منذ الحضور)
            arrival_dt = entry.arrival_time
            if arrival_dt:
                if arrival_dt.tzinfo is None:
                    arrival_dt = arrival_dt.replace(tzinfo=now_local.tzinfo)
                elapsed_waiting = max(0.0, (now_local - arrival_dt).total_seconds() / 60.0)
                entry.waiting_elapsed_minutes = round(elapsed_waiting)
            else:
                entry.waiting_elapsed_minutes = 0

            # Evaluate based on real clinical status
            if entry.status == "IN_SERVICE":
                entry.people_ahead = 0
                entry.queue_ahead_wait_minutes = 0
                entry.estimated_wait_minutes = 0
                entry.doctor_delay_minutes = 0
                entry.queue_state_label = "IN_CONSULTATION"
                entry.can_enter_now = False
                entry.estimated_wait_status = "IN_PROGRESS"
                entry.wait_explanation = "أنت داخل الكشف الطبي حالياً مع الطبيب."

                started = entry.service_start or now_local
                if started.tzinfo is None:
                    started = started.replace(tzinfo=now_local.tzinfo)
                elapsed = max(0.0, (now_local - started).total_seconds() / 60.0)
                rem = avg - elapsed
                consultation_remaining = max(rem, 3.0)  # at least 3 minutes to wrap up
                accumulated_ahead_minutes += consultation_remaining
                ahead_people += 1

            elif entry.status == "CALLED":
                entry.people_ahead = 0
                entry.queue_ahead_wait_minutes = 0
                entry.estimated_wait_minutes = 0
                entry.doctor_delay_minutes = 0
                entry.queue_state_label = "CALLED"
                entry.can_enter_now = True
                entry.estimated_wait_status = "READY"
                entry.wait_explanation = "حان دورك! يرجى التوجه إلى غرفة الكشف الآن."

                accumulated_ahead_minutes += avg
                ahead_people += 1

            else:  # WAITING
                entry.people_ahead = ahead_people
                queue_ahead_wait = round(accumulated_ahead_minutes)
                entry.queue_ahead_wait_minutes = queue_ahead_wait
                entry.can_enter_now = False

                if entry.is_future_appointment and mins_until_appt is not None:
                    # Case: Appointment is in the FUTURE (e.g. at 4:30 PM, now 4:09 PM -> mins_until_appt = 21)
                    if accumulated_ahead_minutes > (mins_until_appt + 2.0):
                        delay = round(accumulated_ahead_minutes - mins_until_appt)
                        entry.doctor_delay_minutes = delay
                        entry.queue_state_label = "DOCTOR_DELAYED"
                        entry.estimated_wait_minutes = round(accumulated_ahead_minutes)
                        entry.wait_explanation = f"الطبيب متأخر عن الجدول بحوالي {delay} دقيقة بسبب الحالات السابقة. الدخول المتوقع بعد {round(accumulated_ahead_minutes)} دقيقة."
                    else:
                        entry.doctor_delay_minutes = 0
                        entry.queue_state_label = "BEFORE_APPOINTMENT"
                        # Distinct from 0! Expected wait is the remaining time until appointment starts
                        entry.estimated_wait_minutes = max(1, mins_until_appt)
                        entry.wait_explanation = f"موعد حجزك لم يحن بعد ({entry.appointment_time}). متبقٍ {mins_until_appt} دقيقة على موعد الكشف، ويسبقك {ahead_people} مرضى في العيادة."

                    entry.estimated_wait_status = "ESTIMATED"

                else:
                    # Case: Appointment time has arrived/passed, or walk-in
                    if ahead_people == 0:
                        # Patient is #1 in line, waiting for doctor to call
                        delay = 0
                        if mins_past_appt >= 5.0:
                            delay = round(mins_past_appt)
                        elif entry.waiting_elapsed_minutes >= 15:
                            delay = round(entry.waiting_elapsed_minutes - 5)

                        if delay >= 5:
                            entry.doctor_delay_minutes = delay
                            entry.queue_state_label = "DOCTOR_DELAYED"
                            entry.estimated_wait_minutes = max(1, queue_ahead_wait) if queue_ahead_wait > 0 else 2
                            entry.wait_explanation = f"موعدك حان ويوجد تأخير {delay} دقيقة في العيادة. الاستدعاء وشيك، يرجى الاستعداد للدخول."
                        else:
                            entry.doctor_delay_minutes = 0
                            entry.queue_state_label = "WAITING"
                            entry.estimated_wait_minutes = max(1, queue_ahead_wait) if queue_ahead_wait > 0 else 1
                            entry.wait_explanation = "أنت التالي في الطابور! يرجى البقاء بالقرب من العيادة للاستدعاء."
                    else:
                        # Patients ahead in doctor's line
                        expected_wait = max(1, queue_ahead_wait)
                        delay = 0
                        if mins_past_appt > 0:
                            delay = max(0, round(accumulated_ahead_minutes + mins_past_appt - 15))
                        elif entry.waiting_elapsed_minutes > (expected_wait + 5):
                            delay = round(entry.waiting_elapsed_minutes - expected_wait)

                        entry.doctor_delay_minutes = delay
                        entry.queue_state_label = "DOCTOR_DELAYED" if delay >= 10 else "WAITING"
                        entry.estimated_wait_minutes = expected_wait
                        entry.wait_explanation = f"يسبقك {ahead_people} في طابور الطبيب. وقت الانتظار التقديري المتبقي {expected_wait} دقيقة."

                    entry.estimated_wait_status = "ESTIMATED"

                accumulated_ahead_minutes += avg
                ahead_people += 1

    db.flush()


def refresh_queue(db: Session, queue: Queue) -> None:
    _resequence(db, queue)
    _estimate_waits(db, queue)


def broadcast_queue(db: Session, queue: Queue) -> None:
    """Push the change to staff screens (hospital channel) and to every patient
    still in this queue (their personal channel — patient tokens are not bound
    to a hospital, so they never receive hospital broadcasts)."""
    events.emit_queue_update(queue.hospital_id, queue.department_id)
    user_ids = (
        db.query(Patient.user_id)
        .join(QueueEntry, QueueEntry.patient_id == Patient.id)
        .filter(QueueEntry.queue_id == queue.id)
        .distinct()
        .all()
    )
    for (user_id,) in user_ids:
        events.emit_to_user(user_id, "queue.updated", {"department_id": str(queue.department_id)})


def _expire_stale_entries(db: Session, hospital_id, today: date) -> None:
    """Entries left open on previous days are closed so they never haunt
    today's board or a patient's tracker. Reserved tickets for a date that has
    already passed are closed too."""
    q = (
        db.query(QueueEntry)
        .join(Queue, Queue.id == QueueEntry.queue_id)
        .filter(Queue.queue_date < today, QueueEntry.status.in_(ACTIVE + (RESERVED,)))
    )
    if hospital_id:
        q = q.filter(Queue.hospital_id == hospital_id)
    stale = q.all()
    if not stale:
        return
    for entry in stale:
        entry.status = QueueEntryStatus.SKIPPED.value
    db.commit()


def _notify_patient(db: Session, entry: QueueEntry, queue: Queue, type_: str, title: str, body: str) -> None:
    from app.services.notifications import notify_user

    patient = entry.patient or db.get(Patient, entry.patient_id)
    if patient is None:
        return
    dept = queue.department
    doctor = entry.doctor or (db.get(Doctor, entry.doctor_id) if entry.doctor_id else None)
    notify_user(
        db, user_id=patient.user_id, type_=type_, title=title, body=body,
        hospital_id=queue.hospital_id,
        payload={
            "queue_entry_id": str(entry.id),
            "ticket_number": entry.ticket_number,
            "department": dept.name if dept else None,
            "location": getattr(dept, "location", None) if dept else None,
            "doctor": doctor.user.full_name if doctor and doctor.user else None,
            "appointment_id": str(entry.appointment_id) if entry.appointment_id else None,
        },
    )


def _already_notified(db: Session, entry: QueueEntry, type_: str) -> bool:
    from app.models.notifications import Notification

    return (
        db.query(Notification.id)
        .filter(Notification.type == type_, Notification.payload["queue_entry_id"].astext == str(entry.id))
        .first()
        is not None
    )


def _notify_next_up(db: Session, queue: Queue) -> None:
    """Tell the patient who just became first-waiting in their doctor's line."""
    seen_lines = set()
    for entry in _active_entries(db, queue):
        if entry.status != "WAITING" or entry.doctor_id in seen_lines:
            continue
        seen_lines.add(entry.doctor_id)
        if not _already_notified(db, entry, "queue.ready"):
            dept = queue.department.name if queue.department else "the clinic"
            _notify_patient(
                db, entry, queue, "queue.ready", "Your turn is soon",
                f"You are next in line at {dept} (ticket #{entry.ticket_number}). Please stay near the clinic.",
            )


def _doctor_scope(db: Session, actor) -> Optional[Doctor]:
    """Doctors only see/operate their own line (plus unassigned walk-ins)."""
    if getattr(actor, "hospital_role", None) != "DOCTOR":
        return None
    return db.query(Doctor).filter(
        Doctor.user_id == actor.user_id, Doctor.hospital_id == actor.hospital_id,
        Doctor.deleted_at.is_(None)).first()


def _load_entries(db: Session, queue: Queue, doctor: Optional[Doctor]) -> List[QueueEntry]:
    q = (
        db.query(QueueEntry)
        .options(
            joinedload(QueueEntry.patient).joinedload(Patient.user),
            joinedload(QueueEntry.appointment),
            joinedload(QueueEntry.doctor).joinedload(Doctor.user),
        )
        .filter(QueueEntry.queue_id == queue.id, QueueEntry.status != RESERVED)
    )
    if doctor is not None:
        q = q.filter((QueueEntry.doctor_id == doctor.id) | (QueueEntry.doctor_id.is_(None)))
    entries = q.all()
    rank = {"IN_SERVICE": 0, "CALLED": 1, "WAITING": 2}
    entries.sort(key=lambda e: (rank.get(e.status, 3), e.position or 0, e.arrival_time))
    return entries


# ---------------------------------------------------------------- reads

def department_queue(db: Session, actor, department_id: uuid.UUID, day: Optional[date] = None) -> dict:
    actor.require("queue:read")
    today = local_today(_hospital(db, actor.hospital_id))
    day = day or today
    _expire_stale_entries(db, actor.hospital_id, today)
    queue = (
        db.query(Queue)
        .options(joinedload(Queue.department))
        .filter(Queue.department_id == department_id, Queue.queue_date == day)
        .first()
    )
    if queue is None:
        return {
            "id": None, "department": {"id": str(department_id)}, "date": day.isoformat(),
            "status": "OPEN", "entries": [],
        }
    if actor.hospital_id != queue.hospital_id and not actor.is_system_admin:
        raise PermissionDeniedError("Wrong hospital scope.")
    if actor.hospital_role == RoleEnum.DEPARTMENT_MANAGER.value and actor.managed_department_id:
        if department_id != actor.managed_department_id:
            raise PermissionDeniedError("You can only access queues for your managed department.")
    _estimate_waits(db, queue)
    return queue_out(queue, _load_entries(db, queue, _doctor_scope(db, actor)))


def hospital_queues(db: Session, actor, day: Optional[date] = None) -> list:
    actor.require("queue:read")
    today = local_today(_hospital(db, actor.hospital_id))
    day = day or today
    _expire_stale_entries(db, None if actor.is_system_admin else actor.hospital_id, today)
    query = (
        db.query(Queue)
        .options(joinedload(Queue.department))
        .filter(Queue.queue_date == day)
    )
    if not actor.is_system_admin and actor.hospital_id:
        query = query.filter(Queue.hospital_id == actor.hospital_id)
    doctor = _doctor_scope(db, actor)
    if doctor is not None:
        query = query.filter(Queue.department_id == doctor.department_id)
    elif actor.hospital_role == RoleEnum.DEPARTMENT_MANAGER.value and actor.managed_department_id:
        query = query.filter(Queue.department_id == actor.managed_department_id)
    results = []
    for q in query.all():
        _estimate_waits(db, q)
        results.append(queue_out(q, _load_entries(db, q, doctor)))
    return results


def my_queue_entry(db: Session, actor) -> Optional[dict]:
    patient = db.query(Patient).filter(Patient.user_id == actor.user_id).first()
    if patient is None:
        return None

    # 1) An activated ticket always wins: it is the live queue position.
    entry = (
        db.query(QueueEntry)
        .join(Queue, Queue.id == QueueEntry.queue_id)
        .options(
            joinedload(QueueEntry.queue).joinedload(Queue.department),
            joinedload(QueueEntry.appointment),
            joinedload(QueueEntry.doctor).joinedload(Doctor.user),
        )
        .filter(
            QueueEntry.patient_id == patient.id,
            QueueEntry.status.in_(ACTIVE),
        )
        .order_by(QueueEntry.created_at.desc())
        .first()
    )
    if entry is not None:
        today = local_today(_hospital(db, entry.queue.hospital_id))
        if entry.queue.queue_date < today:
            _expire_stale_entries(db, entry.queue.hospital_id, today)
            return None
        _estimate_waits(db, entry.queue)
        db.commit()
        return queue_entry_out(entry)

    # 2) No activated ticket. Return the nearest online reservation, which was
    # issued atomically when the appointment was booked. It is intentionally
    # not part of the staff queue until the patient confirms attendance by QR.
    reserved_entries = (
        db.query(QueueEntry)
        .join(Queue, Queue.id == QueueEntry.queue_id)
        .options(
            joinedload(QueueEntry.queue).joinedload(Queue.department),
            joinedload(QueueEntry.appointment),
            joinedload(QueueEntry.doctor).joinedload(Doctor.user),
        )
        .filter(
            QueueEntry.patient_id == patient.id,
            QueueEntry.status == RESERVED,
        )
        .order_by(Queue.queue_date.asc(), QueueEntry.created_at.asc())
        .all()
    )
    changed = False
    for reserved in reserved_entries:
        hospital = _hospital(db, reserved.queue.hospital_id)
        today = local_today(hospital)
        if reserved.queue.queue_date < today:
            reserved.status = QueueEntryStatus.SKIPPED.value
            changed = True
            continue

        appointment = reserved.appointment
        if appointment is None or appointment.status not in (
            AppointmentStatus.BOOKED.value,
            AppointmentStatus.CONFIRMED.value,
        ):
            reserved.status = QueueEntryStatus.SKIPPED.value
            changed = True
            continue

        now_local = local_now(hospital)
        start_dt = local_datetime(
            appointment.appointment_date, appointment.start_time, hospital
        )
        diff_minutes = int((start_dt - now_local).total_seconds() / 60)
        reserved.appointment_date = appointment.appointment_date.isoformat()
        reserved.appointment_time = appointment.start_time.isoformat()[:5]
        if appointment.end_time:
            reserved.appointment_end_time = appointment.end_time.isoformat()[:5]
        reserved.time_until_appointment_minutes = max(0, diff_minutes)
        reserved.is_future_appointment = diff_minutes > 1
        reserved.people_ahead = 0
        reserved.estimated_wait_minutes = None
        reserved.queue_ahead_wait_minutes = None
        reserved.doctor_delay_minutes = 0
        reserved.waiting_elapsed_minutes = 0
        reserved.can_enter_now = False
        reserved.queue_state_label = "RESERVED"
        reserved.estimated_wait_status = "RESERVED"
        reserved.wait_explanation = (
            f"تم حجز دورك أونلاين برقم تذكرة #{reserved.ticket_number}. "
            "أكّد حضورك بمسح رمز QR في الاستقبال يوم الموعد ليتفعّل دورك في الطابور."
        )
        if changed:
            db.commit()
        return queue_entry_out(reserved)

    if changed:
        db.commit()
    return None


# ---------------------------------------------------------------- check-in / walk-in

def _next_ticket_and_position(db: Session, queue: Queue):
    max_ticket = db.query(QueueEntry.ticket_number).filter(
        QueueEntry.queue_id == queue.id
    ).order_by(QueueEntry.ticket_number.desc()).first()
    ticket = (max_ticket[0] if max_ticket else 0) + 1
    max_pos = db.query(QueueEntry.position).filter(
        QueueEntry.queue_id == queue.id, QueueEntry.status.in_(ACTIVE),
    ).order_by(QueueEntry.position.desc()).first()
    position = (max_pos[0] if max_pos else 0) + 1
    return ticket, position


def reserve_ticket_for_appointment(db: Session, appointment: Appointment) -> Optional[QueueEntry]:
    """Issue the patient's queue ticket at booking time.

    The ticket number is real (server-assigned, never fabricated) and belongs to
    the appointment's department/day queue, but its status stays RESERVED. It is
    excluded from the live staff queue and from wait estimates until the patient
    confirms attendance by QR at reception (`check_in`).
    """
    if appointment is None:
        return None
    if appointment.status not in (
        AppointmentStatus.BOOKED.value,
        AppointmentStatus.CONFIRMED.value,
    ):
        return None

    hospital = _hospital(db, appointment.hospital_id)
    if appointment.appointment_date < local_today(hospital):
        return None

    existing = db.query(QueueEntry).filter(
        QueueEntry.appointment_id == appointment.id,
        QueueEntry.status.in_((RESERVED,) + ACTIVE),
    ).first()
    if existing is not None:
        return existing

    queue = _get_or_create_queue(
        db, appointment.department_id, appointment.appointment_date,
        appointment.hospital_id,
    )
    ticket, _ = _next_ticket_and_position(db, queue)
    entry = QueueEntry(
        queue_id=queue.id,
        appointment_id=appointment.id,
        patient_id=appointment.patient_id,
        entry_type="BOOKED",
        status=RESERVED,
        ticket_number=ticket,
        # Position 0 is deliberate: a reservation has no live position yet.
        position=0,
        doctor_id=appointment.doctor_id,
        arrival_time=datetime.now(timezone.utc),
    )
    db.add(entry)
    db.flush()
    return entry


def release_reservations_for_appointment(db: Session, appointment_id) -> set:
    """Close RESERVED/active queue rows when an appointment is cancelled,
    rescheduled, or marked no-show. Returns affected queue ids for refresh."""
    entries = db.query(QueueEntry).filter(
        QueueEntry.appointment_id == appointment_id,
        QueueEntry.status.in_((RESERVED,) + ACTIVE),
    ).all()
    queue_ids = set()
    for entry in entries:
        queue_ids.add(entry.queue_id)
        entry.status = QueueEntryStatus.SKIPPED.value
    if entries:
        db.flush()
    return queue_ids


def check_in(db: Session, actor, appointment_id, force: bool = False) -> dict:
    from app.services.appointment_service import get_appointment_entity, _add_history

    appointment = get_appointment_entity(db, appointment_id)

    # Permission: patient self check-in or staff with check-in permission
    is_owner = False
    patient = db.query(Patient).filter(Patient.user_id == actor.user_id).first()
    if patient and appointment.patient_id == patient.id:
        is_owner = True
    if not is_owner:
        if actor.hospital_id != appointment.hospital_id:
            raise PermissionDeniedError("Wrong hospital scope.")
        actor.require("checkin:perform")

    if appointment.status not in {AppointmentStatus.BOOKED.value, AppointmentStatus.CONFIRMED.value}:
        raise ValidationError(f"Cannot check in an appointment in status {appointment.status}.")

    hospital = _hospital(db, appointment.hospital_id)
    settings = (hospital.settings or {}) if hospital else {}
    window_minutes = int(settings.get("checkin_window_minutes", 120))
    now_local = local_now(hospital)
    today = now_local.date()
    # Appointment date/time are hospital-local wall-clock values.
    start_dt = datetime.combine(appointment.appointment_date, appointment.start_time, tzinfo=now_local.tzinfo)
    delta_seconds = (start_dt - now_local).total_seconds()

    if is_owner:
        if appointment.appointment_date < today:
            raise ValidationError("Cannot check in for a past appointment.")
        elif appointment.appointment_date > today:
            # Patients can self check-in up to 48 hours in advance (e.g. tomorrow or next 2 days)
            if delta_seconds > 48 * 3600:
                raise ValidationError("Check-in is only available within 48 hours of the appointment.")
        # On the appointment day (appointment_date == today), patients can self check-in anytime during the day.
    else:
        if appointment.appointment_date != today and not force:
            raise ValidationError("Check-in is only possible on the day of the appointment.")

    now = datetime.now(timezone.utc)
    appointment.status = AppointmentStatus.ARRIVED.value
    appointment.arrival_time = now
    _add_history(db, appointment, AppointmentStatus.ARRIVED.value, actor.user_id, note="checked in")

    # Target queue for appointment day (or today if walk-in / past)
    target_queue_date = appointment.appointment_date if appointment.appointment_date >= today else today
    queue = _get_or_create_queue(db, appointment.department_id, target_queue_date, appointment.hospital_id)
    existing_entries = db.query(QueueEntry).filter(
        QueueEntry.appointment_id == appointment.id,
        QueueEntry.status.in_((RESERVED,) + ACTIVE),
    ).all()
    entry = next((e for e in existing_entries if e.status in ACTIVE), None)
    activated_reservation = False
    if entry is None:
        reserved = next(
            (e for e in existing_entries if e.status == RESERVED), None
        )
        if reserved is not None:
            # Online reservation: keep the ticket number assigned at booking,
            # move the appointment-day ticket into the live line, and give it a
            # real position only now that the patient has arrived.
            reserved.queue_id = queue.id
            reserved.status = QueueEntryStatus.WAITING.value
            reserved.arrival_time = now
            reserved.doctor_id = appointment.doctor_id or reserved.doctor_id
            reserved.position = _next_ticket_and_position(db, queue)[1]
            reserved.called_time = None
            reserved.service_start = None
            reserved.service_end = None
            db.flush()
            entry = reserved
            activated_reservation = True
        else:
            # Legacy appointment booked before online reservations existed.
            ticket, position = _next_ticket_and_position(db, queue)
            entry = QueueEntry(
                queue_id=queue.id, appointment_id=appointment.id, patient_id=appointment.patient_id,
                entry_type="BOOKED", status=QueueEntryStatus.WAITING.value,
                ticket_number=ticket, position=position, doctor_id=appointment.doctor_id,
                arrival_time=now,
            )
            db.add(entry)
            db.flush()
    refresh_queue(db, queue)
    if activated_reservation:
        _notify_patient(
            db, entry, queue, "queue.activated",
            "Your queue ticket is active",
            f"Ticket #{entry.ticket_number} is now active. Please stay near the clinic.",
        )
    _notify_next_up(db, queue)
    db.commit()
    _estimate_waits(db, queue)
    broadcast_queue(db, queue)
    events.emit_appointment_update(appointment.hospital_id, appointment.id, appointment.status)
    return {"appointment": {"id": str(appointment.id), "status": appointment.status},
            "queue_entry": queue_entry_out(entry)}


def _least_loaded_doctor(db: Session, department_id: uuid.UUID, queue: Queue) -> Optional[uuid.UUID]:
    """Auto-assign walk-ins without a chosen doctor to the shortest line."""
    doctors = db.query(Doctor).filter(
        Doctor.department_id == department_id, Doctor.is_active.is_(True), Doctor.deleted_at.is_(None),
    ).all()
    if not doctors:
        return None
    load = {d.id: 0 for d in doctors}
    for entry in _active_entries(db, queue):
        if entry.doctor_id in load:
            load[entry.doctor_id] += 1
    return min(load, key=lambda doc_id: load[doc_id])


def register_walk_in(db: Session, actor, data: dict) -> dict:
    actor.require("walkin:create")
    hospital_id = actor.require_hospital()

    # Resolve or create the patient
    if data.get("patient_id"):
        patient = db.get(Patient, uuid.UUID(data["patient_id"]))
        if patient is None:
            raise NotFoundError("Patient not found.")
    elif data.get("patient"):
        info = data["patient"]
        user = db.query(User).filter(User.phone == info["phone"]).first()
        if user is None:
            from app.core.security import hash_password
            import secrets
            temp_password = secrets.token_urlsafe(10)
            user = User(
                email=f"walkin.{secrets.token_hex(4)}@pulseops.local",
                full_name=info["full_name"], phone=info["phone"],
                password_hash=hash_password(temp_password), is_active=True,
            )
            db.add(user)
            db.flush()
            from app.models.identity import UserRole
            from app.models.enums import RoleEnum
            db.add(UserRole(user_id=user.id, role_name=RoleEnum.PATIENT.value))
            from datetime import date as date_type
            dob = None
            if info.get("date_of_birth"):
                try:
                    dob = date_type.fromisoformat(info["date_of_birth"])
                except ValueError:
                    dob = None
            patient = Patient(user_id=user.id, date_of_birth=dob, gender=info.get("gender"))
            db.add(patient)
            db.flush()
        else:
            patient = db.query(Patient).filter(Patient.user_id == user.id).first()
            if patient is None:
                patient = Patient(user_id=user.id)
                db.add(patient)
                db.flush()
    else:
        raise ValidationError("Provide either patient details or patient_id.")

    department_id = uuid.UUID(data["department_id"])
    from app.services.catalog import get_department_entity
    department = get_department_entity(db, department_id)
    if department.hospital_id != hospital_id:
        raise PermissionDeniedError("Department belongs to another hospital.")

    today = local_today(_hospital(db, hospital_id))
    queue = _get_or_create_queue(db, department_id, today, hospital_id)

    # Prevent the same patient being queued twice in the same department today
    existing = db.query(QueueEntry).filter(
        QueueEntry.queue_id == queue.id, QueueEntry.patient_id == patient.id, QueueEntry.status.in_(ACTIVE),
    ).first()
    if existing is not None:
        raise ValidationError(f"This patient is already in the queue (ticket #{existing.ticket_number}).")

    doctor_id = uuid.UUID(data["doctor_id"]) if data.get("doctor_id") else None
    if doctor_id is not None:
        doc = db.get(Doctor, doctor_id)
        if doc is None or doc.department_id != department_id:
            raise ValidationError("Selected doctor does not work in this department.")
    else:
        doctor_id = _least_loaded_doctor(db, department_id, queue)

    ticket, position = _next_ticket_and_position(db, queue)
    entry = QueueEntry(
        queue_id=queue.id, patient_id=patient.id, entry_type="WALK_IN",
        status=QueueEntryStatus.WAITING.value, ticket_number=ticket, position=position,
        doctor_id=doctor_id, arrival_time=datetime.now(timezone.utc),
    )
    db.add(entry)
    db.flush()
    refresh_queue(db, queue)
    _notify_next_up(db, queue)
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=hospital_id,
                               action="queue.walkin_registered", resource_type="queue_entry", resource_id=entry.id)
    db.commit()
    _estimate_waits(db, queue)
    broadcast_queue(db, queue)
    return queue_entry_out(entry)


# ---------------------------------------------------------------- staff operations

def _get_entry(db: Session, entry_id) -> QueueEntry:
    entry = db.query(QueueEntry).options(
        joinedload(QueueEntry.patient).joinedload(Patient.user)
    ).filter(QueueEntry.id == (entry_id if isinstance(entry_id, uuid.UUID) else uuid.UUID(str(entry_id)))).first()
    if entry is None:
        raise NotFoundError("Queue entry not found.")
    return entry


def _sync_appointment(db: Session, actor, entry: QueueEntry, new_status: str, now: datetime) -> Optional[Appointment]:
    """Keep the appointment lifecycle in lock-step with the queue entry."""
    if not entry.appointment_id:
        return None
    appointment = db.get(Appointment, entry.appointment_id)
    if appointment is None:
        return None
    target = None
    if new_status == "CALLED" and appointment.status == AppointmentStatus.ARRIVED.value:
        target = AppointmentStatus.WAITING.value
    elif new_status == "IN_SERVICE" and appointment.status in (
        AppointmentStatus.ARRIVED.value, AppointmentStatus.WAITING.value,
    ):
        target = AppointmentStatus.IN_CONSULTATION.value
        appointment.consultation_start = appointment.consultation_start or now
    elif new_status == "DONE" and appointment.status in (
        AppointmentStatus.ARRIVED.value, AppointmentStatus.WAITING.value, AppointmentStatus.IN_CONSULTATION.value,
    ):
        target = AppointmentStatus.COMPLETED.value
        appointment.consultation_start = appointment.consultation_start or entry.service_start or now
        appointment.consultation_end = now
    elif new_status == "SKIPPED" and appointment.status in (
        AppointmentStatus.ARRIVED.value, AppointmentStatus.WAITING.value,
    ):
        target = AppointmentStatus.NO_SHOW.value
        appointment.no_show = True
    if target and target != appointment.status:
        db.add(AppointmentStatusHistory(
            appointment_id=appointment.id, from_status=appointment.status,
            to_status=target, changed_by=actor.user_id, note="queue",
        ))
        appointment.status = target
    return appointment


def _queue_op(db: Session, actor, entry_id, new_status: str, require_perm: str,
              from_statuses: tuple) -> dict:
    actor.require(require_perm)
    entry = _get_entry(db, entry_id)
    queue = db.get(Queue, entry.queue_id)
    if actor.hospital_id != queue.hospital_id and not actor.is_system_admin:
        raise PermissionDeniedError("Wrong hospital scope.")
    doctor = _doctor_scope(db, actor)
    if doctor is not None:
        if entry.doctor_id and entry.doctor_id != doctor.id:
            raise PermissionDeniedError("This patient is waiting for another doctor.")
        if entry.doctor_id is None:
            entry.doctor_id = doctor.id  # doctor picks up an unassigned walk-in
    if entry.status not in from_statuses:
        raise ValidationError(f"Cannot move entry from {entry.status} to {new_status}.")

    now = datetime.now(timezone.utc)
    entry.status = new_status
    if new_status == "CALLED":
        entry.called_time = now
    if new_status == "IN_SERVICE":
        entry.called_time = entry.called_time or now
        entry.service_start = entry.service_start or now
    if new_status == "DONE":
        entry.service_start = entry.service_start or now
        entry.service_end = now

    appointment = _sync_appointment(db, actor, entry, new_status, now)
    refresh_queue(db, queue)

    if new_status == "CALLED":
        dept = queue.department
        where = (getattr(dept, "location", None) or (dept.name if dept else None) or "the clinic")
        _notify_patient(
            db, entry, queue, "queue.called", "It's your turn now",
            f"Ticket #{entry.ticket_number}: please proceed to {where} now — the doctor is waiting for you.",
        )
    _notify_next_up(db, queue)
    db.commit()
    _estimate_waits(db, queue)
    broadcast_queue(db, queue)
    if appointment is not None:
        events.emit_appointment_update(queue.hospital_id, appointment.id, appointment.status)
    return queue_entry_out(entry)


def call_entry(db: Session, actor, entry_id) -> dict:
    return _queue_op(db, actor, entry_id, "CALLED", "queue:manage", ("WAITING", "CALLED"))


def start_entry(db: Session, actor, entry_id) -> dict:
    return _queue_op(db, actor, entry_id, "IN_SERVICE", "queue:manage", ("WAITING", "CALLED"))


def complete_entry(db: Session, actor, entry_id) -> dict:
    return _queue_op(db, actor, entry_id, "DONE", "queue:manage", ("IN_SERVICE", "CALLED"))


def skip_entry(db: Session, actor, entry_id) -> dict:
    return _queue_op(db, actor, entry_id, "SKIPPED", "queue:manage", ("WAITING", "CALLED"))


def call_next(db: Session, actor, department_id: Optional[uuid.UUID] = None) -> Optional[dict]:
    """Call the next waiting patient. For doctors: the next one in *their* line."""
    actor.require("queue:manage")
    today = local_today(_hospital(db, actor.hospital_id))
    doctor = _doctor_scope(db, actor)
    dept_id = department_id or (doctor.department_id if doctor else None)
    if dept_id is None:
        raise ValidationError("department_id is required.")
    queue = db.query(Queue).filter(Queue.department_id == dept_id, Queue.queue_date == today).first()
    if queue is None or (queue.hospital_id != actor.hospital_id and not actor.is_system_admin):
        return None
    candidates = [e for e in _load_entries(db, queue, doctor) if e.status == "WAITING"]
    if doctor is not None:
        # Own patients first, then unassigned walk-ins
        candidates.sort(key=lambda e: (e.doctor_id is None, e.position))
    if not candidates:
        return None
    return call_entry(db, actor, candidates[0].id)


def on_appointment_transition(db: Session, appointment: Appointment) -> None:
    """Called by appointment_service after it changes an appointment that may
    have a queue entry (start/complete consultation, cancel, no-show)."""
    entries = db.query(QueueEntry).filter(QueueEntry.appointment_id == appointment.id).all()
    seen = set()
    for entry in entries:
        if entry.queue_id in seen:
            continue
        seen.add(entry.queue_id)
        queue = db.get(Queue, entry.queue_id)
        if queue is None:
            continue
        refresh_queue(db, queue)
        _notify_next_up(db, queue)
        db.commit()
        broadcast_queue(db, queue)
