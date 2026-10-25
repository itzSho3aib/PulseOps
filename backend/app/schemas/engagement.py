from typing import Optional

from pydantic import BaseModel, Field


class VitalsCreate(BaseModel):
    appointment_id: str
    systolic: Optional[int] = Field(default=None, ge=50, le=300)
    diastolic: Optional[int] = Field(default=None, ge=30, le=200)
    pulse: Optional[int] = Field(default=None, ge=20, le=250)
    temperature_c: Optional[int] = Field(default=None, ge=250, le=500)
    spo2: Optional[int] = Field(default=None, ge=50, le=100)
    weight_g: Optional[int] = Field(default=None, ge=0, le=400000)
    height_cm: Optional[int] = Field(default=None, ge=30, le=260)
    notes: Optional[str] = None
    location: Optional[str] = None


class RatingCreate(BaseModel):
    appointment_id: Optional[str] = None
    doctor_id: Optional[str] = None
    receptionist_user_id: Optional[str] = None
    doctor_stars: Optional[int] = Field(default=None, ge=1, le=5)
    receptionist_stars: Optional[int] = Field(default=None, ge=1, le=5)
    comment: Optional[str] = None


class ConsultationCreate(BaseModel):
    doctor_id: str
    appointment_id: Optional[str] = None
    payment_method: Optional[str] = None


class ConsultationMessageCreate(BaseModel):
    body: str = Field(min_length=1, max_length=4000)


class DoctorProfileUpdate(BaseModel):
    consultation_fee_cents: Optional[int] = Field(default=None, ge=0)
    chat_fee_cents: Optional[int] = Field(default=None, ge=0)
    chat_enabled: Optional[bool] = None
    currency: Optional[str] = None


class JourneyEventCreate(BaseModel):
    event_type: str
    location: Optional[str] = None
    note: Optional[str] = None


class RoleAssignmentCreate(BaseModel):
    user_id: str
    role: str
    hospital_id: Optional[str] = None
    department_id: Optional[str] = None
    license_number: Optional[str] = None
    consultation_fee_cents: Optional[int] = Field(default=None, ge=0)


class WalletTopUpCreate(BaseModel):
    user_id: Optional[str] = None
    amount_cents: int = Field(gt=0)
    description: Optional[str] = None


class AppointmentRefundRequest(BaseModel):
    reason: Optional[str] = Field(default=None, max_length=500)
    refund_to: Optional[str] = Field(default=None, max_length=32)


class PaymentCollectRequest(BaseModel):
    # CASH at the reception desk (default) or CARD if the desk has a terminal.
    method: str = "CASH"
