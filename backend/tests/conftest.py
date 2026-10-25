import os

import pytest

# Keep the unit suite hermetic: no network calls from the optional AI
# emergency classifier (deterministic rules are what we test).
os.environ.setdefault("PULSEOPS_DISABLE_AI_CLASSIFIER", "1")
os.environ.setdefault("ENV", "testing")


def _db_available() -> bool:
    url = os.environ.get("TEST_DATABASE_URL", "")
    if not url:
        return False
    try:
        import psycopg

        conninfo = url.replace("postgresql+psycopg://", "postgresql://")
        with psycopg.connect(conninfo, connect_timeout=3):
            return True
    except Exception:  # noqa: BLE001
        return False


DB_READY = _db_available()

requires_db = pytest.mark.skipif(
    not DB_READY,
    reason="Integration tests need TEST_DATABASE_URL pointing at a PostgreSQL "
    "database with pgvector (docker compose up postgres, then "
    "TEST_DATABASE_URL=postgresql+psycopg://pulseops:pulseops@localhost:5432/pulseops pytest -m integration)",
)
