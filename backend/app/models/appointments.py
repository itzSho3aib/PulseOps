import uuid
from datetime import date, datetime, time, timezone
from typing import Optional

from sqlalchemy import (
    Boolean, CheckConstraint, Date, DateTime, ForeignKey, Index,
    Integer, String, Text, Time,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database.base import Base, TimestampMixin, UUIDMixin


class Appointment(UUIDMixin, TimestampMixin, Base):
    __tablename__ = "appointments"
    __table_args__ = (
        CheckConstraint("start_time < end_time", name="time_order"),
        # A doctor can hold only one active appointment in a given slot. CANCELLED,
        # NO_SHOW and RESCHEDULED rows free the slot. Overlap across different start
        # times within a slot is additionally prevented by the booking service, which
        # serializes on the doctor row.
        Index(
            "uq_appointments_active_slot",
            "doctor_id", "appointment_date", "start_time",
            unique=True,
            postgresql_where="status NOT IN ('CANCELLED', 'NO_SHOW', 'RESCHEDULED')",
        ),
    )

    hospital_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("hospitals.id", ondelete="CASCADE"), nullable=False, index=True)
    patient_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("patients.id", ondelete="RESTRICT"), nullable=False, index=True)
    doctor_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("doctors.id", ondelete="RESTRICT"), nullable=False, index=True)
    department_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("departments.id", ondelete="RESTRICT"), nullable=False, index=True)
    clinic_id: Mapped[Optional[uuid.UUID]] = mapped_column(ForeignKey("clinics.id", ondelete="SET NULL"))

    appointment_date: Mapped[date] = mapped_column(Date, nullable=False, index=True)
    start_time: Mapped[time] = mapped_column(Time, nullable=False)
    end_time: Mapped[time] = mapped_column(Time, nullable=False)
    status: Mapped[str] = mapped_column(String(30), nullable=False, default="BOOKED", index=True)

    booking_source: Mapped[str] = mapped_column(String(20), nullable=False, default="WEB")
    created_by: Mapped[Optional[uuid.UUID]] = mapped_column(ForeignKey("users.id", ondelete="SET NULL"))

    cancellation_reason: Mapped[Optional[str]] = mapped_column(Text)
    rescheduled_from_id: Mapped[Optional[uuid.UUID]] = mapped_column(ForeignKey("appointments.id", ondelete="SET NULL"))
    superseded_by_id: Mapped[Optional[uuid.UUID]] = mapped_column(ForeignKey("appointments.id", ondelete="SET NULL"))

    no_show: Mapped[bool] = mapped_column(Boolean, default=False, nullable=False)
    arrival_time: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    consultation_start: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    consultation_end: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))

    patient: Mapped["Patient"] = relationship(lazy="joined")  # type: ignore[name-defined]
    doctor: Mapped["Doctor"] = relationship(lazy="joined")  # type: ignore[name-defined]

    history: Mapped[list["AppointmentStatusHistory"]] = relationship(  # type: ignore[name-defined]
        back_populates="appointment", cascade="all, delete-orphan"
    )
    payment: Mapped[Optional["AppointmentPayment"]] = relationship(  # type: ignore[name-defined]
        back_populates="appointment", uselist=False, lazy="selectin"
    )


class AppointmentStatusHistory(UUIDMixin, Base):
    __tablename__ = "appointment_status_history"

    appointment_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("appointments.id", ondelete="CASCADE"), nullable=False, index=True)
    from_status: Mapped[Optional[str]] = mapped_column(String(30))
    to_status: Mapped[str] = mapped_column(String(30), nullable=False)
    changed_by: Mapped[Optional[uuid.UUID]] = mapped_column(ForeignKey("users.id", ondelete="SET NULL"))
    note: Mapped[Optional[str]] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), nullable=False)

    appointment: Mapped[Appointment] = relationship(back_populates="history")
