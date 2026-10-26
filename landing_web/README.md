# PulseOps Web

Production frontend for **PulseOps** — an AI hospital operations platform. Built with React 18, TypeScript 5 (strict), Vite 5, Tailwind CSS 3.4, React Router 6, TanStack Query v5 and Recharts 2.

## Run (development)

```bash
npm install
npm run dev        # http://localhost:5173
```

The dev server proxies `/api` (including the WebSocket `/api/v1/ws`) to the backend at `http://localhost:8000`. Start the backend first (see the repo root README / docker-compose).

Other scripts:

```bash
npm run build      # type-check (tsc --noEmit) + production bundle into dist/
npm run preview    # serve the production build locally
npm run typecheck  # only the TypeScript check
```

## Environment

| Variable | Default | Purpose |
| --- | --- | --- |
| `VITE_API_BASE_URL` | `/api/v1` | REST base. In dev, requests go through the Vite proxy. Set an absolute URL (`https://host/api/v1`) to point at another origin; the WebSocket URL is derived from it automatically. |

## Docker

```bash
docker build -t pulseops-web .
docker run -p 8080:80 pulseops-web
```

Multi-stage: `node:20-alpine` build → `nginx:alpine`. The bundled `nginx.conf` serves the SPA with a fallback to `index.html`, proxies `/api/` to `backend:8000`, and upgrades WebSocket traffic on `/api/v1/ws`. Pass `--build-arg VITE_API_BASE_URL=/api/v1` to override the API base at build time.

## Demo credentials

Password for all seeded accounts: **`Password@123!`**

| Email | Role |
| --- | --- |
| `sysadmin@pulseops.dev` | System Admin |
| `admin.alshifa@pulseops.dev` | Hospital Admin (Al-Shifa Medical City) |
| `manager.cardio.alshifa@pulseops.dev` | Department Manager (Cardiology) |
| `doctor.salem@pulseops.dev` | Doctor (Cardiology) |
| `nurse.huda@pulseops.dev` | Nurse |
| `reception.karim@pulseops.dev` | Receptionist |
| `patient.sara@pulseops.dev` | Patient |

Seeded hospitals: Al-Shifa Medical City (Riyadh), Northgate General Hospital (Jeddah), Riverside Specialist Center (Dammam).

## What's inside

- `src/api/` — typed endpoint functions for every endpoint in `docs/API.md`, built on a fetch wrapper that understands the `{ success, data, error }` envelope, attaches the Bearer token from `localStorage["pulseops.auth"]`, silently refreshes once on `401 TOKEN_EXPIRED` and replays, and throws `ApiError { code, message, details, status }`.
- `src/auth/AuthContext.tsx` — login / register / logout / refresh, hospital switcher (`/auth/switch-hospital`), roles + permissions, doctor profile scoping.
- `src/hooks/useQueueLive.ts` — WebSocket with reconnect backoff; invalidates queue/appointment query caches on live events.
- `src/components/ui/` — hand-rolled Tailwind component library (button, card, input/select/textarea, dialog with focus trap, confirm dialog, table, badge, toasts, skeleton, alert, tabs, empty state) + inline SVG icons.
- `src/layouts/AppLayout.tsx` — responsive sidebar (role-based items), topbar with notifications bell (60s polling), hospital switcher and user menu.
- Role dashboards: patient (booking wizard, appointments, AI assistant + FAB, live queue), doctor (today/upcoming/stats), receptionist (today ops, walk-ins, new appointment), nurse (arrivals), department manager (KPIs, forecast, no-show predictions, bottlenecks, recommendations), hospital admin (CRUD, schedules, users, RAG, AI audit, automation, settings), system admin (hospitals, users, health, audit, AI usage).

## Accessibility & responsiveness

Labeled form fields, visible focus states, ARIA attributes on dialogs/menus/tabs, keyboard dismissal (Escape) and a basic focus trap; layouts verified down to 375px.
