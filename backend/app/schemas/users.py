from typing import Optional

from pydantic import BaseModel, ConfigDict, EmailStr, Field

from app.models.enums import RoleEnum


class StaffCreateRequest(BaseModel):
    email: EmailStr
    password: str = Field(min_length=8, max_length=128)
    full_name: str = Field(min_length=2, max_length=200)
    phone: Optional[str] = None
    role: RoleEnum
    department_id: Optional[str] = None


class StaffUpdateRequest(BaseModel):
    full_name: Optional[str] = None
    phone: Optional[str] = None
    is_active: Optional[bool] = None
    role: Optional[RoleEnum] = None
    department_id: Optional[str] = None


class StaffOut(BaseModel):
    id: str
    email: EmailStr
    full_name: str
    phone: Optional[str] = None
    is_active: bool
    role: Optional[RoleEnum] = None
    department_id: Optional[str] = None
    hospital_id: Optional[str] = None
