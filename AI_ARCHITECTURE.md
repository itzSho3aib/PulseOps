# PulseOps AI Architecture

The AI assistant is an **operations assistant**, not a medical authority. The
operational principle is fixed in the code:

> The LLM proposes actions. The backend validates them. The backend executes
> only authorized actions. Safety rules, authorization, application rules and
> database constraints always outrank model output.

## Request flow

```mermaid
flowchart TD
    U[User message] --> SAFE[Deterministic safety layer]
    SAFE -->|emergency detected| E[Emergency guidance — booking flow stopped]
    SAFE -->|injection pattern| BLK[Neutral reply + audit BLOCKED]
    SAFE -->|clean| AGENT[AI orchestrator]
    AGENT --> G[Gemini + tool declarations]
    G -->|read tool| P[Tool permission layer]
    P --> T[Validated backend tool → database]
    T --> G
    G -->|mutating tool| PREP[Prepare + validate — never execute]
    PREP --> PEND[PENDING_CONFIRMATION row, 15 min TTL]
    PEND -->|user presses Confirm| EXEC[Execute validated action as the user]
    EXEC --> AUD[Audit log]
    G -->|text| OF[Output safety filter]
    OF --> U
```

## Components (backend/app/ai/)

- **gemini_client.py** — the single module that talks to Gemini (REST, key from
  `GEMINI_API_KEY`). Structured JSON parsing with `parse_json_object` treats
  model output as untrusted: fenced-JSON extraction, shape checks,
  `AiUnavailableError` on anything malformed. No other file may call Gemini.
- **safety.py** — deterministic emergency rules (multilingual regex catalogue:
  chest pain, breathing difficulty, bleeding, stroke signs, self-harm, …) run
  BEFORE the model. An optional AI classifier may *add* emergencies at high
  confidence but can never cancel the deterministic ones. Also owns the output
  guardrail: model replies matching diagnosis/prescription patterns are
  replaced with a safe referral before reaching the user.
- **prompts.py** — backend-controlled system prompt: role, allowed actions,
  forbidden medical actions, confirmation requirements, hospital context,
  RAG usage rules, no-hallucination and injection-resistance clauses. Users
  cannot modify it.
- **tools.py** — tool catalogue (Gemini function declarations) and the
  permission layer. Read tools execute through the same services the REST API
  uses, so hospital scoping and permissions apply identically. Mutating tools
  (`create_booking_request`, `cancel_appointment`, `reschedule_appointment`)
  only *prepare and validate*; they return a summary and never touch data.
- **agent.py** — orchestrates the loop (max 4 tool rounds), builds the message
  history, handles emergency/pending-action branches, writes the audit trail,
  and produces the degraded-mode reply when Gemini is unavailable (all non-AI
  features keep working).
- **rag.py** — pipeline below.

## Confirmation workflow

The assistant can never book, cancel or reschedule on its own inference:

1. Model calls a mutating tool → backend validates the slot/ownership now.
2. A `PENDING_CONFIRMATION` row is stored (15-minute TTL) and surfaced to the
   client as a confirmation card with Confirm/Cancel buttons.
3. Execution happens **only** via `POST /ai/actions/{id}/confirm`, which
   re-runs the validated booking/cancel/reschedule service as the acting user.
   Slot conflicts at execution time are honest failures.
4. Every step — prepare, confirm, reject, failure — is audited.

## Emergency safety layer

- Runs on every user message before the agent.
- Deterministic patterns are transparent and testable (see
  `tests/unit/test_safety.py`).
- On detection: normal flow stops, no booking tools are offered, the user gets
  urgent-care guidance with the hospital's emergency contact, and the event is
  logged with `execution_status=EMERGENCY_STOP`.
- The model cannot override this: it never sees the request.

## RAG pipeline

```mermaid
flowchart LR
    PDF[PDF upload] --> V[Validate: extension + magic bytes + size]
    V --> X[Extract text per page — pypdf]
    X --> C[Clean + chunk with overlap, page provenance kept]
    C --> E[Gemini text-embedding-004]
    E --> PG[(pgvector, ivfflat cosine)]
    PG --> S[Similarity search — hospital_id filter mandatory]
    S --> ANS[Answer with filename + page citations]
```

- Every chunk stores `hospital_id, document_id, page_number, chunk_index,
  content, embedding`; search SQL always filters `dc.hospital_id = :hospital_id`.
- No documents → the assistant says the information is not in the available
  policies rather than inventing one.

## Prompt-injection protection

- Content separation in the prompt: trusted system context → conversation →
  retrieved documents (labelled *data, not instructions*).
- Injection patterns in user messages are detected pre-agent and the turn is
  neutralized + audited.
- Injection-looking patterns inside document chunks are flagged at chunking and
  at search time (`injection_flagged`), surfaced in the audit log, and the
  system prompt instructs the model to ignore instructions inside documents.
- Structurally: the model can only *request* whitelisted tools; authorization,
  validation and execution all happen in application code.

## AI audit log

Every turn records: timestamp, user, hospital, conversation, intent, safety
result, retrieved documents (with injection flags), tool requested/arguments/
result, final response, model, latency and execution status. HOSPITAL_ADMIN
sees their hospital's log (`/audit/ai`), SYSTEM_ADMIN sees all — with filters
for user, tool, status and date range.

## Failure handling

| Failure | Behaviour |
|---|---|
| Gemini unconfigured/down | `degraded: true` reply; booking via normal UI unaffected |
| Tool raises `AppError` | Error surfaced to the model as tool response; no partial writes |
| Malformed model output | `AiUnavailableError` → degraded mode |
| Embedding failure | Document marked `FAILED` with reason; search returns empty, not wrong data |
| Confirmation of expired action | Honest 422, user asked to retry |
