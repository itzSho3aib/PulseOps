import uuid
from datetime import date, time
from typing import List, Optional

from sqlalchemy import Boolean, CheckConstraint, Date, ForeignKey, Integer, String, Time, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database.base import Base, TimestampMixin, UUIDMixin


class DoctorSchedule(UUIDMixin, TimestampMixin, Base):
    """Weekly recurring schedule (weekday set) or one-off extra session (specific_date set).
    Used both by admins and by the approved-recommendation executor to add capacity."""

    __tablename__ = "doctor_schedules"
    __table_args__ = (
        UniqueConstraint("doctor_id", "weekday", "start_time", name="uq_doctor_schedules_slot"),
        CheckConstraint("weekday IS NOT NULL OR specific_date IS NOT NULL", name="weekday_or_date"),
        CheckConstraint("start_time < end_time", name="time_order"),
    )

    doctor_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("doctors.id", ondelete="CASCADE"), nullable=False, index=True)
    clinic_id: Mapped[Optional[uuid.UUID]] = mapped_column(ForeignKey("clinics.id", ondelete="SET NULL"))
    weekday: Mapped[Optional[int]] = mapped_column(Integer)  # 0=Monday .. 6=Sunday; NULL for specific_date rows
    specific_date: Mapped[Optional[date]] = mapped_column(Date)  # one-off extra session
    start_time: Mapped[time] = mapped_column(Time, nullable=False)
    end_time: Mapped[time] = mapped_column(Time, nullable=False)
    slot_minutes: Mapped[int] = mapped_column(Integer, default=20, nullable=False)
    max_daily_appointments: Mapped[Optional[int]] = mapped_column(Integer)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)

    doctor: Mapped["Doctor"] = relationship(back_populates="schedules")  # type: ignore[name-defined]
    breaks: Mapped[List["ScheduleBreak"]] = relationship(back_populates="schedule", cascade="all, delete-orphan")


class ScheduleBreak(UUIDMixin, Base):
    __tablename__ = "schedule_breaks"

    schedule_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("doctor_schedules.id", ondelete="CASCADE"), nullable=False, index=True)
    start_time: Mapped[time] = mapped_column(Time, nullable=False)
    end_time: Mapped[time] = mapped_column(Time, nullable=False)
    reason: Mapped[Optional[str]] = mapped_column(String(200))

    schedule: Mapped[DoctorSchedule] = relationship(back_populates="breaks")


class DoctorTimeOff(UUIDMixin, Base):
    """Vacations and blocked date ranges that suppress slot generation entirely."""
    __tablename__ = "doctor_time_off"

    doctor_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("doctors.id", ondelete="CASCADE"), nullable=False, index=True)
    date_from: Mapped[date] = mapped_column(Date, nullable=False)
    date_to: Mapped[date] = mapped_column(Date, nullable=False)
    type: Mapped[str] = mapped_column(String(20), default="VACATION", nullable=False)
    reason: Mapped[Optional[str]] = mapped_column(String(200))
