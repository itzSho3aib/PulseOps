import uuid
from datetime import date, datetime, timezone
from typing import List, Optional

from sqlalchemy import Date, DateTime, ForeignKey, Integer, String, Time, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database.base import Base, TimestampMixin, UUIDMixin


class Queue(UUIDMixin, Base):
    """One queue per department per day."""
    __tablename__ = "queues"
    __table_args__ = (UniqueConstraint("department_id", "queue_date", name="uq_queues_department_date"),)

    hospital_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("hospitals.id", ondelete="CASCADE"), nullable=False, index=True)
    department_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("departments.id", ondelete="CASCADE"), nullable=False, index=True)
    clinic_id: Mapped[Optional[uuid.UUID]] = mapped_column(ForeignKey("clinics.id", ondelete="SET NULL"))
    queue_date: Mapped[date] = mapped_column(Date, nullable=False)
    status: Mapped[str] = mapped_column(String(20), default="OPEN", nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), nullable=False)

    department: Mapped["Department"] = relationship(lazy="joined")  # type: ignore[name-defined]
    entries: Mapped[List["QueueEntry"]] = relationship(back_populates="queue", cascade="all, delete-orphan")


class QueueEntry(UUIDMixin, Base):
    __tablename__ = "queue_entries"

    queue_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("queues.id", ondelete="CASCADE"), nullable=False, index=True)
    appointment_id: Mapped[Optional[uuid.UUID]] = mapped_column(ForeignKey("appointments.id", ondelete="SET NULL"), index=True)
    patient_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("patients.id", ondelete="CASCADE"), nullable=False, index=True)
    entry_type: Mapped[str] = mapped_column(String(10), default="BOOKED", nullable=False)
    status: Mapped[str] = mapped_column(String(20), default="WAITING", nullable=False, index=True)
    ticket_number: Mapped[int] = mapped_column(Integer, nullable=False)
    position: Mapped[int] = mapped_column(Integer, nullable=False)
    doctor_id: Mapped[Optional[uuid.UUID]] = mapped_column(ForeignKey("doctors.id", ondelete="SET NULL"))

    arrival_time: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    called_time: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    service_start: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    service_end: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    estimated_wait_minutes: Mapped[Optional[int]] = mapped_column(Integer)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), nullable=False)

    queue: Mapped[Queue] = relationship(back_populates="entries")
    appointment: Mapped[Optional["Appointment"]] = relationship()  # type: ignore[name-defined]
    patient: Mapped["Patient"] = relationship()  # type: ignore[name-defined]
    doctor: Mapped[Optional["Doctor"]] = relationship(viewonly=True)  # type: ignore[name-defined]
