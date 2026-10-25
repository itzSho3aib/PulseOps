"""Create the additive engagement tables and seed demo wallets/profiles.

Run from the backend directory:

    python -m scripts.migrate_engagement

Safe to run repeatedly: tables are created if missing, and wallets/profiles are
only seeded when absent.
"""
from datetime import datetime, timezone

from sqlalchemy import text
from sqlalchemy.orm import joinedload

from app.database.base import Base
from app.database.session import SessionLocal, engine
from app.models import *  # noqa: F401,F403
from app.models.appointments import Appointment
from app.models.engagement import (
    AppointmentPayment, DoctorProfile, JourneyEvent, Wallet, WalletTransaction,
)
from app.models.enums import AppointmentStatus
from app.models.people import Doctor, Patient
from app.services.engagement_service import (
    ensure_doctor_profile, ensure_wallet, doctor_fee_cents,
)

DEMO_BALANCE_CENTS = 200_000   # 2,000 EGP for trial accounts
DEFAULT_BALANCE_CENTS = 75_000  # 750 EGP for other seeded patients


def ensure_payment_columns() -> None:
    """Add the Stripe references to databases created before they existed."""
    statements = (
        "ALTER TABLE appointment_payments ADD COLUMN IF NOT EXISTS stripe_session_id VARCHAR(255)",
        "ALTER TABLE appointment_payments ADD COLUMN IF NOT EXISTS stripe_checkout_url TEXT",
        "ALTER TABLE appointment_payments ADD COLUMN IF NOT EXISTS stripe_payment_intent_id VARCHAR(255)",
        "ALTER TABLE appointment_payments ADD COLUMN IF NOT EXISTS paid_at TIMESTAMPTZ",
        "CREATE INDEX IF NOT EXISTS ix_appointment_payments_stripe_session_id "
        "ON appointment_payments (stripe_session_id)",
        "CREATE INDEX IF NOT EXISTS ix_appointment_payments_stripe_payment_intent_id "
        "ON appointment_payments (stripe_payment_intent_id)",
    )
    with engine.begin() as conn:
        for statement in statements:
            conn.execute(text(statement))


def main() -> None:
    Base.metadata.create_all(bind=engine)
    ensure_payment_columns()
    db = SessionLocal()
    created_profiles = 0
    created_wallets = 0
    charged = 0
    try:
        doctors = db.query(Doctor).filter(Doctor.deleted_at.is_(None)).all()
        for doctor in doctors:
            if db.query(DoctorProfile).filter(DoctorProfile.doctor_id == doctor.id).first():
                continue
            ensure_doctor_profile(db, doctor)
            created_profiles += 1
        db.commit()

        patients = db.query(Patient).options(joinedload(Patient.user)).all()
        for patient in patients:
            if db.query(Wallet).filter(Wallet.user_id == patient.user_id).first():
                continue
            wallet = ensure_wallet(db, patient.user_id)
            email = (patient.user.email or "").lower() if patient.user else ""
            opening = DEMO_BALANCE_CENTS if email.endswith("@pulseops.dev") else DEFAULT_BALANCE_CENTS
            wallet.balance_cents = opening
            wallet.currency = "EGP"
            db.add(WalletTransaction(
                wallet_id=wallet.id,
                user_id=wallet.user_id,
                direction="CREDIT",
                amount_cents=opening,
                balance_after_cents=opening,
                category="OPENING",
                description="Demo wallet opening balance",
            ))
            created_wallets += 1
        db.commit()

        # Give upcoming appointments a realistic payment state so refunds and
        # receipts can be demonstrated immediately in the trial accounts.
        upcoming = (
            db.query(Appointment)
            .options(joinedload(Appointment.doctor), joinedload(Appointment.patient))
            .filter(
                Appointment.status.in_([
                    AppointmentStatus.BOOKED.value,
                    AppointmentStatus.CONFIRMED.value,
                ]),
                Appointment.appointment_date >= datetime.now(timezone.utc).date(),
            )
            .all()
        )
        for appointment in upcoming:
            if db.query(AppointmentPayment).filter(
                AppointmentPayment.appointment_id == appointment.id
            ).first():
                continue
            fee = doctor_fee_cents(db, appointment.doctor)
            wallet = ensure_wallet(db, appointment.patient.user_id)
            payment = AppointmentPayment(
                appointment_id=appointment.id,
                patient_id=appointment.patient_id,
                hospital_id=appointment.hospital_id,
                amount_cents=fee,
                currency="EGP",
                status="PENDING",
                method="CASH",
            )
            if fee and wallet.balance_cents >= fee:
                wallet.balance_cents -= fee
                tx = WalletTransaction(
                    wallet_id=wallet.id,
                    user_id=wallet.user_id,
                    direction="DEBIT",
                    amount_cents=fee,
                    balance_after_cents=wallet.balance_cents,
                    category="APPOINTMENT",
                    reference_type="appointment",
                    reference_id=str(appointment.id),
                    description="Appointment booking fee (demo migration)",
                )
                db.add(tx)
                db.flush()
                payment.status = "PAID"
                payment.method = "WALLET"
                payment.debit_transaction_id = tx.id
            db.add(payment)
            charged += 1
        db.commit()

        print(
            f"engagement migration complete: profiles={created_profiles}, "
            f"wallets={created_wallets}, payments={charged}"
        )
    finally:
        db.close()


if __name__ == "__main__":
    main()
