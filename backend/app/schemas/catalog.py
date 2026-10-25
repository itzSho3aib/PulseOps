from datetime import date, time
from typing import List, Optional

from pydantic import BaseModel, Field

from app.models.enums import TimeOffType


# ---- Departments ----

class DepartmentCreate(BaseModel):
    hospital_id: str
    name: str = Field(min_length=2, max_length=150)
    code: str = Field(min_length=2, max_length=30)
    description: Optional[str] = None
    location: Optional[str] = None


class DepartmentUpdate(BaseModel):
    name: Optional[str] = None
    description: Optional[str] = None
    location: Optional[str] = None
    is_active: Optional[bool] = None


class DepartmentOut(BaseModel):
    id: str
    hospital_id: str
    name: str
    code: str
    description: Optional[str] = None
    location: Optional[str] = None
    is_active: bool = True


# ---- Clinics ----

class ClinicCreate(BaseModel):
    hospital_id: str
    department_id: str
    name: str = Field(min_length=2, max_length=150)
    room_number: Optional[str] = None
    capacity: Optional[int] = Field(None, ge=1, le=200)


class ClinicUpdate(BaseModel):
    name: Optional[str] = None
    room_number: Optional[str] = None
    capacity: Optional[int] = Field(None, ge=1, le=200)
    is_active: Optional[bool] = None


class ClinicOut(BaseModel):
    id: str
    hospital_id: str
    department_id: str
    name: str
    room_number: Optional[str] = None
    capacity: Optional[int] = None
    is_active: bool = True
    department: Optional[dict] = None


# ---- Doctors ----

class DoctorUserPart(BaseModel):
    email: str
    password: str = Field(min_length=8, max_length=128)
    full_name: str
    phone: Optional[str] = None


class DoctorCreate(BaseModel):
    hospital_id: str
    department_id: str
    user: DoctorUserPart
    title: str = "Specialist"
    license_number: str = Field(min_length=3, max_length=80)
    consultation_minutes: int = Field(20, ge=5, le=120)
    bio: Optional[str] = None


class DoctorUpdate(BaseModel):
    title: Optional[str] = None
    consultation_minutes: Optional[int] = Field(None, ge=5, le=120)
    bio: Optional[str] = None
    is_active: Optional[bool] = None
    department_id: Optional[str] = None


class DoctorOut(BaseModel):
    id: str
    hospital_id: str
    department: Optional[dict] = None
    name: str
    title: str
    license_number: str
    consultation_minutes: int
    bio: Optional[str] = None
    is_active: bool = True
    next_availability: Optional[List[dict]] = None


# ---- Schedules ----

class ScheduleCreate(BaseModel):
    doctor_id: str
    clinic_id: Optional[str] = None
    weekday: Optional[int] = Field(None, ge=0, le=6, description="0=Monday")
    specific_date: Optional[date] = None
    start_time: time
    end_time: time
    slot_minutes: int = Field(20, ge=5, le=120)
    max_daily_appointments: Optional[int] = Field(None, ge=1, le=100)


class ScheduleUpdate(BaseModel):
    clinic_id: Optional[str] = None
    start_time: Optional[time] = None
    end_time: Optional[time] = None
    slot_minutes: Optional[int] = Field(None, ge=5, le=120)
    max_daily_appointments: Optional[int] = Field(None, ge=1, le=100)
    is_active: Optional[bool] = None


class BreakCreate(BaseModel):
    start_time: time
    end_time: time
    reason: Optional[str] = None


class BreakOut(BaseModel):
    id: str
    schedule_id: str
    start_time: time
    end_time: time
    reason: Optional[str] = None


class ScheduleOut(BaseModel):
    id: str
    doctor_id: str
    clinic_id: Optional[str] = None
    weekday: Optional[int] = None
    specific_date: Optional[date] = None
    start_time: time
    end_time: time
    slot_minutes: int
    max_daily_appointments: Optional[int] = None
    is_active: bool
    breaks: List[BreakOut] = []


class TimeOffCreate(BaseModel):
    date_from: date
    date_to: date
    type: TimeOffType = TimeOffType.VACATION
    reason: Optional[str] = None


class TimeOffOut(BaseModel):
    id: str
    doctor_id: str
    date_from: date
    date_to: date
    type: str
    reason: Optional[str] = None


class SlotOut(BaseModel):
    start: str
    end: str
    available: bool


class AvailableSlotsOut(BaseModel):
    doctor_id: str
    date: date
    slots: List[SlotOut] = []
