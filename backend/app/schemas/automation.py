from datetime import datetime
from typing import Optional

from pydantic import BaseModel


class AutomationStatus(BaseModel):
    n8n_configured: bool
    webhook_url_set: bool
    smtp_configured: bool
    last_event_at: Optional[datetime] = None
    recent_failures: int = 0
    pending_events: int = 0


class N8nEventOut(BaseModel):
    id: str
    event_type: str
    hospital_id: Optional[str] = None
    payload: Optional[dict] = None
    status: str
    attempts: int
    last_error: Optional[str] = None
    response_code: Optional[int] = None
    created_at: datetime
    sent_at: Optional[datetime] = None


class ReminderTriggerRequest(BaseModel):
    appointment_id: str


class SystemHealth(BaseModel):
    database: str
    gemini_configured: bool
    n8n_configured: bool
    smtp_configured: bool
    websocket_clients: int
    version: str
    env: str
