import uuid
from datetime import date as date_type
from typing import Optional

from fastapi import APIRouter, Depends, Query

from app.api import deps
from app.auth.dependencies import Actor, get_current_actor
from app.core.responses import ok
from app.schemas.appointments import (
    AppointmentCreate, BulkCancelRequest, CancelRequest, CheckInRequest, RescheduleRequest,
)
from app.services import appointment_service, queue_service

router = APIRouter(prefix="/appointments", tags=["appointments"])


@router.get("")
def list_appointments(
    status: Optional[str] = None,
    date: Optional[date_type] = None,
    date_from: Optional[date_type] = None,
    date_to: Optional[date_type] = None,
    patient_id: Optional[str] = None,
    doctor_id: Optional[str] = None,
    department_id: Optional[str] = None,
    mine: bool = False,
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=100),
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    return ok(appointment_service.list_appointments(
        db, actor, status=status, day=date, date_from=date_from, date_to=date_to,
        patient_id=patient_id, doctor_id=doctor_id, department_id=department_id,
        mine=mine, page=page, page_size=page_size,
    ))


@router.post("", status_code=201)
def create_appointment(payload: AppointmentCreate, db=Depends(deps.db_session),
                       actor: Actor = Depends(get_current_actor)):
    from datetime import time as time_type
    data = payload.model_dump()
    result = appointment_service.create_appointment(
        db, actor, {
            "doctor_id": data["doctor_id"],
            "date": data["date"],
            "start_time": data["start_time"],
            "patient_id": data.get("patient_id"),
            "doctor_name": data.get("doctor_name"),
            "department_name": data.get("department_name"),
            "payment_method": data.get("payment_method"),
        },
        source_hint=data.get("booking_source"),
    )
    return ok(result)


@router.post("/bulk-cancel")
def bulk_cancel_appointments(
    payload: BulkCancelRequest,
    db=Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    return ok(appointment_service.bulk_cancel_appointments(
        db, actor,
        appointment_ids=payload.appointment_ids,
        all_mine=payload.all_mine,
        reason=payload.reason,
        refund_to=payload.refund_to,
    ))


@router.get("/{appointment_id}")
def get_appointment(appointment_id: uuid.UUID, db=Depends(deps.db_session),
                    actor: Actor = Depends(get_current_actor)):
    return ok(appointment_service.get_appointment(db, actor, appointment_id))


@router.post("/{appointment_id}/confirm")
def confirm_appointment(appointment_id: uuid.UUID, db=Depends(deps.db_session),
                        actor: Actor = Depends(get_current_actor)):
    return ok(appointment_service.confirm_appointment(db, actor, appointment_id))


@router.post("/{appointment_id}/cancel")
def cancel_appointment(appointment_id: uuid.UUID, payload: Optional[CancelRequest] = None,
                       db=Depends(deps.db_session), actor: Actor = Depends(get_current_actor)):
    reason = payload.reason if payload else "Patient cancellation"
    refund_to = payload.refund_to if payload else None
    return ok(appointment_service.cancel_appointment(
        db, actor, appointment_id, reason, refund_to=refund_to
    ))


@router.post("/{appointment_id}/reschedule")
def reschedule_appointment(appointment_id: uuid.UUID, payload: RescheduleRequest,
                           db=Depends(deps.db_session), actor: Actor = Depends(get_current_actor)):
    return ok(appointment_service.reschedule_appointment(
        db, actor, appointment_id, payload.date, payload.start_time))


@router.post("/{appointment_id}/check-in")
def check_in(appointment_id: uuid.UUID, payload: CheckInRequest,
             db=Depends(deps.db_session), actor: Actor = Depends(get_current_actor)):
    return ok(queue_service.check_in(db, actor, appointment_id, force=payload.force))


@router.post("/{appointment_id}/no-show")
def mark_no_show(appointment_id: uuid.UUID, db=Depends(deps.db_session),
                 actor: Actor = Depends(get_current_actor)):
    return ok(appointment_service.mark_no_show(db, actor, appointment_id))


@router.post("/{appointment_id}/start")
def start_consultation(appointment_id: uuid.UUID, db=Depends(deps.db_session),
                       actor: Actor = Depends(get_current_actor)):
    return ok(appointment_service.start_consultation(db, actor, appointment_id))


@router.post("/{appointment_id}/complete")
def complete_consultation(appointment_id: uuid.UUID, db=Depends(deps.db_session),
                          actor: Actor = Depends(get_current_actor)):
    return ok(appointment_service.complete_consultation(db, actor, appointment_id))
