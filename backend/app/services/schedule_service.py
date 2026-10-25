import uuid
from datetime import date, datetime, time, timedelta, timezone
from typing import List, Optional

from sqlalchemy import or_
from sqlalchemy.orm import Session, joinedload

from app.core.exceptions import NotFoundError, ValidationError
from app.models.appointments import Appointment
from app.models.enums import SLOT_OCCUPYING_STATUSES, AppointmentStatus, TimeOffType
from app.models.people import Doctor
from app.models.scheduling import DoctorSchedule, DoctorTimeOff, ScheduleBreak
from app.services import audit_service
from app.services.serializers import schedule_out, time_off_out

WEEKDAY_NAMES = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]


# ---------------- Schedule CRUD ----------------

def list_schedules(db: Session, doctor_id: uuid.UUID) -> List[dict]:
    schedules = (
        db.query(DoctorSchedule)
        .options(joinedload(DoctorSchedule.breaks))
        .filter(DoctorSchedule.doctor_id == doctor_id)
        .order_by(DoctorSchedule.weekday, DoctorSchedule.start_time)
        .all()
    )
    return [schedule_out(s) for s in schedules]


def validate_schedule_bounds(data: dict) -> None:
    if data["start_time"] >= data["end_time"]:
        raise ValidationError("Schedule start time must be before end time.")
    if data.get("weekday") is None and data.get("specific_date") is None:
        raise ValidationError("Schedule needs either a weekday or a specific date.")


def create_schedule(db: Session, data: dict, actor) -> dict:
    from app.services.doctors_service import get_doctor_entity
    doctor = get_doctor_entity(db, uuid.UUID(data["doctor_id"]))
    validate_schedule_bounds(data)
    schedule = DoctorSchedule(
        doctor_id=doctor.id,
        clinic_id=uuid.UUID(data["clinic_id"]) if data.get("clinic_id") else None,
        weekday=data.get("weekday"),
        specific_date=data.get("specific_date"),
        start_time=data["start_time"],
        end_time=data["end_time"],
        slot_minutes=data.get("slot_minutes", 20),
        max_daily_appointments=data.get("max_daily_appointments"),
    )
    db.add(schedule)
    db.flush()
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=doctor.hospital_id,
                               action="schedule.created", resource_type="schedule", resource_id=schedule.id)
    db.commit()
    return schedule_out(schedule)


def update_schedule(db: Session, schedule_id: uuid.UUID, data: dict, actor) -> dict:
    schedule = db.get(DoctorSchedule, schedule_id)
    if schedule is None:
        raise NotFoundError("Schedule not found.")
    for field in ("clinic_id", "start_time", "end_time", "slot_minutes", "max_daily_appointments", "is_active"):
        if field in data and data[field] is not None:
            setattr(schedule, field, data[field])
    if schedule.start_time >= schedule.end_time:
        raise ValidationError("Schedule start time must be before end time.")
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=schedule.doctor.hospital_id,
                               action="schedule.updated", resource_type="schedule", resource_id=schedule.id)
    db.commit()
    return schedule_out(schedule)


def delete_schedule(db: Session, schedule_id: uuid.UUID, actor) -> None:
    schedule = db.get(DoctorSchedule, schedule_id)
    if schedule is None:
        raise NotFoundError("Schedule not found.")
    hospital_id = schedule.doctor.hospital_id
    db.delete(schedule)
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=hospital_id,
                               action="schedule.deleted", resource_type="schedule", resource_id=schedule_id)
    db.commit()


def create_break(db: Session, schedule_id: uuid.UUID, data: dict, actor) -> dict:
    schedule = db.get(DoctorSchedule, schedule_id)
    if schedule is None:
        raise NotFoundError("Schedule not found.")
    if data["start_time"] >= data["end_time"]:
        raise ValidationError("Break start time must be before end time.")
    if data["start_time"] < schedule.start_time or data["end_time"] > schedule.end_time:
        raise ValidationError("Break must be inside the schedule window.")
    brk = ScheduleBreak(
        schedule_id=schedule_id, start_time=data["start_time"],
        end_time=data["end_time"], reason=data.get("reason"),
    )
    db.add(brk)
    db.flush()
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=schedule.doctor.hospital_id,
                               action="schedule.break_created", resource_type="break", resource_id=brk.id)
    db.commit()
    return {"id": str(brk.id), "schedule_id": str(schedule_id),
            "start_time": brk.start_time.isoformat(), "end_time": brk.end_time.isoformat(),
            "reason": brk.reason}


def delete_break(db: Session, schedule_id: uuid.UUID, break_id: uuid.UUID, actor) -> None:
    brk = db.get(ScheduleBreak, break_id)
    if brk is None or brk.schedule_id != schedule_id:
        raise NotFoundError("Break not found.")
    hospital_id = brk.schedule.doctor.hospital_id
    db.delete(brk)
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=hospital_id,
                               action="schedule.break_deleted", resource_type="break", resource_id=break_id)
    db.commit()


def add_time_off(db: Session, doctor_id: uuid.UUID, data: dict, actor) -> dict:
    from app.services.doctors_service import get_doctor_entity
    doctor = get_doctor_entity(db, doctor_id)
    if data["date_from"] > data["date_to"]:
        raise ValidationError("date_from must be on or before date_to.")
    entry = DoctorTimeOff(
        doctor_id=doctor.id, date_from=data["date_from"], date_to=data["date_to"],
        type=data.get("type", TimeOffType.VACATION.value), reason=data.get("reason"),
    )
    db.add(entry)
    db.flush()
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=doctor.hospital_id,
                               action="schedule.timeoff_added", resource_type="time_off", resource_id=entry.id)
    db.commit()
    return time_off_out(entry)


def list_time_off(db: Session, doctor_id: uuid.UUID) -> List[dict]:
    rows = db.query(DoctorTimeOff).filter(DoctorTimeOff.doctor_id == doctor_id).order_by(DoctorTimeOff.date_from).all()
    return [time_off_out(t) for t in rows]


# ---------------- Availability computation ----------------

def _overlaps_time_off(db: Session, doctor_id: uuid.UUID, day: date) -> bool:
    return db.query(DoctorTimeOff).filter(
        DoctorTimeOff.doctor_id == doctor_id,
        DoctorTimeOff.date_from <= day,
        DoctorTimeOff.date_to >= day,
    ).count() > 0


def _breaks_for(schedules: List[DoctorSchedule]) -> List[tuple]:
    windows = []
    for s in schedules:
        for b in s.breaks:
            windows.append((b.start_time, b.end_time))
    return windows


def generate_slots(db: Session, doctor: Doctor, day: date) -> List[dict]:
    """Real available slots: schedules − breaks − time off − booked − past − daily cap."""
    weekly = (
        db.query(DoctorSchedule)
        .options(joinedload(DoctorSchedule.breaks))
        .filter(
            DoctorSchedule.doctor_id == doctor.id,
            DoctorSchedule.is_active.is_(True),
            DoctorSchedule.weekday == day.weekday(),
        )
        .all()
    )
    extra = (
        db.query(DoctorSchedule)
        .options(joinedload(DoctorSchedule.breaks))
        .filter(
            DoctorSchedule.doctor_id == doctor.id,
            DoctorSchedule.is_active.is_(True),
            DoctorSchedule.specific_date == day,
        )
        .all()
    )
    schedules = list({s.id: s for s in weekly + extra}.values())
    if not schedules:
        return []
    if _overlaps_time_off(db, doctor.id, day):
        return []

    booked = {
        (a.start_time, a.end_time)
        for a in db.query(Appointment).filter(
            Appointment.doctor_id == doctor.id,
            Appointment.appointment_date == day,
            Appointment.status.in_([s.value for s in SLOT_OCCUPYING_STATUSES]),
        ).all()
    }

    now_local = datetime.now()
    today = now_local.date()
    booked_count_today = len(booked) if day == today else (
        db.query(Appointment).filter(
            Appointment.doctor_id == doctor.id,
            Appointment.appointment_date == day,
            Appointment.status.in_([s.value for s in SLOT_OCCUPYING_STATUSES]),
        ).count()
    )

    slots: List[dict] = []
    breaks = _breaks_for(schedules)
    for schedule in sorted(schedules, key=lambda s: s.start_time):
        cursor = datetime.combine(day, schedule.start_time)
        end = datetime.combine(day, schedule.end_time)
        step = timedelta(minutes=schedule.slot_minutes)
        while cursor + step <= end:
            slot_start = cursor.time()
            slot_end = (cursor + step).time()
            cursor += step

            in_break = any(bs < slot_end and be > slot_start for bs, be in breaks)
            is_booked = any(bs == slot_start for bs, _ in booked)
            overlaps_booked = any(bs < slot_end and be > slot_start for bs, be in booked)
            in_past = datetime.combine(day, slot_start) < now_local
            over_cap = (
                schedule.max_daily_appointments is not None
                and booked_count_today >= schedule.max_daily_appointments
            )
            available = not (in_break or is_booked or overlaps_booked or in_past or over_cap)
            slots.append({
                "start": slot_start.isoformat()[:5],
                "end": slot_end.isoformat()[:5],
                "available": available,
            })
    # dedupe across overlapping schedules, keeping availability if any window offers it
    merged: dict = {}
    for slot in slots:
        key = slot["start"]
        if key not in merged or slot["available"]:
            merged[key] = slot
    return [merged[k] for k in sorted(merged)]


def available_slots(db: Session, doctor_id: uuid.UUID, day: date) -> dict:
    doctor = db.get(Doctor, doctor_id)
    if doctor is None or not doctor.is_active:
        raise NotFoundError("Doctor not found.")
    return {
        "doctor_id": str(doctor.id),
        "date": day.isoformat(),
        "slots": generate_slots(db, doctor, day),
    }


def next_week_availability(db: Session, doctor: Doctor, days: int = 7) -> List[dict]:
    result = []
    start = datetime.now().date()
    for offset in range(days):
        day = start + timedelta(days=offset)
        slots = generate_slots(db, doctor, day)
        result.append({
            "date": day.isoformat(),
            "slots": sum(1 for s in slots if s["available"]),
        })
    return result


def validate_slot_bookable(db: Session, doctor: Doctor, day: date, start: time, end: time,
                           exclude_appointment_id: Optional[uuid.UUID] = None) -> None:
    """Server-side slot validation used by booking and rescheduling."""
    from app.core.exceptions import DailyLimitError, InBreakError, InPastError, OutsideScheduleError

    now_local = datetime.now()
    slot_dt = datetime.combine(day, start)
    if slot_dt < now_local:
        raise InPastError("Cannot book an appointment in the past.")

    weekly = db.query(DoctorSchedule).filter(
        DoctorSchedule.doctor_id == doctor.id,
        DoctorSchedule.is_active.is_(True),
        DoctorSchedule.weekday == day.weekday(),
    ).all()
    extra = db.query(DoctorSchedule).filter(
        DoctorSchedule.doctor_id == doctor.id,
        DoctorSchedule.is_active.is_(True),
        DoctorSchedule.specific_date == day,
    ).all()
    schedules = weekly + extra
    if not schedules:
        raise OutsideScheduleError("The doctor has no scheduled working hours for this date.")

    if _overlaps_time_off(db, doctor.id, day):
        raise OutsideScheduleError("The doctor is on time off for this date.")

    matched = None
    for s in schedules:
        if s.start_time <= start and end <= s.end_time:
            matched = s
            break
    if matched is None:
        raise OutsideScheduleError("Appointment time is outside the doctor's scheduled working hours.")

    if getattr(matched, "id", None):
        for b in db.query(ScheduleBreak).filter(ScheduleBreak.schedule_id == matched.id).all():
            if b.start_time < end and b.end_time > start:
                raise InBreakError("This time overlaps the doctor's break.")

    daily_cap = matched.max_daily_appointments
    if daily_cap is not None:
        q = db.query(Appointment).filter(
            Appointment.doctor_id == doctor.id,
            Appointment.appointment_date == day,
            Appointment.status.in_([s.value for s in SLOT_OCCUPYING_STATUSES]),
        )
        if exclude_appointment_id:
            q = q.filter(Appointment.id != exclude_appointment_id)
        if q.count() >= daily_cap:
            raise DailyLimitError("The doctor's daily appointment limit is reached for this date.")

    # Verify slot is valid
    if start >= end:
        raise ValidationError("Appointment start time must be before end time.")
