import logging
import smtplib
import uuid
from datetime import datetime, timezone
from email.message import EmailMessage
from typing import Optional

from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.models.notifications import Notification

logger = logging.getLogger("pulseops.notifications")


def send_email_smtp(to_email: str, subject: str, body: str) -> bool:
    """Best-effort SMTP delivery. Failures are logged, never raised — in-app
    notifications remain the source of truth."""
    s = get_settings()
    if not s.smtp_configured or not to_email:
        logger.info(
            "\n" + "=" * 50 + "\n"
            "[EMAIL SERVICE] (SMTP not configured - local log)\n"
            "To: %s\nSubject: %s\n\n%s\n" + "=" * 50,
            to_email, subject, body,
        )
        return False
    try:
        msg = EmailMessage()
        msg["From"] = s.smtp_from
        msg["To"] = to_email
        msg["Subject"] = subject
        msg.set_content(body)
        with smtplib.SMTP(s.smtp_host, s.smtp_port, timeout=10) as server:
            server.starttls()
            if s.smtp_user:
                server.login(s.smtp_user, s.smtp_password)
            server.send_message(msg)
        return True
    except Exception as e:  # noqa: BLE001 — email must never break core flows
        logger.warning("Email delivery failed: %s", e)
        return False


def send_sms(to_phone: str, message: str) -> bool:
    """Best-effort SMS delivery. Failures are logged, never raised.
    If Twilio or an SMS Gateway is configured, dispatches real SMS HTTP request.
    Always logs the dispatched SMS clearly to the server console."""
    if not to_phone:
        return False
    clean_phone = to_phone.strip()
    s = get_settings()

    # 1. Twilio Live Integration
    if s.twilio_account_sid and s.twilio_auth_token and s.twilio_from_number:
        try:
            import httpx
            url = f"https://api.twilio.com/2010-04-01/Accounts/{s.twilio_account_sid}/Messages.json"
            resp = httpx.post(
                url,
                data={
                    "To": clean_phone,
                    "From": s.twilio_from_number,
                    "Body": message,
                },
                auth=(s.twilio_account_sid, s.twilio_auth_token),
                timeout=10.0,
            )
            if resp.status_code in (200, 201):
                logger.info("[SMS] Twilio message dispatched to %s", clean_phone)
                return True
            logger.warning("[SMS] Twilio dispatch returned %s: %s", resp.status_code, resp.text)
        except Exception as e:
            logger.warning("[SMS] Twilio dispatch error: %s", e)

    # 2. Generic HTTP SMS Gateway Integration
    elif s.sms_gateway_url:
        try:
            import httpx
            headers = {"Authorization": f"Bearer {s.sms_gateway_api_key}"} if s.sms_gateway_api_key else {}
            resp = httpx.post(
                s.sms_gateway_url,
                json={"phone": clean_phone, "message": message},
                headers=headers,
                timeout=10.0,
            )
            if resp.is_success:
                logger.info("[SMS] Gateway message dispatched to %s", clean_phone)
                return True
            logger.warning("[SMS] Gateway returned %s: %s", resp.status_code, resp.text)
        except Exception as e:
            logger.warning("[SMS] Gateway dispatch error: %s", e)

    # 3. Server Console Log (development / fallback audit)
    logger.info(
        "\n" + "=" * 50 + "\n"
        "[SMS SERVICE DISPATCH]\n"
        "To (Phone): %s\n"
        "Message: %s\n" + "=" * 50,
        clean_phone, message,
    )
    return True


def notify_user(
    db: Session,
    user_id,
    type_: str,
    title: str,
    body: str,
    hospital_id=None,
    payload: Optional[dict] = None,
    send_email_to: Optional[str] = None,
) -> Notification:
    notification = Notification(
        id=uuid.uuid4(),
        user_id=user_id,
        hospital_id=hospital_id,
        type=type_,
        title=title,
        body=body,
        channel="EMAIL" if send_email_to else "IN_APP",
        payload=payload,
    )
    db.add(notification)
    if send_email_to:
        send_email_smtp(send_email_to, f"[PulseOps] {title}", body)
        notification.email_sent_at = datetime.now(timezone.utc)
    _deliver_realtime(notification)
    return notification


def _deliver_realtime(notification: Notification) -> None:
    """Fire-and-forget realtime delivery of a freshly created notification:
    a `notification.created` WS event to the owner's open sessions. Best-effort."""
    data = {
        "id": str(notification.id),
        "type": notification.type,
        "title": notification.title,
        "body": notification.body,
        "is_read": False,
        "payload": notification.payload or {},
        "created_at": (notification.created_at or datetime.now(timezone.utc)).isoformat(),
    }
    try:
        from app.services.events import emit_to_user

        emit_to_user(str(notification.user_id), "notification.created", data)
    except Exception as e:  # noqa: BLE001
        logger.warning("WS notification emit failed: %s", e)


NOTIFICATION_TEMPLATES = {
    "appointment.created": ("Appointment booked", "Your appointment with {doctor} on {date} at {start} is booked."),
    "appointment.confirmed": ("Appointment confirmed", "Your appointment with {doctor} on {date} at {start} is confirmed."),
    "appointment.cancelled": ("Appointment cancelled", "Your appointment with {doctor} on {date} at {start} was cancelled."),
    "appointment.rescheduled": ("Appointment rescheduled", "Your appointment with {doctor} was moved to {date} at {start}."),
    "appointment.reminder": ("Appointment reminder", "Reminder: appointment with {doctor} tomorrow at {start}."),
    "queue.ready": ("Your turn is soon", "You are next in the queue at {department}. Please proceed to {location}."),
}


def notify_appointment_event(db, appointment, event: str, extra: Optional[dict] = None) -> Optional[Notification]:
    template = NOTIFICATION_TEMPLATES.get(event)
    if not template:
        return None
    title, body = template
    doctor_name = (
        appointment.doctor.user.full_name
        if appointment.doctor and appointment.doctor.user
        else "your doctor"
    )
    if doctor_name != "your doctor" and not doctor_name.lower().startswith("dr"):
        doctor_name = f"Dr. {doctor_name}"
    fmt = {
        "doctor": doctor_name,
        "date": str(appointment.appointment_date),
        "start": str(appointment.start_time)[:5],
        "department": appointment.doctor.department.name if appointment.doctor and appointment.doctor.department else "the department",
        "location": appointment.doctor.department.location or "the clinic" if appointment.doctor and appointment.doctor.department else "the clinic",
        **(extra or {}),
    }
    return notify_user(
        db,
        user_id=appointment.patient.user_id,
        type_=event,
        title=title,
        body=body.format(**fmt),
        hospital_id=appointment.hospital_id,
        payload={
            "appointment_id": str(appointment.id),
            # Kept in the payload so clients can render localized copies of
            # the stored English template.
            "doctor": fmt["doctor"],
            "date": fmt["date"],
            "start": fmt["start"],
            "department": fmt["department"],
            "location": fmt["location"],
            **(extra or {}),
        },
        send_email_to=appointment.patient.user.email,
    )
