# PulseOps Database

PostgreSQL 16 with the **pgvector** extension. UUID primary keys, `created_at` /
`updated_at` timestamps, foreign keys with explicit `ON DELETE` behaviour,
uniqueness constraints, check constraints, soft deletes where history matters.

## ER diagram

```mermaid
erDiagram
    hospitals ||--o{ departments : has
    hospitals ||--o{ hospital_users : staff
    hospitals ||--o{ doctor_schedules : via-doctors
    hospitals ||--o{ hospital_documents : policies
    hospitals ||--o{ queues : daily
    hospitals ||--o{ ml_predictions : ml
    hospitals ||--o{ operational_recommendations : recs

    users ||--o{ user_roles : "global roles"
    users ||--o{ hospital_users : "per-hospital role"
    users ||--o| patients : "patient profile"
    users ||--o| doctors : "doctor profile"
    users ||--o{ refresh_tokens : sessions
    users ||--o{ action_tokens : "reset/verify"
    users ||--o{ notifications : receives

    departments ||--o{ clinics : has
    departments ||--o{ queues : daily
    departments ||--o{ operational_recommendations : targets

    doctors ||--o{ doctor_schedules : weekly
    doctor_schedules ||--o{ schedule_breaks : breaks
    doctors ||--o{ doctor_time_off : "vacation/blocked"

    patients ||--o{ appointments : books
    doctors ||--o{ appointments : attends
    appointments ||--o{ appointment_status_history : history
    appointments ||--o{ queue_entries : checkin
    queues ||--o{ queue_entries : contains

    hospital_documents ||--o{ document_chunks : "RAG chunks"
    users ||--o{ ai_conversations : owns
    ai_conversations ||--o{ ai_messages : messages
    ai_conversations ||--o{ ai_tool_calls : "pending/executed"
    users ||--o{ ai_audit_logs : "AI actions"
    users ||--o{ audit_logs : "user actions"
```

## Entity notes

| Table | Purpose / key columns |
|---|---|
| `users` | identity; `is_active`, soft delete via `deleted_at`, bcrypt `password_hash` |
| `user_roles` | global grants (`PATIENT`, `SYSTEM_ADMIN`) |
| `hospital_users` | **tenant anchor**: role per hospital, optional department for managers |
| `refresh_tokens` | SHA-256 hashes only; rotation (`replaced_by_token_hash`) + revocation |
| `action_tokens` | password reset / email verification, hashed, single use, TTL |
| `hospitals` | `settings` JSONB (emergency phone, reminder hours, check-in window, walk-ins) |
| `departments`, `clinics` | catalog; unique `(hospital_id, code)`; soft delete |
| `doctors` | profile bound to a user; `consultation_minutes` default slot length |
| `doctor_schedules` | weekly (`weekday`) or one-off (`specific_date`) sessions; `slot_minutes`, daily cap; check `start < end` |
| `schedule_breaks` | must fit inside the parent window |
| `doctor_time_off` | date ranges that suppress all slot generation |
| `appointments` | full lifecycle; **partial unique index** `uq_appointments_active_slot` blocks double booking for non-terminal statuses |
| `appointment_status_history` | append-only audit of every transition |
| `queues` / `queue_entries` | one queue per department/day; entries with ticket number, position, arrival/called/service times, estimated wait |
| `notifications` | in-app channel always; email timestamps recorded when SMTP configured |
| `hospital_documents` | PDFs: safe stored name, checksum, version, status lifecycle, `deleted_at` |
| `document_chunks` | `hospital_id` denormalized for enforced isolation; `embedding vector(768)` with ivfflat cosine index |
| `ai_conversations` / `ai_messages` / `ai_tool_calls` | persisted conversations; tool calls parked for confirmation with TTL |
| `ai_audit_logs` | full AI decision trail (see AI_ARCHITECTURE.md) |
| `ml_predictions` | every prediction request with features + output for traceability |
| `operational_recommendations` | generated proposals, human review fields, execution state |
| `n8n_events` | outbox: status PENDING/SENT/FAILED, attempts, last error |
| `audit_logs` | user/hospital/action/resource + IP + details |

## Migrations

Alembic (`backend/alembic/`). The initial migration creates the `vector`
extension and all tables from SQLAlchemy metadata so schema and models cannot
drift; later changes use `alembic revision --autogenerate`.

```bash
alembic upgrade head
```

## Seeding

`python -m app.seed` (or `--if-empty` in Docker) creates roles/permissions from
the RBAC registry, 3 hospitals, staff for every role, doctors with realistic
schedules + breaks, 12 patients, **90 days of appointment history with
intentional patterns** (busy Cardiology/General Medicine, afternoon no-show
spikes, doctor-specific consultation durations), today's live bookings, policy
PDFs for RAG, and trains the no-show model. All analytics are computed from
this data at request time — nothing in the UI is hardcoded.
