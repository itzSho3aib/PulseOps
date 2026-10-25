from datetime import datetime
from typing import Optional

from pydantic import BaseModel, Field


class RecommendationOut(BaseModel):
    id: str
    hospital_id: str
    department_id: str
    department_name: Optional[str] = None
    type: str
    title: str
    description: str
    rationale: Optional[dict] = None
    proposed_action: Optional[dict] = None
    status: str
    reviewed_by: Optional[str] = None
    reviewed_at: Optional[datetime] = None
    review_note: Optional[str] = None
    executed_at: Optional[datetime] = None
    created_at: datetime


class ReviewRequest(BaseModel):
    note: Optional[str] = Field(None, max_length=500)
