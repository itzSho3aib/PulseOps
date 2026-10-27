from datetime import datetime
from typing import List, Optional
from uuid import UUID

from pydantic import BaseModel, ConfigDict, EmailStr, Field

from app.models.enums import RoleEnum


class RegisterRequest(BaseModel):
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)
    full_name: str = Field(min_length=2, max_length=200)
    phone: Optional[str] = Field(None, max_length=30)
    date_of_birth: Optional[datetime] = None
    gender: Optional[str] = Field(None, max_length=20)


class LoginRequest(BaseModel):
    email: EmailStr
    password: str
    hospital_id: Optional[str] = None


class RefreshRequest(BaseModel):
    refresh_token: str


class LogoutRequest(BaseModel):
    refresh_token: Optional[str] = None


class ForgotPasswordRequest(BaseModel):
    identifier: Optional[str] = None
    email: Optional[str] = None
    phone: Optional[str] = None

    @property
    def target(self) -> str:
        return (self.identifier or self.email or self.phone or "").strip()


class ResetPasswordRequest(BaseModel):
    identifier: Optional[str] = None
    email: Optional[str] = None
    phone: Optional[str] = None
    token: str = Field(min_length=4, max_length=128)
    new_password: str = Field(min_length=8, max_length=128)

    @property
    def target(self) -> str:
        return (self.identifier or self.email or self.phone or "").strip()


class VerifyEmailRequest(BaseModel):
    identifier: Optional[str] = None
    email: Optional[str] = None
    phone: Optional[str] = None
    code: str = Field(min_length=4, max_length=64)

    @property
    def target(self) -> str:
        return (self.identifier or self.email or self.phone or "").strip()


class ResendVerificationRequest(BaseModel):
    identifier: Optional[str] = None
    email: Optional[str] = None
    phone: Optional[str] = None
    channel: Optional[str] = "both"

    @property
    def target(self) -> str:
        return (self.identifier or self.email or self.phone or "").strip()


class VerifyPhoneRequest(BaseModel):
    identifier: Optional[str] = None
    email: Optional[str] = None
    phone: Optional[str] = None
    code: str = Field(min_length=4, max_length=64)

    @property
    def target(self) -> str:
        return (self.identifier or self.phone or self.email or "").strip()


class ResendPhoneVerificationRequest(BaseModel):
    identifier: Optional[str] = None
    email: Optional[str] = None
    phone: Optional[str] = None

    @property
    def target(self) -> str:
        return (self.identifier or self.phone or self.email or "").strip()


class SwitchHospitalRequest(BaseModel):
    hospital_id: str


class UpdateProfileRequest(BaseModel):
    name: Optional[str] = None
    full_name: Optional[str] = None
    phone: Optional[str] = None
    email: Optional[str] = None
    emergency_contact: Optional[str] = None
    emergency_contact_phone: Optional[str] = None
    blood_type: Optional[str] = None

class UserOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: UUID
    email: EmailStr
    full_name: str
    phone: Optional[str] = None
    is_active: bool
    gender: Optional[str] = None


class HospitalBrief(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: UUID
    name: str
    code: str
    city: Optional[str] = None


class TokensOut(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_in: int


class LoginResponse(BaseModel):
    user: UserOut
    active_hospital: Optional[HospitalBrief] = None
    hospitals: List[HospitalBrief] = []
    roles: List[RoleEnum] = []
    tokens: TokensOut
    managed_department_id: Optional[str] = None


class MeResponse(BaseModel):
    user: UserOut
    roles: List[str] = []
    permissions: List[str] = []
    active_hospital: Optional[HospitalBrief] = None
    doctor_profile: Optional[dict] = None
    hospitals: List[HospitalBrief] = []
    patient_profile: Optional[dict] = None
    managed_department_id: Optional[str] = None
