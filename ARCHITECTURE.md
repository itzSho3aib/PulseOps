# PulseOps Architecture

## System overview

```mermaid
flowchart LR
    subgraph Clients
        W[Web — React/TS/Vite]
        M[Mobile — Flutter]
    end

    subgraph Backend[FastAPI backend]
        API[REST API /api/v1]
        WS[WebSocket /api/v1/ws]
        AUTH[Auth + RBAC + tenant scope]
        SVC[Domain services]
        AI[AI orchestrator]
        RAG[RAG pipeline]
        ML[ML services]
        OUTBOX[n8n outbox]
    end

    DB[(PostgreSQL 16 + pgvector)]
    G[Gemini API]
    N[n8n]

    W --> API
    M --> API
    W --> WS
    API --> AUTH --> SVC --> DB
    API --> AI --> G
    AI --> SVC
    RAG --> DB
    RAG --> G
    SVC --> ML --> DB
    SVC --> OUTBOX --> N
    WS --> W
```

## Layers

- **API routers** (`app/api/routers/`) — HTTP surface, request validation via
  Pydantic, uniform `{success, data, error}` envelopes, no business logic.
- **Auth / permissions** (`app/auth`, `app/permissions`) — the `Actor` object is
  built from the JWT + membership tables; every service call carries it.
  Hospital scope is derived server-side and never accepted from client payloads
  (patients choose a hospital only as *browsing context*, validated per request).
- **Services** (`app/services/`) — all business rules: booking validation,
  queue mechanics, notifications, audit. Routers and AI tools share the same
  services so there is exactly one implementation of each rule.
- **Models** (`app/models/`) — SQLAlchemy 2 entities, UUID PKs, timestamps,
  soft deletes where appropriate, DB-level constraints (partial unique index
  for double booking, check constraints, FKs).
- **AI** (`app/ai/`) — Gemini client (single choke point), agent loop, tool
  permission layer, safety layer, RAG. See [AI_ARCHITECTURE.md](AI_ARCHITECTURE.md).
- **ML** (`app/ml/`) — no-show model (scikit-learn pipeline, trained from DB
  history), demand forecast (weekday×hour profiles), bottleneck rules,
  recommendation engine with human approval.
- **Automation** (`app/automation/`) — transactional outbox + best-effort
  dispatcher to n8n. Appointment flows commit first; n8n failure never rolls
  business data back.
- **WebSocket** (`app/websocket/`) — per-hospital connection registry;
  `queue.updated` / `appointment.updated` events emitted from services after
  commit. Delivery is best-effort; clients also poll.

## Multi-tenancy model

`hospital_users` is the anchor of isolation: staff users hold a role **per
hospital**; the active hospital is encoded in the access token at login (or via
`/auth/switch-hospital`, which re-issues tokens only for memberships the user
actually has). Every staff query filters by `actor.hospital_id`. Patients pass
`hospital_id` as browsing context for public catalogs and booking, validated
against the hospitals table; their own records (appointments, conversations,
notifications) are always filtered by their patient/user id — a patient can
never read another patient's data in any hospital.

## Request lifecycle example — booking

1. `POST /api/v1/appointments` (Bearer token) → router validates body.
2. `get_current_actor` decodes the token, loads the user, resolves hospital
   scope and permission set.
3. `appointment_service.create_appointment`: patient-only vs staff path,
   `validate_slot_bookable` (schedule match, breaks, time-off, past times,
   daily cap, grid alignment) and `_assert_slot_free` (overlap query) run.
4. Insert commits; a partial unique index is the last line of defense against
   races — an `IntegrityError` is translated to `409 SLOT_TAKEN`.
5. Notification rows are created, an n8n event is enqueued + dispatched
   best-effort, and a WebSocket event is broadcast.

## Error handling

`AppError` subclasses map to specific codes (`SLOT_TAKEN`, `OUTSIDE_SCHEDULE`,
`IN_PAST`, `TOKEN_EXPIRED`, `FORBIDDEN`, …). Central FastAPI exception handlers
convert everything — including Pydantic validation and unhandled exceptions —
into the unified error envelope; stack traces never reach clients in
production. AI, RAG, ML, n8n, SMTP and WebSocket failures degrade their own
feature only.

## Testing strategy

- Unit (no DB): safety rules, output guardrails, RBAC registry invariants,
  token lifecycle, JSON parsing of model output, RAG chunking, PDF generation.
- Integration (PostgreSQL): full flows over HTTP via TestClient — auth, RBAC,
  tenant isolation, booking/double-booking, queue, AI authorization, RAG
  isolation, ML endpoints, recommendations.
