import uuid
from datetime import date as date_type
from typing import Optional

from fastapi import APIRouter, Depends, Query

from app.api import deps
from app.auth.dependencies import Actor, get_current_actor
from app.core.responses import ok
from app.schemas.queue import WalkInRequest
from app.services import queue_service

router = APIRouter(tags=["queue"])


@router.get("/queues")
def get_queue(department_id: Optional[uuid.UUID] = None, date: Optional[date_type] = None,
              db=Depends(deps.db_session), actor: Actor = Depends(get_current_actor)):
    if actor.hospital_role == "DEPARTMENT_MANAGER" and actor.managed_department_id:
        department_id = actor.managed_department_id
    if department_id is not None:
        q = queue_service.department_queue(db, actor, department_id, date)
        return ok([q] if q else [])
    return ok(queue_service.hospital_queues(db, actor, date))


@router.get("/queues/mine")
def my_queue(db=Depends(deps.db_session), actor: Actor = Depends(get_current_actor)):
    return ok(queue_service.my_queue_entry(db, actor))


@router.post("/queues/walk-in", status_code=201)
def walk_in(payload: WalkInRequest, db=Depends(deps.db_session),
            actor: Actor = Depends(get_current_actor)):
    return ok(queue_service.register_walk_in(db, actor, payload.model_dump()))


@router.post("/queues/call-next")
def call_next(department_id: Optional[uuid.UUID] = None, db=Depends(deps.db_session),
              actor: Actor = Depends(get_current_actor)):
    return ok(queue_service.call_next(db, actor, department_id))


@router.post("/queue-entries/{entry_id}/call")
def call_entry(entry_id: uuid.UUID, db=Depends(deps.db_session),
               actor: Actor = Depends(get_current_actor)):
    return ok(queue_service.call_entry(db, actor, entry_id))


@router.post("/queue-entries/{entry_id}/start")
def start_entry(entry_id: uuid.UUID, db=Depends(deps.db_session),
                actor: Actor = Depends(get_current_actor)):
    return ok(queue_service.start_entry(db, actor, entry_id))


@router.post("/queue-entries/{entry_id}/complete")
def complete_entry(entry_id: uuid.UUID, db=Depends(deps.db_session),
                   actor: Actor = Depends(get_current_actor)):
    return ok(queue_service.complete_entry(db, actor, entry_id))


@router.post("/queue-entries/{entry_id}/skip")
def skip_entry(entry_id: uuid.UUID, db=Depends(deps.db_session),
               actor: Actor = Depends(get_current_actor)):
    return ok(queue_service.skip_entry(db, actor, entry_id))
