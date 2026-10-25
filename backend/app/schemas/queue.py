from datetime import date
from typing import Optional

from pydantic import BaseModel, Field


class WalkInPatient(BaseModel):
    full_name: str = Field(min_length=2, max_length=200)
    phone: str = Field(min_length=5, max_length=30)
    date_of_birth: Optional[str] = None
    gender: Optional[str] = None


class WalkInRequest(BaseModel):
    department_id: str
    doctor_id: Optional[str] = None
    patient: Optional[WalkInPatient] = None
    patient_id: Optional[str] = None


class QueueEntryOut(BaseModel):
    id: str
    ticket_number: int
    position: int
    status: str
    entry_type: str
    patient: Optional[dict] = None
    appointment_id: Optional[str] = None
    arrival_time: str
    called_time: Optional[str] = None
    service_start: Optional[str] = None
    service_end: Optional[str] = None
    estimated_wait_minutes: Optional[int] = None
    people_ahead: Optional[int] = None
    avg_service_minutes: Optional[int] = None
    doctor: Optional[dict] = None
    department: Optional[dict] = None
    date: Optional[str] = None

    # Dedicated fields separating appointment time, remaining countdown, and actual wait
    appointment_date: Optional[str] = None
    appointment_time: Optional[str] = None
    appointment_end_time: Optional[str] = None
    time_until_appointment_minutes: Optional[int] = None
    is_future_appointment: bool = False
    queue_ahead_wait_minutes: Optional[int] = None
    doctor_delay_minutes: int = 0
    queue_state_label: str = "WAITING"
    can_enter_now: bool = False
    estimated_wait_status: str = "ESTIMATED"
    wait_explanation: Optional[str] = None
    waiting_elapsed_minutes: Optional[int] = 0


class QueueOut(BaseModel):
    id: str
    department: Optional[dict] = None
    date: date
    status: str
    entries: list[QueueEntryOut] = []
