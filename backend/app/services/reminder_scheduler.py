import logging
import threading
import time
from datetime import datetime, timedelta

from app.core.config import get_settings

logger = logging.getLogger("pulseops.reminders")

_started = False


def start_reminder_scheduler() -> None:
    """Background daemon that materializes `appointment.reminder` notifications
    for appointments starting within the reminder window. n8n normally calls
    POST /automation/trigger/reminder; this built-in loop keeps reminders
    working on plain installs (no n8n). Idempotent: one reminder per
    appointment (payload.appointment_id lookup)."""
    global _started
    if _started:
        return
    _started = True
    threading.Thread(target=_run, name="reminder-scheduler", daemon=True).start()
    logger.info("Reminder scheduler started")


def _run() -> None:
    interval = max(1, get_settings().reminder_check_interval_minutes) * 60
    while True:
        try:
            _tick()
        except Exception as e:  # noqa: BLE001 — scheduler must survive anything
            logger.warning("Reminder tick failed: %s", e)
        time.sleep(interval)


def _tick() -> None:
    from app.database.session import SessionLocal
    from app.models.appointments import Appointment
    from app.models.notifications import Notification
    from app.services.notifications import notify_appointment_event

    settings = get_settings()
    now = datetime.now()
    horizon = now + timedelta(hours=settings.reminder_window_hours)
    session = SessionLocal()
    try:
        upcoming = session.query(Appointment).filter(
            Appointment.status.in_(["BOOKED", "CONFIRMED"]),
            Appointment.appointment_date >= now.date(),
        ).all()
        sent = 0
        for appt in upcoming:
            start_dt = datetime.combine(appt.appointment_date, appt.start_time)
            if not (now < start_dt <= horizon):
                continue
            already = session.query(Notification).filter(
                Notification.type == "appointment.reminder",
                Notification.payload["appointment_id"].astext == str(appt.id),
            ).first()
            if already:
                continue
            notify_appointment_event(session, appt, "appointment.reminder")
            sent += 1
        if sent:
            session.commit()
            logger.info("Sent %d appointment reminder(s)", sent)
    finally:
        session.close()
