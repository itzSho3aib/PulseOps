from datetime import datetime
from typing import List, Optional

from pydantic import BaseModel, Field

from app.models.enums import DocumentType


class DocumentOut(BaseModel):
    id: str
    filename: str
    document_type: DocumentType
    version: int
    status: str
    page_count: Optional[int] = None
    size_bytes: int
    error: Optional[str] = None
    created_at: datetime


class RagSearchRequest(BaseModel):
    query: str = Field(min_length=2, max_length=500)
    k: int = Field(4, ge=1, le=10)


class RagSearchResult(BaseModel):
    document_id: str
    filename: str
    page_number: int
    chunk_index: int
    score: float
    content: str
    injection_flagged: bool = False


class RagSearchResponse(BaseModel):
    hospital_id: str
    results: List[RagSearchResult]
    degraded: bool = False
    message: Optional[str] = None
