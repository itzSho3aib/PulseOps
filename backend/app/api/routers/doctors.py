import uuid

from fastapi import APIRouter, Depends, Query

from app.api import deps
from app.auth.dependencies import Actor, require_permissions
from app.core.exceptions import PermissionDeniedError
from app.core.responses import ok
from app.models.enums import RoleEnum
from app.schemas.catalog import (
    AvailableSlotsOut, BreakCreate, DoctorCreate, DoctorUpdate, ScheduleCreate,
    ScheduleUpdate, TimeOffCreate,
)
from app.services import doctors_service, schedule_service

router = APIRouter(tags=["doctors-schedules"])


def _require_own_hospital(actor: Actor, hospital_id: uuid.UUID) -> None:
    if actor.is_system_admin:
        return
    if actor.hospital_id != hospital_id:
        raise PermissionDeniedError("You can only manage your own hospital.")


def _doctor_hospital_guard(db, actor: Actor, doctor_id: uuid.UUID) -> None:
    doctor = doctors_service.get_doctor_entity(db, doctor_id)
    _require_own_hospital(actor, doctor.hospital_id)
    return None


@router.post("/doctors", status_code=201)
def create_doctor(payload: DoctorCreate,
                  actor: Actor = Depends(require_permissions("doctors:manage")),
                  db=Depends(deps.db_session)):
    _require_own_hospital(actor, uuid.UUID(payload.hospital_id))
    return ok(doctors_service.create_doctor(db, payload.model_dump(), actor))


@router.put("/doctors/{doctor_id}")
def update_doctor(doctor_id: uuid.UUID, payload: DoctorUpdate,
                  actor: Actor = Depends(require_permissions("doctors:manage")),
                  db=Depends(deps.db_session)):
    _doctor_hospital_guard(db, actor, doctor_id)
    data = {k: v for k, v in payload.model_dump().items() if v is not None}
    return ok(doctors_service.update_doctor(db, doctor_id, data, actor))


@router.delete("/doctors/{doctor_id}")
def delete_doctor(doctor_id: uuid.UUID,
                  actor: Actor = Depends(require_permissions("doctors:manage")),
                  db=Depends(deps.db_session)):
    _doctor_hospital_guard(db, actor, doctor_id)
    doctors_service.soft_delete_doctor(db, doctor_id, actor)
    return ok({"deleted": True})


# ---------- Schedules ----------

@router.get("/schedules")
def list_schedules(doctor_id: uuid.UUID, db=Depends(deps.db_session),
                   actor: Actor = Depends(require_permissions("schedules:read"))):
    return ok(schedule_service.list_schedules(db, doctor_id))


@router.post("/schedules", status_code=201)
def create_schedule(payload: ScheduleCreate,
                    actor: Actor = Depends(require_permissions("schedules:manage")),
                    db=Depends(deps.db_session)):
    _doctor_hospital_guard(db, actor, uuid.UUID(payload.doctor_id))
    return ok(schedule_service.create_schedule(db, payload.model_dump(), actor))


@router.put("/schedules/{schedule_id}")
def update_schedule(schedule_id: uuid.UUID, payload: ScheduleUpdate,
                    actor: Actor = Depends(require_permissions("schedules:manage")),
                    db=Depends(deps.db_session)):
    schedule = schedule_service.update_schedule(db, schedule_id, payload.model_dump(exclude_none=True), actor)
    return ok(schedule)


@router.delete("/schedules/{schedule_id}")
def delete_schedule(schedule_id: uuid.UUID,
                    actor: Actor = Depends(require_permissions("schedules:manage")),
                    db=Depends(deps.db_session)):
    schedule_service.delete_schedule(db, schedule_id, actor)
    return ok({"deleted": True})


@router.post("/schedules/{schedule_id}/breaks", status_code=201)
def create_break(schedule_id: uuid.UUID, payload: BreakCreate,
                 actor: Actor = Depends(require_permissions("schedules:manage")),
                 db=Depends(deps.db_session)):
    return ok(schedule_service.create_break(db, schedule_id, payload.model_dump(), actor))


@router.delete("/schedules/{schedule_id}/breaks/{break_id}")
def delete_break(schedule_id: uuid.UUID, break_id: uuid.UUID,
                 actor: Actor = Depends(require_permissions("schedules:manage")),
                 db=Depends(deps.db_session)):
    schedule_service.delete_break(db, schedule_id, break_id, actor)
    return ok({"deleted": True})


# ---------- Availability ----------

@router.get("/doctors/{doctor_id}/available-slots")
def available_slots(doctor_id: uuid.UUID, date: str = Query(..., pattern=r"^\d{4}-\d{2}-\d{2}$"),
                    db=Depends(deps.db_session), actor: Actor = Depends(require_permissions("schedules:read"))):
    from datetime import date as date_type
    return ok(schedule_service.available_slots(db, doctor_id, date_type.fromisoformat(date)))


# ---------- Time off ----------

@router.get("/doctors/{doctor_id}/time-off")
def list_time_off(doctor_id: uuid.UUID, db=Depends(deps.db_session),
                  actor: Actor = Depends(require_permissions("schedules:read"))):
    return ok(schedule_service.list_time_off(db, doctor_id))


@router.post("/doctors/{doctor_id}/time-off", status_code=201)
def add_time_off(doctor_id: uuid.UUID, payload: TimeOffCreate,
                 actor: Actor = Depends(require_permissions("schedules:manage")),
                 db=Depends(deps.db_session)):
    _doctor_hospital_guard(db, actor, doctor_id)
    return ok(schedule_service.add_time_off(db, doctor_id, payload.model_dump(), actor))
