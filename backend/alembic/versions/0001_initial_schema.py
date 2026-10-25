"""initial schema

Revision ID: 0001_initial
Revises:
Create Date: 2026-09-30

Initial schema created from SQLAlchemy metadata (Base.metadata.create_all) so the
migration and the models can never drift. Future schema changes use autogenerate.

"""
import sqlalchemy as sa
from alembic import op
from sqlalchemy import engine_from_config

from app.database.base import Base

revision = "0001_initial"
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:
    # pgvector extension (docker image ships it; plain PG needs the package)
    op.execute("CREATE EXTENSION IF NOT EXISTS vector")

    bind = op.get_bind()
    Base.metadata.create_all(bind=bind)


def downgrade() -> None:
    bind = op.get_bind()
    Base.metadata.drop_all(bind=bind)
