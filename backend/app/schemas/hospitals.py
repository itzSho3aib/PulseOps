from typing import List, Optional

from pydantic import BaseModel, ConfigDict, Field


class HospitalSettings(BaseModel):
    emergency_contact_phone: Optional[str] = None
    reminder_hours: int = 2
    checkin_window_minutes: int = 120
    walkin_enabled: bool = True


class HospitalCreate(BaseModel):
    name: str = Field(min_length=2, max_length=200)
    code: str = Field(min_length=3, max_length=20)
    address: Optional[str] = None
    city: Optional[str] = None
    country: Optional[str] = None
    phone: Optional[str] = None
    email: Optional[str] = None
    timezone: str = "UTC"
    settings: HospitalSettings = HospitalSettings()


class HospitalUpdate(BaseModel):
    name: Optional[str] = None
    address: Optional[str] = None
    city: Optional[str] = None
    country: Optional[str] = None
    phone: Optional[str] = None
    email: Optional[str] = None
    timezone: Optional[str] = None
    is_active: Optional[bool] = None
    settings: Optional[HospitalSettings] = None


class HospitalOut(BaseModel):
    id: str
    name: str
    code: str
    address: Optional[str] = None
    city: Optional[str] = None
    country: Optional[str] = None
    phone: Optional[str] = None
    email: Optional[str] = None
    timezone: str = "UTC"
    is_active: bool = True
    settings: dict = {}
    departments: Optional[List[dict]] = None
