# PulseOps REST API Contract (v1)

Base URL: `/api/v1`. OpenAPI docs available at `/docs` when the backend runs.

## Conventions

- **Auth:** `Authorization: Bearer <access_token>` on every endpoint except where marked *public*.
- **Envelope:** every JSON response is wrapped:
  - Success: `{ "success": true, "data": <payload> }`
  - Error: `{ "success": false, "error": { "code": "MACHINE_CODE", "message": "human readable", "details": {...}? } }`
- **HTTP codes:** 200 ok, 201 created, 202 accepted, 400 bad request, 401 unauthenticated, 403 forbidden, 404 not found, 409 conflict (e.g. slot already taken), 413 file too large, 415 unsupported media type, 422 validation, 429 rate limited, 503 external service down.
- **Lists:** `{ "items": [...], "total": 123, "page": 1, "page_size": 20 }`.
- **Dates** are `YYYY-MM-DD`; **times** are `HH:MM` (24h, hospital-local); **timestamps** are ISO-8601 UTC.
- **Hospital scope:** staff users get their hospital from their token (set at login / switch-hospital). Patients may pass `?hospital_id=` for browsing/booking at a specific hospital — the backend validates it exists and is active; patients can only ever read their own records.
- **WebSocket:** `GET /api/v1/ws?token=<access_token>`. Server pushes JSON events:
  `{ "type": "queue.updated", "hospital_id": "...", "data": { "queue_id": "...", "department_id": "..." } }`
  `{ "type": "appointment.updated", "hospital_id": "...", "data": { "appointment_id": "...", "status": "..." } }`

## Enums

- `Role`: `PATIENT, DOCTOR, RECEPTIONIST, NURSE, DEPARTMENT_MANAGER, HOSPITAL_ADMIN, SYSTEM_ADMIN`
- `AppointmentStatus`: `BOOKED, CONFIRMED, ARRIVED, WAITING, IN_CONSULTATION, COMPLETED, CANCELLED, NO_SHOW, RESCHEDULED`
- `BookingSource`: `WEB, MOBILE, AI, RECEPTION`
- `DocumentType`: `RULES, INSURANCE, VISIT_INSTRUCTIONS, DEPARTMENTS, REQUIRED_DOCUMENTS, CANCELLATION_POLICY, EMERGENCY_POLICY, OTHER`
- `RecommendationStatus`: `PENDING, APPROVED, REJECTED, EXECUTED, DISMISSED`

## Auth — `/auth`

| Method | Path | Auth | Body / notes |
|---|---|---|---|
| POST | `/auth/register` | public | `{ email, password, full_name, phone, date_of_birth?, gender? }` → `{ user, tokens }` (role PATIENT) |
| POST | `/auth/login` | public | `{ email, password, hospital_id? }` → `{ user, active_hospital, hospitals: [Hospital], tokens }` |
| POST | `/auth/refresh` | public | `{ refresh_token }` → `{ tokens }` (rotates refresh token) |
| POST | `/auth/logout` | bearer | `{ refresh_token }` → 200 |
| GET | `/auth/me` | bearer | → `{ user, roles: [Role], active_hospital, permissions: [string] }` |
| POST | `/auth/switch-hospital` | bearer | `{ hospital_id }` → `{ tokens }` (staff only, must be member) |
| POST | `/auth/password/forgot` | public | `{ email }` → always 202 (token sent by email if SMTP configured) |
| POST | `/auth/password/reset` | public | `{ token, new_password }` → 200 |

`tokens = { access_token, refresh_token, token_type: "bearer", expires_in }`. `user = { id, email, full_name, phone, is_active }`.

## Hospitals — `/hospitals`

| Method | Path | Auth | Notes |
|---|---|---|---|
| GET | `/hospitals?search=&city=&page=&page_size=` | public | active hospitals only |
| GET | `/hospitals/{id}` | public | incl. `departments: [{id,name,code}]` |
| POST | `/hospitals` | SYSTEM_ADMIN | `{ name, code, address, city, country, phone, email?, timezone?, settings? }` |
| PUT | `/hospitals/{id}` | SYSTEM_ADMIN / HOSPITAL_ADMIN(own) | partial update |
| DELETE | `/hospitals/{id}` | SYSTEM_ADMIN | soft delete (is_active=false) |

Hospital = `{ id, name, code, address, city, country, phone, email, timezone, is_active, settings: { emergency_contact_phone?, reminder_hours, checkin_window_minutes, walkin_enabled } }`.

## Users — `/users` (HOSPITAL_ADMIN scoped to own hospital; SYSTEM_ADMIN global)

GET `/users?search=&role=&page=` · GET `/users/{id}` · POST `/users` `{ email, password, full_name, phone?, role, department_id? }` (staff roles create hospital membership) · PUT `/users/{id}` (activate/deactivate, change role) · DELETE soft.

## Departments — `/departments`

- GET `/departments?hospital_id=<required>` — public (hospital must be active).
- GET `/departments/{id}` — public. POST/PUT/DELETE — HOSPITAL_ADMIN of that hospital. Body: `{ hospital_id, name, code, description?, location? }`. DELETE is soft (`is_active=false`).

## Clinics — `/clinics`

GET `?hospital_id=&department_id=` public; GET `/{id}` public; POST/PUT/DELETE admin. Body: `{ hospital_id, department_id, name, room_number, capacity? }`.

## Doctors — `/doctors`

- GET `/doctors?hospital_id=<required>&department_id=&search=&page=` — public.
- GET `/doctors/{id}` — public: profile + `next_availability: [{date, slots: N}]` (next 7 days).
- POST/PUT/DELETE — HOSPITAL_ADMIN. Body: `{ hospital_id, department_id, user: {email, password, full_name, phone}, title, license_number, consultation_minutes, bio? }`.

Doctor = `{ id, hospital_id, department: {id,name}, name, title, license_number, consultation_minutes, bio, is_active }`.

## Schedules — `/schedules`

| Method | Path | Auth | Notes |
|---|---|---|---|
| GET | `/schedules?doctor_id=` | any authenticated | schedule + breaks |
| POST | `/schedules` | HOSPITAL_ADMIN / DEPARTMENT_MANAGER | `{ doctor_id, clinic_id, weekday: 0-6 (Mon=0), start_time, end_time, slot_minutes, max_daily_appointments? }` |
| PUT/DELETE | `/schedules/{id}` | same | |
| POST | `/schedules/{id}/breaks` | same | `{ start_time, end_time, reason? }` |
| DELETE | `/schedules/{id}/breaks/{break_id}` | same | |
| POST | `/doctors/{id}/time-off` | same | `{ date_from, date_to, reason?, type: "VACATION"\|"BLOCKED" }` |
| GET | `/doctors/{id}/time-off` | same | |

## Availability — public to authenticated users

`GET /doctors/{id}/available-slots?date=YYYY-MM-DD` → `{ date, doctor_id, slots: [{ start: "HH:MM", end: "HH:MM", available: true }] }` — computed server-side from schedules minus breaks, time-off, booked appointments, past times and daily caps.

## Appointments — `/appointments`

| Method | Path | Who | Notes |
|---|---|---|---|
| GET | `/appointments?status=&date=&date_from=&date_to=&patient_id=&doctor_id=&department_id=&mine=true&page=` | role-scoped | patients see own; doctors see own; staff see hospital |
| POST | `/appointments` | PATIENT, RECEPTIONIST | `{ doctor_id, date, start_time, patient_id? (staff only), booking_source? }` → 201 appointment |
| GET | `/appointments/{id}` | owner/staff | full detail incl. history |
| POST | `/appointments/{id}/confirm` | PATIENT(owner), RECEPTIONIST | BOOKED→CONFIRMED |
| POST | `/appointments/{id}/cancel` | owner/staff | `{ reason }` |
| POST | `/appointments/{id}/reschedule` | owner/staff | `{ date, start_time }` → old row RESCHEDULED + new appointment |
| POST | `/appointments/{id}/check-in` | PATIENT(owner), RECEPTIONIST, NURSE | → ARRIVED + queue entry; `{ force?: true }` for late arrivals |
| POST | `/appointments/{id}/no-show` | RECEPTIONIST, NURSE, DOCTOR | |
| POST | `/appointments/{id}/start` | DOCTOR | → IN_CONSULTATION, queue IN_SERVICE |
| POST | `/appointments/{id}/complete` | DOCTOR | → COMPLETED, queue DONE |

Appointment = `{ id, hospital_id, hospital: {id,name}, patient: {id, name, phone}, doctor: {id, name, department_name}, department: {id,name}, clinic: {id,name}, date, start_time, end_time, status, booking_source, no_show, arrival_time?, consultation_start?, consultation_end?, cancellation_reason?, rescheduled_from_id?, superseded_by_id?, created_at }`.

Errors: 409 `SLOT_TAKEN`, 422 `SLOT_INVALID` / `OUTSIDE_SCHEDULE` / `IN_BREAK` / `IN_PAST` / `DAILY_LIMIT` / `PROFILE_INCOMPLETE`.

## Queues — `/queues`

| Method | Path | Who |
|---|---|---|
| GET | `/queues?department_id=&date=today` (default today) | staff; patients use `/queues/mine` |
| GET | `/queues/mine` | PATIENT — active queue entry for their appointment |
| POST | `/queues/walk-in` | RECEPTIONIST — `{ department_id, doctor_id?, patient: {full_name, phone, date_of_birth?, gender?} \| patient_id }` |
| POST | `/queue-entries/{id}/call` | NURSE, DOCTOR, RECEPTIONIST |
| POST | `/queue-entries/{id}/start` | DOCTOR (marks IN_SERVICE) |
| POST | `/queue-entries/{id}/complete` | DOCTOR, NURSE |
| POST | `/queue-entries/{id}/skip` | NURSE, RECEPTIONIST |

Queue view = `{ id, department: {id,name}, date, status, entries: [{ id, ticket_number, position, status: WAITING\|CALLED\|IN_SERVICE\|DONE\|SKIPPED, patient: {id,name}, appointment_id?, arrival_time, estimated_wait_minutes, doctor?: {id,name} }] }`.

## Notifications — `/notifications`

GET `/notifications?unread_only=` · POST `/{id}/read` · POST `/read-all`. Notification = `{ id, type, title, body, is_read, created_at, payload? }`.

## AI Assistant — `/ai` (PATIENT + staff)

| Method | Path | Notes |
|---|---|---|
| POST | `/ai/conversations` | `{ hospital_id? (patients) }` → conversation (hospital-bound forever) |
| GET | `/ai/conversations` | list own |
| GET | `/ai/conversations/{id}/messages` | message history |
| POST | `/ai/chat` | `{ conversation_id, message }` → ChatResponse (below) |

ChatResponse = `{ conversation_id, message: { id, role: "assistant", content, created_at }, tool_calls: [{ tool_name, status }], citations: [{ document_id, filename, page_number }]? , pending_action?: { action_id, action: "BOOK"|"CANCEL"|"RESCHEDULE", summary: {...}, expires_at }, emergency?: { level: "EMERGENCY", guidance, emergency_department?, emergency_phone? }, degraded?: true }`

- Mutating actions are **never** executed inside `/ai/chat`. The agent proposes → backend stores a pending action → UI shows Confirm/Cancel.
- `POST /ai/actions/{action_id}/confirm` → executes the validated tool → `{ appointment }`.
- `POST /ai/actions/{action_id}/cancel` → discards.
- Typing "yes" in chat also confirms only if the pending action exists (server-side check, not model-decided).
- `degraded: true` when Gemini is not configured/unavailable — core booking via normal endpoints still works.

## RAG — `/rag` (HOSPITAL_ADMIN, DEPARTMENT_MANAGER read)

| Method | Path | Notes |
|---|---|---|
| POST | `/rag/documents` | multipart: `file` (PDF), `document_type`, `version?` → doc row, async processing |
| GET | `/rag/documents?status=` | list hospital docs |
| DELETE | `/rag/documents/{id}` | soft delete |
| POST | `/rag/search` | `{ query, k?=4 }` → `{ results: [{ document_id, filename, page_number, chunk_index, score, content }], hospital_id }` — hospital-isolated |

Document = `{ id, filename, document_type, version, status: PENDING\|PROCESSING\|READY\|FAILED, page_count, size_bytes, error?, created_at }`.

## ML — `/ml` (staff with analytics access)

| Method | Path | Notes |
|---|---|---|
| POST | `/ml/no-show/{appointment_id}` | → `{ appointment_id, probability: 0.74, factors: [{ feature, impact, direction }] , model_version }` |
| GET | `/ml/demand?days=7&department_id=` | → `{ forecast: [{ date, department_id?, hours: [{ hour: 9, expected_patients: 12 }] }] }` |
| POST | `/ml/train` | `{ model: "no_show" }` (HOSPITAL_ADMIN) retrain on DB history → metrics |
| GET | `/ml/models` | model registry status + last metrics |

## Analytics — `/analytics` (staff; dept managers see own dept, admins see hospital)

GET `/analytics/overview?date=&date_from=&date_to=` → KPIs (today counts by status, avg wait, no-show rate 30d, active queue, appointments per department).
GET `/analytics/hospital-load?date_from=&date_to=&department_id=` → daily volumes.
GET `/analytics/waiting-time?department_id=&days=14` → avg wait/delay/consult per department.
GET `/analytics/utilization?days=14` → booked vs capacity per doctor.
GET `/analytics/bottlenecks` → `{ bottlenecks: [{ department, metrics: {...}, findings: ["avg wait 52m (45% above hospital average)"] }], generated_at }` — findings state observed metrics only, never invented causes.

## Recommendations — `/recommendations`

| Method | Path | Who |
|---|---|---|
| GET | `/recommendations?status=&department_id=` | DEPARTMENT_MANAGER (own dept), HOSPITAL_ADMIN |
| POST | `/recommendations/generate` | HOSPITAL_ADMIN — builds from demand + bottlenecks |
| POST | `/recommendations/{id}/approve` | manager/admin `{ note? }` — executes the validated action (e.g. add capacity session) |
| POST | `/recommendations/{id}/reject` | manager/admin `{ note }` |

Recommendation = `{ id, type, title, description, rationale, proposed_action: { type, params }, status, reviewed_by?, reviewed_at?, created_at }`.

## Audit — `/audit`

GET `/audit/logs?action=&user_id=&date_from=&date_to=&page=` — HOSPITAL_ADMIN (own hospital) / SYSTEM_ADMIN (all). Log = `{ id, user_id, user_email?, hospital_id, action, resource_type, resource_id, ip_address, details, created_at }`.
GET `/audit/ai?user_id=&tool=&status=&date_from=&date_to=&page=` — AI audit logs (same scoping).

## Automation — `/automation` (HOSPITAL_ADMIN)

GET `/automation/status` → `{ n8n_configured, last_event_at, recent_failures }` · GET `/automation/events?status=&page=` · POST `/automation/test` → fires a test event to n8n webhook (non-blocking, result logged).
Internal (called by n8n with `X-Webhook-Secret`): POST `/automation/trigger/reminder` `{ appointment_id }` → creates reminder notification.

## Admin — `/admin` (SYSTEM_ADMIN)

GET `/admin/health` → `{ database: ok, gemini_configured, n8n_configured, smtp_configured, websocket_clients, version }` · GET/PUT `/admin/settings` (platform config) · hospitals managed via `/hospitals`.

## Demo accounts (after seeding; password `Password@123!`)

- `sysadmin@pulseops.dev` — SYSTEM_ADMIN
- `admin.alshifa@pulseops.dev` — HOSPITAL_ADMIN @ Al-Shifa Medical City
- `manager.cardio.alshifa@pulseops.dev` — DEPARTMENT_MANAGER (Cardiology, Al-Shifa)
- `doctor.salem@pulseops.dev` — DOCTOR (Cardiology, Al-Shifa)
- `nurse.huda@pulseops.dev` — NURSE (Al-Shifa)
- `reception.karim@pulseops.dev` — RECEPTIONIST (Al-Shifa)
- `patient.sara@pulseops.dev` — PATIENT
- Hospitals seeded: Al-Shifa Medical City (Riyadh), Northgate General Hospital (Jeddah), Riverside Specialist Center (Dammam).
