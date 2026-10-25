"""appointment payment Stripe references

Revision ID: 0004_appointment_payment_stripe
Revises: 0003_patient_engagement
Create Date: 2026-10-23

Additive only: keeps existing payment rows valid and adds the fields needed to
resume and verify Stripe Checkout sessions after the patient leaves the app.
"""
import sqlalchemy as sa
from alembic import op

revision = "0004_appointment_payment_stripe"
down_revision = "0003_patient_engagement"
branch_labels = None
depends_on = None

TABLE = "appointment_payments"

NEW_COLUMNS = {
    "stripe_session_id": sa.Column("stripe_session_id", sa.String(255), nullable=True),
    "stripe_checkout_url": sa.Column("stripe_checkout_url", sa.Text(), nullable=True),
    "stripe_payment_intent_id": sa.Column(
        "stripe_payment_intent_id", sa.String(255), nullable=True
    ),
    "paid_at": sa.Column("paid_at", sa.DateTime(timezone=True), nullable=True),
}


def upgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if TABLE not in inspector.get_table_names():
        return
    existing = {column["name"] for column in inspector.get_columns(TABLE)}
    for name, column in NEW_COLUMNS.items():
        if name not in existing:
            op.add_column(TABLE, column)
    # Indexes are optional; ignore duplicates on databases where create_all
    # already created them from the model metadata.
    existing_indexes = {
        index["name"] for index in inspector.get_indexes(TABLE)
    }
    for name, column in (
        ("ix_appointment_payments_stripe_session_id", "stripe_session_id"),
        ("ix_appointment_payments_stripe_payment_intent_id", "stripe_payment_intent_id"),
    ):
        if name not in existing_indexes:
            try:
                op.create_index(name, TABLE, [column])
            except Exception:
                pass


def downgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if TABLE not in inspector.get_table_names():
        return
    existing_indexes = {
        index["name"] for index in inspector.get_indexes(TABLE)
    }
    for name in (
        "ix_appointment_payments_stripe_session_id",
        "ix_appointment_payments_stripe_payment_intent_id",
    ):
        if name in existing_indexes:
            op.drop_index(name, table_name=TABLE)
    existing = {column["name"] for column in inspector.get_columns(TABLE)}
    for name in reversed(list(NEW_COLUMNS)):
        if name in existing:
            op.drop_column(TABLE, name)
