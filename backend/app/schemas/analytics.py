from datetime import date
from typing import List, Optional

from pydantic import BaseModel


class OverviewKPIs(BaseModel):
    date: date
    total_appointments: int = 0
    by_status: dict = {}
    active_queue_entries: int = 0
    avg_wait_minutes_today: Optional[float] = None
    no_show_rate_30d: Optional[float] = None
    upcoming_7d: int = 0
    per_department: List[dict] = []


class LoadPoint(BaseModel):
    date: date
    department_id: str
    department_name: str
    count: int


class WaitingTimeRow(BaseModel):
    department_id: str
    department_name: str
    avg_wait_minutes: Optional[float] = None
    avg_delay_minutes: Optional[float] = None
    avg_consultation_minutes: Optional[float] = None
    no_show_rate: Optional[float] = None
    appointments: int = 0


class UtilizationRow(BaseModel):
    doctor_id: str
    doctor_name: str
    department_name: str
    booked_slots: int = 0
    capacity_slots: int = 0
    utilization: Optional[float] = None


class Bottleneck(BaseModel):
    department_id: str
    department_name: str
    metrics: dict
    findings: List[str]


class BottleneckReport(BaseModel):
    generated_at: str
    window_days: int
    bottlenecks: List[Bottleneck] = []
    all_departments: List[WaitingTimeRow] = []
