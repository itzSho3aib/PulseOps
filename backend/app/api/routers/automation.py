from fastapi import APIRouter, Depends, Header, Query

from app.api import deps
from app.auth.dependencies import Actor, require_permissions
from app.core.config import get_settings
from app.core.exceptions import AppError, PermissionDeniedError
from app.core.responses import ok
from app.models.automation import N8nEvent
from app.schemas.automation import AutomationStatus, ReminderTriggerRequest, SystemHealth
from app.services.serializers import n8n_event_out

router = APIRouter(tags=["automation"])


@router.get("/automation/status")
def automation_status(db=Depends(deps.db_session),
                      actor: Actor = Depends(require_permissions("automation:manage"))):
    from datetime import datetime, timezone
    s = get_settings()
    last_event = db.query(N8nEvent).order_by(N8nEvent.created_at.desc()).first()
    failures = db.query(N8nEvent).filter(N8nEvent.status == "FAILED").count()
    pending = db.query(N8nEvent).filter(N8nEvent.status == "PENDING").count()
    return ok(AutomationStatus(
        n8n_configured=s.n8n_configured,
        webhook_url_set=bool(s.n8n_webhook_url),
        smtp_configured=s.smtp_configured,
        last_event_at=last_event.created_at if last_event else None,
        recent_failures=failures,
        pending_events=pending,
    ).model_dump(mode="json"))


@router.get("/automation/events")
def automation_events(status: str | None = None, page: int = Query(1, ge=1),
                      page_size: int = Query(20, ge=1, le=100),
                      db=Depends(deps.db_session),
                      actor: Actor = Depends(require_permissions("automation:manage"))):
    query = db.query(N8nEvent)
    if status:
        query = query.filter(N8nEvent.status == status)
    total = query.count()
    rows = query.order_by(N8nEvent.created_at.desc()).offset((page - 1) * page_size).limit(page_size).all()
    return ok({"items": [n8n_event_out(e) for e in rows], "total": total,
               "page": page, "page_size": page_size})


@router.post("/automation/test")
def test_automation(db=Depends(deps.db_session),
                    actor: Actor = Depends(require_permissions("automation:manage"))):
    from app.automation import enqueue_and_dispatch
    event = enqueue_and_dispatch(db, "test.ping", {"triggered_by": str(actor.user_id)})
    if event is None:
        return ok({"delivered": False, "message": "n8n webhook is not configured."})
    return ok({"delivered": event.status == "SENT", "status": event.status,
               "response_code": event.response_code, "last_error": event.last_error})


@router.post("/automation/trigger/reminder", status_code=202)
def trigger_reminder(payload: ReminderTriggerRequest,
                     x_webhook_secret: str = Header(default=""),
                     db=Depends(deps.db_session)):
    """Called by n8n (or a cron) to materialize a reminder notification.
    Authenticated by the shared webhook secret — not by user tokens."""
    from datetime import datetime, timezone
    from sqlalchemy.orm import Session as _Session
    from app.services.appointment_service import get_appointment_entity
    from app.services.notifications import notify_appointment_event

    s = get_settings()
    if x_webhook_secret != s.n8n_webhook_secret:
        raise PermissionDeniedError("Invalid webhook secret.")
    appointment = get_appointment_entity(db, payload.appointment_id)
    if appointment.status not in ("BOOKED", "CONFIRMED"):
        return ok({"reminder_created": False, "reason": f"status is {appointment.status}"})
    notification = notify_appointment_event(db, appointment, "appointment.reminder")
    db.commit()
    return ok({"reminder_created": notification is not None})


# ---------- Admin (system) ----------

@router.get("/admin/health")
def system_health(db=Depends(deps.db_session),
                  actor: Actor = Depends(require_permissions("system:manage"))):
    from app.core.config import get_settings as gs
    from app.websocket import manager
    s = gs()
    database_ok = "ok"
    try:
        from sqlalchemy import text as sql_text
        db.execute(sql_text("SELECT 1"))
    except Exception:  # noqa: BLE001
        database_ok = "error"
    return ok(SystemHealth(
        database=database_ok,
        gemini_configured=s.gemini_configured,
        n8n_configured=s.n8n_configured,
        smtp_configured=s.smtp_configured,
        websocket_clients=manager.client_count(),
        version=s.version,
        env=s.env,
    ).model_dump())
