"""add a non-clinical patient barcode identifier

Revision ID: 0002_patient_barcode_identifier
Revises: 0001_initial
Create Date: 2026-10-18

The initial migration intentionally creates metadata dynamically. Therefore this
migration is defensive: on a fresh database the current model may already have
created the column; on an existing database we add and backfill it safely.
"""

import sqlalchemy as sa
from alembic import op


revision = "0002_patient_barcode_identifier"
down_revision = "0001_initial"
branch_labels = None
depends_on = None


def _has_column(inspector: sa.Inspector, table: str, column: str) -> bool:
    return any(item["name"] == column for item in inspector.get_columns(table))


def _has_unique_identifier(inspector: sa.Inspector) -> bool:
    return any(
        constraint.get("column_names") == ["patient_identifier"]
        for constraint in inspector.get_unique_constraints("patients")
    )


def upgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if not _has_column(inspector, "patients", "patient_identifier"):
        op.add_column("patients", sa.Column("patient_identifier", sa.String(length=24), nullable=True))

    # Existing rows receive a deterministic opaque code once. New rows receive
    # a cryptographically random code from the ORM model default.
    op.execute(
        """
        UPDATE patients
        SET patient_identifier = 'PO-' || UPPER(SUBSTRING(REPLACE(CAST(id AS TEXT), '-', '') FROM 1 FOR 12))
        WHERE patient_identifier IS NULL
        """
    )
    op.alter_column("patients", "patient_identifier", existing_type=sa.String(length=24), nullable=False)

    inspector = sa.inspect(bind)
    if not _has_unique_identifier(inspector):
        op.create_unique_constraint("uq_patients_patient_identifier", "patients", ["patient_identifier"])
    if not any(index["name"] == "ix_patients_patient_identifier" for index in inspector.get_indexes("patients")):
        op.create_index("ix_patients_patient_identifier", "patients", ["patient_identifier"])


def downgrade() -> None:
    bind = op.get_bind()
    inspector = sa.inspect(bind)
    if _has_column(inspector, "patients", "patient_identifier"):
        indexes = {index["name"] for index in inspector.get_indexes("patients")}
        if "ix_patients_patient_identifier" in indexes:
            op.drop_index("ix_patients_patient_identifier", table_name="patients")
        uniques = {constraint.get("name") for constraint in inspector.get_unique_constraints("patients")}
        if "uq_patients_patient_identifier" in uniques:
            op.drop_constraint("uq_patients_patient_identifier", "patients", type_="unique")
        op.drop_column("patients", "patient_identifier")
