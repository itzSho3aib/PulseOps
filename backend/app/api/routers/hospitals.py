import uuid
from typing import Optional

from fastapi import APIRouter, Depends, Query

from app.api import deps
from app.auth.dependencies import Actor, require_permissions
from app.core.exceptions import PermissionDeniedError
from app.core.responses import ok
from app.models.enums import RoleEnum
from app.schemas.hospitals import HospitalCreate, HospitalUpdate
from app.services import hospitals as hospitals_service

router = APIRouter(prefix="/hospitals", tags=["hospitals"])


@router.get("")
def list_hospitals(search: Optional[str] = None, city: Optional[str] = None,
                   page: int = Query(1, ge=1), page_size: int = Query(20, ge=1, le=100),
                   db=Depends(deps.db_session)):
    return ok(hospitals_service.list_hospitals(db, search, city, page, page_size))


@router.get("/{hospital_id}")
def get_hospital(hospital_id: uuid.UUID, db=Depends(deps.db_session)):
    return ok(hospitals_service.get_hospital(db, hospital_id))


@router.post("", status_code=201)
def create_hospital(payload: HospitalCreate,
                    actor: Actor = Depends(require_permissions("hospitals:manage")),
                    db=Depends(deps.db_session)):
    return ok(hospitals_service.create_hospital(db, payload.model_dump(), actor))


@router.put("/{hospital_id}")
def update_hospital(hospital_id: uuid.UUID, payload: HospitalUpdate,
                    actor: Actor = Depends(require_permissions("settings:manage", "hospitals:manage")),
                    db=Depends(deps.db_session)):
    # HOSPITAL_ADMIN may only update their own hospital
    if actor.hospital_role == RoleEnum.HOSPITAL_ADMIN.value and actor.hospital_id != hospital_id:
        raise PermissionDeniedError("You can only update your own hospital.")
    data = {k: v for k, v in payload.model_dump().items() if v is not None or k == "settings"}
    return ok(hospitals_service.update_hospital(db, hospital_id, data, actor))


@router.delete("/{hospital_id}")
def deactivate_hospital(hospital_id: uuid.UUID,
                        actor: Actor = Depends(require_permissions("hospitals:manage")),
                        db=Depends(deps.db_session)):
    hospitals_service.deactivate_hospital(db, hospital_id, actor)
    return ok({"deactivated": True})
