from typing import Any, Dict, Generic, Iterable, List, Optional, TypeVar

from pydantic import BaseModel

T = TypeVar("T")


class Envelope(BaseModel, Generic[T]):
    success: bool = True
    data: Optional[T] = None


class ErrorBody(BaseModel):
    code: str
    message: str
    details: Optional[Dict[str, Any]] = None


class ErrorEnvelope(BaseModel):
    success: bool = False
    error: ErrorBody


class Page(BaseModel, Generic[T]):
    items: List[T]
    total: int
    page: int
    page_size: int


def ok(data: Any = None) -> Dict[str, Any]:
    return {"success": True, "data": data}


def ok_page(items: Iterable[Any], total: int, page: int, page_size: int) -> Dict[str, Any]:
    return {"success": True, "data": {"items": list(items), "total": total, "page": page, "page_size": page_size}}
