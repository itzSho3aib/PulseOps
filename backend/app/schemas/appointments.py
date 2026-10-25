import re
from datetime import date, time
from typing import List, Optional

from pydantic import BaseModel, Field, field_validator

from app.models.enums import AppointmentStatus, BookingSource


def _parse_flexible_time(v):
    if isinstance(v, time):
        return v
    if isinstance(v, str):
        clean = v.strip()
        m = re.match(r"(?:(AM|PM)\s*)?(\d{1,2}):(\d{2})(?::(\d{2}))?(?:\s*(AM|PM))?", clean, re.IGNORECASE)
        if m and (m.group(1) or m.group(5)):
            h = int(m.group(2))
            minute = int(m.group(3))
            mod = (m.group(1) or m.group(5)).upper()
            if mod == "PM" and h < 12:
                h += 12
            elif mod == "AM" and h == 12:
                h = 0
            return time(h, minute)
        parts = clean.split(":")
        if len(parts) >= 2:
            return time(int(parts[0]), int(parts[1]))
    return v


class AppointmentCreate(BaseModel):
    doctor_id: str
    date: date
    start_time: time
    patient_id: Optional[str] = None  # staff only; patients always book for themselves
    booking_source: Optional[BookingSource] = None
    doctor_name: Optional[str] = None
    department_name: Optional[str] = None
    # ONLINE = Stripe Checkout, RECEPTION = pay at the desk when the patient
    # enters the queue. Omitted values default to RECEPTION so older clients
    # never trigger an unexpected wallet debit.
    payment_method: Optional[str] = None

    @field_validator("start_time", mode="before")
    @classmethod
    def validate_start_time(cls, v):
        return _parse_flexible_time(v)

    @field_validator("payment_method", mode="before")
    @classmethod
    def validate_payment_method(cls, v):
        if v is None:
            return None
        clean = str(v).strip().upper().replace("-", "_")
        if clean in {"ONLINE", "STRIPE", "PAYMOB", "CARD", "CARD_ONLINE", "PAY_ONLINE"}:
            return "ONLINE"
        if clean in {"WALLET", "APP_WALLET"}:
            return "WALLET"
        if clean in {"RECEPTION", "CASH", "DESK", "PAY_AT_RECEPTION", "AT_RECEPTION"}:
            return "RECEPTION"
        return "RECEPTION"

    @field_validator("booking_source", mode="before")
    @classmethod
    def validate_booking_source(cls, v):
        if not v:
            return BookingSource.WEB
        if isinstance(v, str):
            clean = v.strip().upper()
            if clean in ("WALKIN", "WALK_IN", "RECEPTIONIST"):
                return BookingSource.RECEPTION
            if clean in BookingSource.__members__:
                return BookingSource[clean]
            return BookingSource.WEB
        return v


class CancelRequest(BaseModel):
    reason: Optional[str] = Field(None, max_length=500)
    refund_to: Optional[str] = Field(None, max_length=32)


class BulkCancelRequest(BaseModel):
    appointment_ids: Optional[List[str]] = None
    all_mine: bool = False
    reason: Optional[str] = Field(None, max_length=500)
    refund_to: Optional[str] = Field(None, max_length=32)


class RescheduleRequest(BaseModel):
    date: date
    start_time: time

    @field_validator("start_time", mode="before")
    @classmethod
    def validate_start_time(cls, v):
        return _parse_flexible_time(v)


class CheckInRequest(BaseModel):
    force: bool = False


class StatusHistoryOut(BaseModel):
    id: str
    from_status: Optional[str] = None
    to_status: str
    note: Optional[str] = None
    created_at: str


class AppointmentOut(BaseModel):
    id: str
    hospital_id: str
    hospital: Optional[dict] = None
    patient: Optional[dict] = None
    doctor: Optional[dict] = None
    department: Optional[dict] = None
    clinic: Optional[dict] = None
    date: date
    start_time: time
    end_time: time
    status: AppointmentStatus
    booking_source: BookingSource
    no_show: bool = False
    arrival_time: Optional[str] = None
    consultation_start: Optional[str] = None
    consultation_end: Optional[str] = None
    cancellation_reason: Optional[str] = None
    rescheduled_from_id: Optional[str] = None
    superseded_by_id: Optional[str] = None
    created_at: Optional[str] = None
    history: Optional[List[StatusHistoryOut]] = None
    no_show_probability: Optional[float] = None
