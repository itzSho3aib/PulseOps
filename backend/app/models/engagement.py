"""Patient engagement models.

These tables are additive on purpose: they extend PulseOps with the patient
wallet, paid doctor consultations, visit ratings, pre-consultation vitals and a
human-readable journey timeline without touching the existing clinical tables.
All rows carry ``hospital_id`` where relevant so every query stays inside the
multi-tenant hospital scope.
"""
import uuid
from datetime import date, datetime, timezone
from typing import List, Optional

from sqlalchemy import (
    Date, DateTime, ForeignKey, Index, Integer, String, Text, UniqueConstraint,
)
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.database.base import Base, TimestampMixin, UUIDMixin


def _utcnow() -> datetime:
    return datetime.now(timezone.utc)


class DoctorProfile(UUIDMixin, TimestampMixin, Base):
    """Commercial settings a doctor owns for their own clinic.

    Kept separate from ``doctors`` so existing installations can adopt it
    without an ALTER on the clinical roster table.
    """

    __tablename__ = "doctor_profiles"

    doctor_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("doctors.id", ondelete="CASCADE"), unique=True, nullable=False, index=True
    )
    consultation_fee_cents: Mapped[int] = mapped_column(Integer, default=30000, nullable=False)
    chat_fee_cents: Mapped[int] = mapped_column(Integer, default=18000, nullable=False)
    currency: Mapped[str] = mapped_column(String(8), default="EGP", nullable=False)
    chat_enabled: Mapped[bool] = mapped_column(default=True, nullable=False)
    rating_sum: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    rating_count: Mapped[int] = mapped_column(Integer, default=0, nullable=False)

    doctor: Mapped["Doctor"] = relationship(back_populates="profile")  # type: ignore[name-defined]


class Wallet(UUIDMixin, TimestampMixin, Base):
    __tablename__ = "wallets"

    user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), unique=True, nullable=False, index=True
    )
    balance_cents: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    currency: Mapped[str] = mapped_column(String(8), default="EGP", nullable=False)


class WalletTransaction(UUIDMixin, Base):
    __tablename__ = "wallet_transactions"

    wallet_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("wallets.id", ondelete="CASCADE"), nullable=False, index=True
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    # CREDIT / DEBIT
    direction: Mapped[str] = mapped_column(String(10), nullable=False)
    amount_cents: Mapped[int] = mapped_column(Integer, nullable=False)
    balance_after_cents: Mapped[int] = mapped_column(Integer, nullable=False)
    category: Mapped[str] = mapped_column(String(40), nullable=False, default="ADJUSTMENT")
    reference_type: Mapped[Optional[str]] = mapped_column(String(40))
    reference_id: Mapped[Optional[str]] = mapped_column(String(64))
    description: Mapped[Optional[str]] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=_utcnow, nullable=False, index=True
    )


class AppointmentPayment(UUIDMixin, TimestampMixin, Base):
    __tablename__ = "appointment_payments"

    appointment_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("appointments.id", ondelete="CASCADE"), unique=True, nullable=False, index=True
    )
    patient_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("patients.id", ondelete="CASCADE"), nullable=False, index=True
    )
    hospital_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("hospitals.id", ondelete="CASCADE"), nullable=False, index=True
    )
    amount_cents: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    refunded_cents: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    currency: Mapped[str] = mapped_column(String(8), default="EGP", nullable=False)
    # PENDING / PAID / REFUNDED / PARTIAL / REFUND_PENDING
    status: Mapped[str] = mapped_column(String(20), default="PENDING", nullable=False, index=True)
    # STRIPE (online card) / CASH (pay at reception) / WALLET / INSURANCE
    method: Mapped[str] = mapped_column(String(20), default="CASH", nullable=False)
    debit_transaction_id: Mapped[Optional[uuid.UUID]] = mapped_column(
        ForeignKey("wallet_transactions.id", ondelete="SET NULL")
    )
    # Stripe Checkout references. Keeping them on the payment row lets the app
    # resume/verify an online payment after leaving for the browser.
    stripe_session_id: Mapped[Optional[str]] = mapped_column(
        String(255), nullable=True, index=True
    )
    stripe_checkout_url: Mapped[Optional[str]] = mapped_column(Text, nullable=True)
    stripe_payment_intent_id: Mapped[Optional[str]] = mapped_column(
        String(255), nullable=True, index=True
    )
    paid_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True), nullable=True)

    appointment: Mapped["Appointment"] = relationship(back_populates="payment")  # type: ignore[name-defined]


class ConsultationSession(UUIDMixin, TimestampMixin, Base):
    """A paid, appointment-scoped chat consultation with a doctor."""

    __tablename__ = "consultation_sessions"

    hospital_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("hospitals.id", ondelete="CASCADE"), nullable=False, index=True
    )
    doctor_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("doctors.id", ondelete="CASCADE"), nullable=False, index=True
    )
    patient_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("patients.id", ondelete="CASCADE"), nullable=False, index=True
    )
    appointment_id: Mapped[Optional[uuid.UUID]] = mapped_column(
        ForeignKey("appointments.id", ondelete="SET NULL"), index=True
    )
    status: Mapped[str] = mapped_column(String(20), default="ACTIVE", nullable=False, index=True)
    fee_cents: Mapped[int] = mapped_column(Integer, default=0, nullable=False)
    currency: Mapped[str] = mapped_column(String(8), default="EGP", nullable=False)
    debit_transaction_id: Mapped[Optional[uuid.UUID]] = mapped_column(
        ForeignKey("wallet_transactions.id", ondelete="SET NULL")
    )
    started_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=_utcnow, nullable=False)
    ended_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))
    last_message_at: Mapped[Optional[datetime]] = mapped_column(DateTime(timezone=True))

    doctor: Mapped["Doctor"] = relationship()  # type: ignore[name-defined]
    patient: Mapped["Patient"] = relationship()  # type: ignore[name-defined]
    messages: Mapped[List["ConsultationMessage"]] = relationship(
        back_populates="session", order_by="ConsultationMessage.created_at"
    )


class ConsultationMessage(UUIDMixin, Base):
    __tablename__ = "consultation_messages"

    session_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("consultation_sessions.id", ondelete="CASCADE"), nullable=False, index=True
    )
    sender_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    body: Mapped[str] = mapped_column(Text, nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=_utcnow, nullable=False, index=True
    )

    session: Mapped["ConsultationSession"] = relationship(back_populates="messages")


class Rating(UUIDMixin, Base):
    """One visit rating. A patient may rate the doctor and/or the receptionist."""

    __tablename__ = "visit_ratings"
    __table_args__ = (
        Index("ix_visit_ratings_hospital_created", "hospital_id", "created_at"),
    )

    hospital_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("hospitals.id", ondelete="CASCADE"), nullable=False, index=True
    )
    patient_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("patients.id", ondelete="CASCADE"), nullable=False, index=True
    )
    appointment_id: Mapped[Optional[uuid.UUID]] = mapped_column(
        ForeignKey("appointments.id", ondelete="SET NULL"), index=True
    )
    doctor_id: Mapped[Optional[uuid.UUID]] = mapped_column(
        ForeignKey("doctors.id", ondelete="SET NULL"), index=True
    )
    receptionist_user_id: Mapped[Optional[uuid.UUID]] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL"), index=True
    )
    doctor_stars: Mapped[Optional[int]] = mapped_column(Integer)
    receptionist_stars: Mapped[Optional[int]] = mapped_column(Integer)
    comment: Mapped[Optional[str]] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=_utcnow, nullable=False, index=True
    )


class VitalSigns(UUIDMixin, Base):
    """Pre-consultation vitals recorded by a nurse or the reception desk."""

    __tablename__ = "vital_signs"

    hospital_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("hospitals.id", ondelete="CASCADE"), nullable=False, index=True
    )
    appointment_id: Mapped[Optional[uuid.UUID]] = mapped_column(
        ForeignKey("appointments.id", ondelete="CASCADE"), index=True
    )
    patient_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("patients.id", ondelete="CASCADE"), nullable=False, index=True
    )
    systolic: Mapped[Optional[int]] = mapped_column(Integer)
    diastolic: Mapped[Optional[int]] = mapped_column(Integer)
    pulse: Mapped[Optional[int]] = mapped_column(Integer)
    temperature_c: Mapped[Optional[int]] = mapped_column(Integer)  # tenths of °C
    spo2: Mapped[Optional[int]] = mapped_column(Integer)
    weight_g: Mapped[Optional[int]] = mapped_column(Integer)  # grams
    height_cm: Mapped[Optional[int]] = mapped_column(Integer)
    notes: Mapped[Optional[str]] = mapped_column(Text)
    recorded_by: Mapped[Optional[uuid.UUID]] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL")
    )
    recorded_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=_utcnow, nullable=False, index=True
    )


class JourneyEvent(UUIDMixin, Base):
    """Human-readable patient journey milestone shown to the patient and staff."""

    __tablename__ = "journey_events"

    hospital_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("hospitals.id", ondelete="CASCADE"), nullable=False, index=True
    )
    appointment_id: Mapped[Optional[uuid.UUID]] = mapped_column(
        ForeignKey("appointments.id", ondelete="CASCADE"), index=True
    )
    patient_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("patients.id", ondelete="CASCADE"), nullable=False, index=True
    )
    # CHECK_IN / VITALS / QUEUE / CONSULTATION_START / CONSULTATION_END /
    # TRANSFER / LEFT_CLINIC / NOTE
    event_type: Mapped[str] = mapped_column(String(40), nullable=False, index=True)
    location: Mapped[Optional[str]] = mapped_column(String(200))
    note: Mapped[Optional[str]] = mapped_column(Text)
    created_by: Mapped[Optional[uuid.UUID]] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL")
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=_utcnow, nullable=False, index=True
    )


class DailyReportSnapshot(UUIDMixin, Base):
    """Persisted operational report row, generated on demand by the admin desk."""

    __tablename__ = "daily_report_snapshots"
    __table_args__ = (
        UniqueConstraint("hospital_id", "report_date", name="uq_daily_report_hospital_date"),
    )

    hospital_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("hospitals.id", ondelete="CASCADE"), nullable=False, index=True
    )
    report_date: Mapped[date] = mapped_column(Date, nullable=False, index=True)
    payload: Mapped[str] = mapped_column(Text, nullable=False, default="{}")
    created_by: Mapped[Optional[uuid.UUID]] = mapped_column(
        ForeignKey("users.id", ondelete="SET NULL")
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=_utcnow, nullable=False
    )
