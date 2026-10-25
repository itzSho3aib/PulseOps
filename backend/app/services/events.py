import asyncio
import logging
from typing import Optional

from app.websocket import manager

logger = logging.getLogger("pulseops.events")

_loop: Optional[asyncio.AbstractEventLoop] = None


def set_event_loop(loop: Optional[asyncio.AbstractEventLoop]) -> None:
    global _loop
    _loop = loop


def emit(hospital_id, event_type: str, data: dict) -> None:
    """Thread-safe event broadcast. Called from sync service code running in the
    worker threadpool; schedules the async broadcast on the main event loop."""
    if _loop is None or hospital_id is None:
        return
    try:
        asyncio.run_coroutine_threadsafe(
            manager.broadcast(str(hospital_id), event_type, data), _loop
        )
    except Exception as e:  # noqa: BLE001 — events must never break business flows
        logger.warning("Failed to emit %s: %s", event_type, e)


def emit_to_user(user_id, event_type: str, data: dict) -> None:
    """Thread-safe user-targeted event (e.g. notification.created)."""
    if _loop is None or user_id is None:
        return
    try:
        asyncio.run_coroutine_threadsafe(
            manager.send_to_user(str(user_id), event_type, data), _loop
        )
    except Exception as e:  # noqa: BLE001 — events must never break business flows
        logger.warning("Failed to emit %s to user: %s", event_type, e)


def emit_queue_update(hospital_id, department_id) -> None:
    emit(hospital_id, "queue.updated", {"department_id": str(department_id)})


def emit_appointment_update(hospital_id, appointment_id, status) -> None:
    emit(hospital_id, "appointment.updated", {
        "appointment_id": str(appointment_id), "status": status,
    })
