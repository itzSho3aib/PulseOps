# PulseOps Security

## Authentication

- **Passwords**: bcrypt (cost 12). Policy enforced server-side (length ≥ 8,
  mixed case + digit). Never logged, never returned.
- **Tokens**: short-lived JWT access tokens (30 min) + refresh tokens (7 days).
  Refresh tokens are stored **hashed** (SHA-256), rotated on every use with
  reuse detection (`replaced_by_token_hash`), revocable, and wiped for a user on
  password reset. Access tokens encode the active hospital — switching
  hospitals re-issues tokens only for verified memberships.
- **Password reset / email verification**: architecture present end-to-end —
  single-use hashed action tokens with TTL, no account enumeration on
  `/auth/password/forgot` (always 202), delivery via SMTP when configured.

## Authorization (RBAC)

- Permission catalogue + role→permission registry in
  `backend/app/permissions/registry.py`; the DB tables are seeded from it for
  visibility, but **enforcement always reads the code**, never client data.
- Endpoint guards (`require_permissions(...)`, role checks) plus in-service
  checks for object-level decisions (e.g. doctors only start their own
  consultations, patients only modify their own appointments).
- Frontend permissions are cosmetic; the server is the only authority.

## Tenant isolation (multi-hospital)

- `hospital_users` binds users to hospitals with a per-hospital role; the
  active hospital lives in the JWT, derived server-side.
- **Never trusted from clients**: staff endpoints use `actor.require_hospital()`
  and reject cross-hospital resources with 403/404. Patient-supplied
  `hospital_id` is only browsing context for public catalogs and is validated.
- RAG search filters by `hospital_id` in SQL — non-negotiable.
- AI conversations are pinned to a hospital at creation and verified per turn.
- Covered by integration tests (`tests/integration/test_flows.py`).

## Booking integrity

- Server-side slot validation: schedule match, breaks, time off, past times,
  daily caps, exact grid alignment.
- Double-booking prevention: overlap query **plus** a PostgreSQL partial unique
  index on `(doctor_id, appointment_date, start_time)` for active statuses —
  races resolve to `409 SLOT_TAKEN`, never duplicate rows.

## AI security

- Gemini is called **only** from the backend (`app/ai/gemini_client.py`); the
  key never leaves the server. Web/mobile clients talk to `/api/v1/ai/*`.
- Model output is untrusted: JSON shape validation, output guardrails for
  diagnosis/prescription language, tool whitelist enforced in code.
- Mutating AI actions are prepare-only with explicit human confirmation, TTL,
  and re-validation at execution.
- Prompt injection: content separation, user-message detection (audited,
  neutralized), document-content flagging, and system-prompt hardening.
- Every AI decision is written to `ai_audit_logs` (admin UI included).

## Upload hardening (PDFs)

Extension + magic bytes (`%PDF-`) + size limit + page limit + safe randomized
storage names + SHA-256 checksum + text-only extraction (pypdf) — uploaded
files are never executed. Non-PDF → `415`, oversized → `413`.

## Transport & platform

- CORS restricted to configured origins; production should serve TLS.
- Rate limiting: sliding-window limiter on auth and AI endpoints (IP / user
  scoped). Move to Redis for multi-instance deployments.
- SQL injection: parameterized queries throughout (SQLAlchemy / bound SQL).
- Centralized error envelopes; internal details only in non-production.
- Secrets via environment variables; `.env` is git-ignored, `.env.example`
  contains placeholders only. The Gemini API key must never be pasted into the
  repo, the web app, or the mobile app.

## Auditability

- `audit_logs`: registrations, logins, catalog/user/schedule changes,
  walk-ins, document uploads/deletions, recommendation reviews.
- `ai_audit_logs`: every AI turn (see AI_ARCHITECTURE.md).
- Admin surfaces: Hospital Admin (own hospital), System Admin (global).

## Known trade-offs (graduation scope)

- Rate limiting and WebSocket fan-out are in-process; single-instance honest,
  Redis-backed needed for horizontal scale.
- SMTP is optional; without it, in-app notifications always work and email is
  skipped (recorded, not sent).
- The AI emergency classifier is advisory; deterministic rules are authoritative.
