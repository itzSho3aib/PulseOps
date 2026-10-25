"""Patient identity barcode endpoints.

Barcode values are identifiers only. Every staff lookup is hospital-scoped and
permission-checked; scanning never grants access to records or bypasses normal
appointment check-in policy.
"""

from datetime import date
from typing import Optional

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.api import deps
from app.auth.dependencies import Actor, get_current_actor
from app.core.clock import local_today
from app.core.exceptions import NotFoundError, PermissionDeniedError, ValidationError
from app.core.responses import ok
from app.models.appointments import Appointment
from app.models.enums import AppointmentStatus
from app.models.people import Patient, generate_patient_identifier
from app.schemas.patients import BarcodeCheckInRequest, BarcodeLookupRequest
from app.services import audit_service, queue_service
from app.services.serializers import appointment_out

router = APIRouter(prefix="/patients", tags=["patients"])


def _patient_for_actor(db: Session, actor: Actor) -> Patient:
    patient = db.query(Patient).filter(Patient.user_id == actor.user_id).first()
    if patient is None:
        patient = Patient(user_id=actor.user_id, patient_identifier=generate_patient_identifier())
        db.add(patient)
        db.commit()
        db.refresh(patient)
    elif not patient.patient_identifier:
        patient.patient_identifier = generate_patient_identifier()
        db.commit()
        db.refresh(patient)
    return patient



def _today_for_hospital(db: Session, hospital_id) -> date:
    hospital = queue_service._hospital(db, hospital_id)
    return local_today(hospital)


def _barcode_patient_and_appointments(
    db: Session, actor: Actor, barcode: str
) -> tuple[Patient, list[Appointment]]:
    hospital_id = actor.require_hospital()
    today = _today_for_hospital(db, hospital_id)
    appointments = (
        db.query(Appointment)
        .join(Patient, Appointment.patient_id == Patient.id)
        .filter(
            Patient.patient_identifier == barcode,
            Appointment.hospital_id == hospital_id,
            Appointment.appointment_date == today,
        )
        .order_by(Appointment.start_time.asc())
        .all()
    )
    if not appointments:
        # Do not disclose whether this identifier belongs to a patient at a
        # different hospital, or whether it simply does not exist.
        raise NotFoundError("No appointment for this patient was found at the active hospital today.")
    return appointments[0].patient, appointments


def _checkin_preview(appointments: list[Appointment]) -> tuple[Optional[Appointment], str, bool]:
    eligible = next(
        (
            appointment
            for appointment in appointments
            if appointment.status in {AppointmentStatus.BOOKED.value, AppointmentStatus.CONFIRMED.value}
        ),
        None,
    )
    if eligible is not None:
        return eligible, "ELIGIBLE", True
    arrived = next((appointment for appointment in appointments if appointment.status == AppointmentStatus.ARRIVED.value), None)
    if arrived is not None:
        return arrived, "ALREADY_CHECKED_IN", False
    cancelled = next((appointment for appointment in appointments if appointment.status == AppointmentStatus.CANCELLED.value), None)
    if cancelled is not None:
        return cancelled, "CANCELLED", False
    return appointments[0], "NOT_ELIGIBLE", False


@router.get("/me/barcode")
def my_barcode(
    db: Session = Depends(deps.db_session), actor: Actor = Depends(get_current_actor)
):
    patient = _patient_for_actor(db, actor)
    return ok(
        {
            "patient_name": patient.user.full_name,
            "patient_identifier": patient.patient_identifier,
            "barcode_value": patient.patient_identifier,
            "symbology": "CODE128",
        }
    )


@router.post("/barcode/lookup")
def lookup_barcode(
    payload: BarcodeLookupRequest,
    db: Session = Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    actor.require("patients:read", "checkin:perform")
    patient, appointments = _barcode_patient_and_appointments(db, actor, payload.barcode)
    appointment, eligibility, can_check_in = _checkin_preview(appointments)
    audit_service.record_audit(
        db,
        user_id=actor.user_id,
        hospital_id=actor.require_hospital(),
        action="patient.barcode.lookup",
        resource_type="patient",
        resource_id=patient.id,
        details={"barcode_suffix": payload.barcode[-4:], "eligibility": eligibility},
        commit=True,
    )
    return ok(
        {
            "patient": {
                "name": patient.user.full_name,
                "patient_identifier": patient.patient_identifier,
            },
            "appointment": appointment_out(appointment, include_patient=False),
            "eligibility": eligibility,
            "can_check_in": can_check_in,
        }
    )


@router.post("/barcode/check-in")
def barcode_check_in(
    payload: BarcodeCheckInRequest,
    db: Session = Depends(deps.db_session),
    actor: Actor = Depends(get_current_actor),
):
    actor.require("patients:read", "checkin:perform")
    hospital_id = actor.require_hospital()
    appointment = db.get(Appointment, payload.appointment_id)
    if appointment is None or appointment.hospital_id != hospital_id:
        raise NotFoundError("Eligible appointment not found for scanned patient.")
    patient = db.get(Patient, appointment.patient_id)
    if patient is None or patient.patient_identifier != payload.barcode:
        raise ValidationError("The scanned patient does not match this appointment.")

    audit_service.record_audit(
        db,
        user_id=actor.user_id,
        hospital_id=hospital_id,
        action="patient.barcode.check_in",
        resource_type="appointment",
        resource_id=appointment.id,
        details={"barcode_suffix": payload.barcode[-4:], "force": payload.force},
    )
    # The shared service performs the authoritative status, date, duplicate
    # queue-entry, tenant, and force-window checks before committing.
    return ok(queue_service.check_in(db, actor, appointment.id, force=payload.force))
