import uuid
import secrets
from datetime import date, datetime
from typing import List, Optional

from sqlalchemy import Boolean, Date, DateTime, ForeignKey, Integer, String, Text, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database.base import Base, TimestampMixin, UUIDMixin


def generate_patient_identifier() -> str:
    """Generate a stable, non-clinical identifier suitable for Code 128 barcodes.

    It deliberately has no relationship to the patient's UUID, medical data, or
    insurance information. The database unique constraint remains the final
    guard against the extremely unlikely random collision.
    """
    return f"PO-{secrets.token_hex(6).upper()}"


class Patient(UUIDMixin, TimestampMixin, Base):
    __tablename__ = "patients"

    user_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False, index=True)
    patient_identifier: Mapped[str] = mapped_column(
        String(24), unique=True, nullable=False, index=True, default=generate_patient_identifier
    )
    date_of_birth: Mapped[Optional[date]] = mapped_column(Date)
    gender: Mapped[Optional[str]] = mapped_column(String(20))
    insurance_provider: Mapped[Optional[str]] = mapped_column(String(150))
    insurance_number: Mapped[Optional[str]] = mapped_column(String(80))
    emergency_contact_name: Mapped[Optional[str]] = mapped_column(String(200))
    emergency_contact_phone: Mapped[Optional[str]] = mapped_column(String(30))
    address: Mapped[Optional[str]] = mapped_column(Text)

    user: Mapped["User"] = relationship(lazy="joined")  # type: ignore[name-defined]


class Doctor(UUIDMixin, TimestampMixin, Base):
    __tablename__ = "doctors"
    __table_args__ = (
        UniqueConstraint("user_id", "hospital_id", name="uq_doctors_user_hospital"),
        UniqueConstraint("license_number", "hospital_id", name="uq_doctors_license_hospital"),
    )

    user_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    hospital_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("hospitals.id", ondelete="CASCADE"), nullable=False, index=True)
    department_id: Mapped[uuid.UUID] = mapped_column(ForeignKey("departments.id", ondelete="RESTRICT"), nullable=False, index=True)
    title: Mapped[str] = mapped_column(String(100), default="Specialist", nullable=False)
    license_number: Mapped[str] = mapped_column(String(80), nullable=False)
    consultation_minutes: Mapped[int] = mapped_column(Integer, default=20, nullable=False)
    bio: Mapped[Optional[str]] = mapped_column(Text)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True, nullable=False)
    deleted_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))

    user: Mapped["User"] = relationship(lazy="joined")  # type: ignore[name-defined]
    department: Mapped["Department"] = relationship(lazy="joined")  # type: ignore[name-defined]
    profile: Mapped[Optional["DoctorProfile"]] = relationship(  # type: ignore[name-defined]
        back_populates="doctor", uselist=False, lazy="selectin"
    )
    schedules: Mapped[List["DoctorSchedule"]] = relationship(  # type: ignore[name-defined]
        back_populates="doctor", cascade="all, delete-orphan"
    )
