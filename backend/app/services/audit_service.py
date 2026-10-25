import logging
from typing import Optional

from sqlalchemy.orm import Session

from app.models.audit import AuditLog

logger = logging.getLogger("pulseops.audit")


def record_audit(
    db: Session,
    user_id=None,
    hospital_id=None,
    action: str = "",
    resource_type: Optional[str] = None,
    resource_id: Optional[str] = None,
    ip_address: Optional[str] = None,
    details: Optional[dict] = None,
    commit: bool = False,
) -> AuditLog:
    log = AuditLog(
        user_id=user_id,
        hospital_id=hospital_id,
        action=action,
        resource_type=resource_type,
        resource_id=str(resource_id) if resource_id else None,
        ip_address=ip_address,
        details=details,
    )
    db.add(log)
    if commit:
        db.commit()
    return log
