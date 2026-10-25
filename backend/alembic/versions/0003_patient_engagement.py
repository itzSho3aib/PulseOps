"""patient engagement tables

Revision ID: 0003_patient_engagement
Revises: 0002_patient_barcode_identifier
Create Date: 2026-10-22

Additive only. Uses metadata create_all so it is safe to run on databases that
were bootstrapped directly from the models, and leaves every existing clinical
table untouched.
"""
import sqlalchemy as sa
from alembic import op

from app.database.base import Base
from app.models import *  # noqa: F401,F403 — register every new table

revision = "0003_patient_engagement"
down_revision = "0002_patient_barcode_identifier"
branch_labels = None
depends_on = None

NEW_TABLES = (
    "visit_ratings", "journey_events", "vital_signs", "consultation_messages",
    "consultation_sessions", "appointment_payments", "wallet_transactions",
    "wallets", "doctor_profiles", "daily_report_snapshots",
)


def upgrade() -> None:
    Base.metadata.create_all(bind=op.get_bind())


def downgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    existing = set(inspector.get_table_names())
    for table in NEW_TABLES:
        if table in existing:
            op.drop_table(table)
