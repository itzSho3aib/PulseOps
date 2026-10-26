# PulseOps Premium Redesign Audit

Status legend: `[x]` audited, `[~]` implementation in progress, `[ ]` not yet revised.

This inventory was captured from the existing web application in `D:\pulseops`,
its FastAPI backend, and the independent Flutter application in
`D:\pulseops-flutter`. The existing server-side roles and routes are the source
of truth; no extra clinical permissions, medical records, billing, or tenant
features are assumed.

## Architecture and constraints

- [x] Web: React 18, TypeScript, Vite, Tailwind, React Router, TanStack Query, Recharts.
- [x] API: FastAPI, SQLAlchemy, PostgreSQL/pgvector, JWT access and refresh tokens, RBAC enforced by `permissions/registry.py`.
- [x] Mobile: Flutter, Riverpod, GoRouter, Dio, SharedPreferences, FL Chart.
- [x] Web supports Arabic/English, RTL/LTR, and theme persistence. Flutter supports Arabic/English and light/dark modes.
- [x] Existing appointment and queue workflows use server-side authorization and hospital scope.
- [x] Existing server check-in is appointment-ID based (`POST /appointments/{id}/check-in`); no linear barcode generation, barcode lookup, or barcode-scanner check-in endpoint exists.
- [x] The Flutter client contains offline/demo fallbacks and Liquid Glass widgets. Those are redesign risks because the premium brief prohibits Liquid Glass and requires live data to remain clearly distinguished from unavailable data.

## Existing web route inventory

### Public and authentication

- [x] `/`, `/landing`, `/home` — landing page and entry points.
- [x] `/platform`, `/solutions`, `/ai`, `/features`, `/about`, `/contact`, `/faq`, `/help`, `/privacy`, `/terms` — public product, trust, and support pages.
- [x] `/login`, `/register`, `/forgot-password`, `/reset-password` — authentication flows.
- [x] `/500`, `/maintenance`, `/403`, fallback not-found — operational/error states.

### Shared authenticated workflow

- [x] `/notifications`, `/profile` — all authenticated roles.
- [x] `/assistant` — AI assistant; workflow and server safety controls remain role-scoped.
- [x] `/queue` — staff queue board for doctor, receptionist, and nurse.

### Patient

- [x] `/` — patient dashboard, next appointment, queue summary, quick actions, notifications.
- [x] `/book` — hospital, department, doctor, date/time booking flow.
- [x] `/appointments` — upcoming/history, reschedule/cancel/check-in actions.
- [x] `/queues/mine` — live queue and patient self-check-in.
- [x] `/hospitals` — hospital discovery.
- [ ] Add compact/expanded authentic linear barcode on the dashboard and patient identity API.

### Doctor

- [x] `/` — doctor dashboard and today’s schedule.
- [x] `/upcoming` — upcoming appointments.
- [x] `/stats` — operational/doctor statistics.
- [x] `/queue` — queue operations allowed by existing role permissions.

### Receptionist

- [x] `/` and aliases `/today`, `/reception` — reception desk, today’s appointment list, check-in, walk-ins.
- [x] `/walk-ins` — walk-in registration form/workflow.
- [x] `/appointments/new` — staff booking form.
- [ ] Add scanner-focused barcode lookup, eligibility preview, manual fallback, and confirmed check-in journey.

### Nurse

- [x] `/` and `/arrivals` alias — arrivals/triage workflow.
- [x] `/queue` — permitted queue management.

### Department manager

- [x] `/` — department overview.
- [x] `/analytics`, `/no-show` — analytics and no-show data.
- [x] `/forecast`, `/bottlenecks`, `/recommendations` — manager/admin shared operational tools.

### Hospital administrator

- [x] `/` — hospital overview.
- [x] `/departments`, `/doctors`, `/clinics`, `/schedules`, `/users` — catalog and access administration.
- [x] `/rag`, `/audit/ai`, `/automation`, `/settings` — RAG, AI audit, automation, and hospital configuration.
- [x] `/forecast`, `/bottlenecks`, `/recommendations` — operating insight tools.

### System administrator / platform administrator

- [x] `/` — platform dashboard.
- [x] `/hospitals-admin`, `/users`, `/health`, `/audit`, `/ai-usage` — multi-hospital platform administration and audit/health tools.
- [x] There is no separate `SUPER_ADMIN` role or separate portal in the repository. `SYSTEM_ADMIN` is the existing platform-level administrator and must remain distinct from hospital administration without inventing a new role.

## Existing Flutter route inventory

- [x] Authentication: `/login`, `/register`, `/verify-email`, `/verify-sms`, `/forgot-password`.
- [x] Application shell: `/dashboard`, `/queue`, `/queue-board`, `/appointments`, `/book`, `/ai-assistant`, `/doctor`, `/settings`.
- [x] System administration: `/ai-telemetry`, plus role-selected `SystemAdminDashboardScreen` under `/dashboard`.
- [x] Role-selected dashboards: patient, doctor, receptionist, nurse, department manager, hospital admin, system admin.
- [x] Existing shared components: buttons, fields, badges, statistic cards, theming, localization, responsive helpers, navigation shell.
- [ ] Replace Liquid Glass treatment with shared premium healthcare surfaces and remove unsupported/mock operational claims.
- [ ] Bring appointment, queue, patient identity, barcode, and reception scan flows onto the real API contract.

## Functional and security checklist

- [x] Audit existing check-in rules: patient ownership or `checkin:perform`, correct hospital scope, valid appointment status, date/time checks, duplicate-entry avoidance.
- [ ] Implement barcode token format backed by a stable patient-facing identifier; do not encode diagnoses, medical records, or raw database internals.
- [ ] Add a hospital-scoped barcode lookup endpoint requiring receptionist/nurse/admin check-in permission.
- [ ] Add a confirmable scanner input flow that calls the existing check-in service only after server eligibility validation.
- [ ] Ensure barcode and scanner responses are audited and use tenant scope.
- [ ] Verify wide and narrow web breakpoints: 320, 360, 390, 430, 768, 1024, 1280, 1440 CSS px.
- [ ] Verify Flutter layouts, logout, Arabic/English, and light/dark themes without generated/mock clinical content.

## Available verification commands

- [x] Web: `npm.cmd run build` from `D:\pulseops\web`.
- [x] Backend: `python -m pytest tests/unit`; integration tests need PostgreSQL/pgvector.
- [x] Flutter: `flutter analyze` and `flutter test` from `D:\pulseops-flutter`.

