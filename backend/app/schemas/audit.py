from datetime import datetime
from typing import Optional

from pydantic import BaseModel


class AuditLogOut(BaseModel):
    id: str
    user_id: Optional[str] = None
    user_email: Optional[str] = None
    hospital_id: Optional[str] = None
    action: str
    resource_type: Optional[str] = None
    resource_id: Optional[str] = None
    ip_address: Optional[str] = None
    details: Optional[dict] = None
    created_at: datetime


class AiAuditLogOut(BaseModel):
    id: str
    user_id: Optional[str] = None
    user_email: Optional[str] = None
    hospital_id: Optional[str] = None
    conversation_id: Optional[str] = None
    intent: Optional[str] = None
    safety_result: Optional[str] = None
    retrieved_documents: Optional[list] = None
    tool_requested: Optional[str] = None
    tool_arguments: Optional[dict] = None
    tool_result: Optional[dict] = None
    final_response: Optional[str] = None
    model: Optional[str] = None
    execution_status: str
    latency_ms: Optional[int] = None
    created_at: datetime
