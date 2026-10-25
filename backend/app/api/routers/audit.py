from datetime import date as date_type
from types import SimpleNamespace
from typing import Optional

from fastapi import APIRouter, Depends, Query

from app.api import deps
from app.auth.dependencies import Actor, require_permissions
from app.core.responses import ok
from app.services.serializers import ai_audit_log_out, audit_log_out

router = APIRouter(prefix="/audit", tags=["audit"])


def _as_obj(row: dict) -> SimpleNamespace:
    """Raw SQL rows come back as dicts; serializers use attribute access."""
    return SimpleNamespace(**row)


@router.get("/logs")
def list_audit_logs(
    action: Optional[str] = None, user_id: Optional[str] = None,
    date_from: Optional[date_type] = None, date_to: Optional[date_type] = None,
    page: int = Query(1, ge=1), page_size: int = Query(20, ge=1, le=100),
    db=Depends(deps.db_session),
    actor: Actor = Depends(require_permissions("audit:read")),
):
    from sqlalchemy import text as sql_text
    conditions = ["1=1"]
    params: dict = {"limit": page_size, "offset": (page - 1) * page_size}
    if actor.is_system_admin:
        pass
    else:
        conditions.append("l.hospital_id = :hospital_id")
        params["hospital_id"] = str(actor.require_hospital())
    if action:
        conditions.append("l.action = :action")
        params["action"] = action
    if user_id:
        conditions.append("l.user_id = CAST(:user_id AS uuid)")
        params["user_id"] = user_id
    if date_from:
        conditions.append("l.created_at >= :date_from")
        params["date_from"] = f"{date_from} 00:00:00"
    if date_to:
        conditions.append("l.created_at < :date_to")
        params["date_to"] = f"{date_to} 23:59:59"

    where = " AND ".join(conditions)
    total = db.execute(sql_text(f"SELECT COUNT(*) FROM audit_logs l WHERE {where}"), params).scalar()
    rows = db.execute(sql_text(f"""
        SELECT l.*, u.email AS user_email FROM audit_logs l
        LEFT JOIN users u ON u.id = l.user_id
        WHERE {where}
        ORDER BY l.created_at DESC
        LIMIT :limit OFFSET :offset
    """), params).mappings().all()
    return ok({"items": [audit_log_out(_as_obj(dict(r)), user_email=r.get("user_email")) for r in rows],
               "total": total, "page": page, "page_size": page_size})


@router.get("/ai")
def list_ai_audit_logs(
    user_id: Optional[str] = None, tool: Optional[str] = None,
    status: Optional[str] = None, date_from: Optional[date_type] = None,
    date_to: Optional[date_type] = None,
    page: int = Query(1, ge=1), page_size: int = Query(20, ge=1, le=100),
    db=Depends(deps.db_session),
    actor: Actor = Depends(require_permissions("ai:audit:read")),
):
    from sqlalchemy import text as sql_text
    conditions = ["1=1"]
    params: dict = {"limit": page_size, "offset": (page - 1) * page_size}
    if actor.is_system_admin:
        pass
    else:
        conditions.append("l.hospital_id = :hospital_id")
        params["hospital_id"] = str(actor.require_hospital())
    if user_id:
        conditions.append("l.user_id = CAST(:user_id AS uuid)")
        params["user_id"] = user_id
    if tool:
        conditions.append("l.tool_requested = :tool")
        params["tool"] = tool
    if status:
        conditions.append("l.execution_status LIKE :status")
        params["status"] = f"%{status}%"
    if date_from:
        conditions.append("l.created_at >= :date_from")
        params["date_from"] = f"{date_from} 00:00:00"
    if date_to:
        conditions.append("l.created_at < :date_to")
        params["date_to"] = f"{date_to} 23:59:59"

    where = " AND ".join(conditions)
    total = db.execute(sql_text(f"SELECT COUNT(*) FROM ai_audit_logs l WHERE {where}"), params).scalar()
    rows = db.execute(sql_text(f"""
        SELECT l.*, u.email AS user_email FROM ai_audit_logs l
        LEFT JOIN users u ON u.id = l.user_id
        WHERE {where}
        ORDER BY l.created_at DESC
        LIMIT :limit OFFSET :offset
    """), params).mappings().all()
    return ok({"items": [ai_audit_log_out(_as_obj(dict(r)), user_email=r.get("user_email")) for r in rows],
               "total": total, "page": page, "page_size": page_size})
