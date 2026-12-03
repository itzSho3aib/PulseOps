from datetime import datetime
from typing import Any, Dict, List, Optional

from pydantic import BaseModel, Field


class ConversationCreate(BaseModel):
    hospital_id: Optional[str] = None  # required for patients; staff use their active hospital


class ConversationOut(BaseModel):
    id: str
    hospital_id: Optional[str] = None
    title: str
    status: str
    created_at: datetime
    last_message_at: Optional[datetime] = None


class ChatRequest(BaseModel):
    conversation_id: str
    message: str = Field(min_length=1, max_length=4000)
    # Trusted application metadata about where the user is and what they can
    # see (path / role / selected department) — injected as context, not advice.
    page_context: Optional[Dict[str, str]] = None


class SpeakRequest(BaseModel):
    text: str = Field(min_length=1, max_length=1500)


class Citation(BaseModel):
    document_id: str
    filename: str
    page_number: int


class EmergencyInfo(BaseModel):
    level: str = "EMERGENCY"
    guidance: str
    emergency_department: Optional[str] = None
    emergency_phone: Optional[str] = None


class PendingActionSummary(BaseModel):
    action: str  # BOOK | CANCEL | RESCHEDULE
    appointment: Optional[dict] = None
    doctor_name: Optional[str] = None
    department_name: Optional[str] = None
    date: Optional[str] = None
    start_time: Optional[str] = None


class PendingAction(BaseModel):
    action_id: str
    action: str
    summary: PendingActionSummary
    expires_at: Optional[datetime] = None


class ToolCallInfo(BaseModel):
    tool_name: str
    status: str


class SuggestedReply(BaseModel):
    label: str
    text: str
    icon: Optional[str] = "💬"


class ChatResponse(BaseModel):
    conversation_id: str
    message: Dict[str, Any]
    tool_calls: List[ToolCallInfo] = []
    citations: Optional[List[Citation]] = None
    pending_action: Optional[PendingAction] = None
    emergency: Optional[EmergencyInfo] = None
    degraded: bool = False
    suggested_replies: Optional[List[SuggestedReply]] = None
