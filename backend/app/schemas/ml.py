from datetime import date, datetime
from typing import List, Optional

from pydantic import BaseModel, Field


class NoShowFactor(BaseModel):
    feature: str
    description: str
    direction: str  # increases / decreases risk
    impact: float


class NoShowPrediction(BaseModel):
    model_config = {"protected_namespaces": ()}
    appointment_id: str
    probability: float
    factors: List[NoShowFactor] = []
    model_version: str
    disclaimer: str = (
        "This is an operational estimate computed from historical patterns. "
        "It is not a medical assessment."
    )


class DemandHour(BaseModel):
    hour: int
    expected_patients: float


class DemandDay(BaseModel):
    date: date
    hours: List[DemandHour] = []


class DemandForecast(BaseModel):
    department_id: Optional[str] = None
    department_name: Optional[str] = None
    forecast: List[DemandDay] = []
    method: str = "weekday-hour seasonal profile over historical appointments"


class TrainRequest(BaseModel):
    model: str = Field("no_show", pattern="^(no_show)$")


class ModelStatus(BaseModel):
    name: str
    trained_at: Optional[datetime] = None
    version: Optional[str] = None
    metrics: Optional[dict] = None
    trained_on_rows: Optional[int] = None
