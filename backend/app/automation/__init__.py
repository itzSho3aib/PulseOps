"""n8n automation via a transactional outbox. Core flows write events; a
dispatcher ships them to the n8n webhook best-effort. n8n downtime never
affects appointment functionality."""
import logging
from datetime import datetime, timezone
from typing import Optional

import httpx
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.models.automation import N8nEvent

logger = logging.getLogger("pulseops.automation")

APPOINTMENT_CREATED = "appointment.created"
APPOINTMENT_CANCELLED = "appointment.cancelled"
APPOINTMENT_RESCHEDULED = "appointment.rescheduled"
REMINDER_DUE = "appointment.reminder_due"


def enqueue_event(db: Session, event_type: str, payload: dict,
                  hospital_id: Optional[str] = None) -> N8nEvent:
    event = N8nEvent(event_type=event_type, payload=payload, hospital_id=hospital_id)
    db.add(event)
    db.flush()
    return event


def dispatch_event(db: Session, event: N8nEvent) -> bool:
    """Attempts delivery of one outbox event. Non-throwing by design."""
    s = get_settings()
    if not s.n8n_configured:
        return False
    try:
        response = httpx.post(
            s.n8n_webhook_url,
            json={
                "event_type": event.event_type,
                "hospital_id": str(event.hospital_id) if event.hospital_id else None,
                "payload": event.payload,
                "sent_at": datetime.now(timezone.utc).isoformat(),
            },
            headers={"X-Webhook-Secret": s.n8n_webhook_secret},
            timeout=10,
        )
        event.response_code = response.status_code
        if response.status_code < 400:
            event.status = "SENT"
            event.sent_at = datetime.now(timezone.utc)
            return True
        event.last_error = f"HTTP {response.status_code}"
    except httpx.HTTPError as e:
        event.last_error = str(e)[:500]
    event.attempts += 1
    if event.attempts >= 5:
        event.status = "FAILED"
    db.commit()
    return False


def enqueue_and_dispatch(db: Session, event_type: str, payload: dict,
                         hospital_id: Optional[str] = None) -> Optional[N8nEvent]:
    """Convenience for service layer: enqueue + immediate best-effort dispatch.
    Called AFTER the transactional commit so a failure can't roll back business data."""
    event = enqueue_event(db, event_type, payload, hospital_id)
    try:
        dispatch_event(db, event)
    except Exception as e:  # noqa: BLE001
        logger.warning("n8n dispatch failed for %s: %s", event_type, e)
        db.commit()
    return event
