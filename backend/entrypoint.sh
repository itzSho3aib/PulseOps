#!/bin/sh
set -e

if [ "${RUN_MIGRATIONS_ON_START:-true}" = "true" ]; then
    echo ">> Applying database migrations"
    alembic upgrade head
fi

if [ "${SEED_ON_START:-false}" = "true" ]; then
    echo ">> Seeding demo data (skips if database already seeded)"
    python -m app.seed --if-empty
fi

if [ "${PROCESS_DOCS_ON_START:-true}" = "true" ] && [ -n "${GEMINI_API_KEY}" ]; then
    echo ">> Processing pending RAG documents"
    python -m app.seed.process_pending || true
fi

exec "$@"
