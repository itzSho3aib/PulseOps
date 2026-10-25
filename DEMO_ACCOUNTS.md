# PulseOps — Demo / Trial Accounts

> **Shared password for every account below: `Password@123!`**
>
> Demo data is seeded by `python -m app.seed` from the `backend` directory.
> The trial quick-access buttons were removed from the login screen; use the
> credentials below directly.

## الحسابات الأساسية / Main accounts

| Role | الدور | Email | Notes |
|---|---|---|---|
| Patient | مريض | `patient.sara@pulseops.dev` | Wallet seeded, appointments, journey |
| Patient | مريض | `patient.mohammed@pulseops.dev` | Second patient for comparison |
| Doctor | طبيب | `doctor.youssef@pulseops.dev` | Al-Shifa International — Cardiology |
| Reception | استقبال | `reception.karim@pulseops.dev` | Al-Shifa International |
| Nurse | تمريض | `nurse.huda@pulseops.dev` | Al-Shifa International — vitals desk |
| Hospital admin | إدارة مستشفى | `admin.alshifa@pulseops.dev` | Team & roles, reports, operations |
| Department manager | مدير قسم | `manager.cardio.alshifa@pulseops.dev` | Cardiology department scope |
| System admin | مدير النظام | `sysadmin@pulseops.dev` | Multi-hospital platform admin |

## Other hospital demo staff / موظفو المستشفيات الأخرى

Use these to verify multi-tenant isolation and multi-hospital doctor context.

| Hospital | Admin | Reception | Nurse |
|---|---|---|---|
| Cairo General | `admin.cairo@pulseops.dev` | `reception.tamer@pulseops.dev` | `nurse.mariam@pulseops.dev` |
| Al-Shifa International | `admin.alshifa@pulseops.dev` | `reception.karim@pulseops.dev` / `reception.lina@pulseops.dev` | `nurse.huda@pulseops.dev` / `nurse.amal@pulseops.dev` |
| Nile Medical Center | `admin.nile@pulseops.dev` | `reception.omar@pulseops.dev` | `nurse.sara.m@pulseops.dev` |
| Alexandria Medical Group | `admin.alex@pulseops.dev` | `reception.ali@pulseops.dev` | `nurse.nour@pulseops.dev` |
| Giza Specialist Hospital | `admin.giza@pulseops.dev` | `reception.giza@pulseops.dev` | `nurse.giza@pulseops.dev` |
| Delta Care Hospital | `admin.delta@pulseops.dev` | `reception.delta@pulseops.dev` | `nurse.delta@pulseops.dev` |

## What to try

1. **Sign in as a patient** → swipe the hero ticket between multiple visits, open the QR pass, check the live queue, open **Journey**, **Wallet**, and **Profile** (dark mode + language).
2. **Book an appointment** → choose exactly one of two payment options: **Pay online by card (Stripe)** or **Pay at reception**. New bookings never auto-debit the wallet. If Stripe keys are not configured, the online option is clearly disabled and reception remains available.
3. **Pay at reception** → sign in as reception, open the appointment, choose **Collect payment** (cash or card). The patient receives an in-app notification immediately.
4. **Wrong doctor?** Open the appointment → **Refund**. Stripe payments go back to the card; wallet-era payments return to the wallet.
4. **Paid doctor chat** → from an appointment or the Journey tab, start a paid online consultation. The chat fee is deducted **before** the session starts.
5. **Doctor** → open the doctor console for today's queue, vitals, journey updates (transfer / left clinic), own consultation fee, and multi-hospital affiliations.
6. **Reception / nurse** → scan the patient QR, record blood pressure before the doctor, update patient location and rate the receptionist from the patient side.
7. **Admin** → promote a patient account to doctor/reception/admin from **Team & roles**, generate today's operational report, and export CSV.
8. **Notifications** → switch to Arabic and trigger a booking/queue update: in-app and OS notifications are rendered in Arabic from the stored payload.

## Promotion flow (admin)

`Admin dashboard → Team & roles → search by email → choose role + department → Save`.
The account keeps its patient profile; the new hospital role is added and the
next login opens the correct staff portal. For doctors, a `Doctor` roster row is
created automatically with the chosen department.

## Reset / reseed

```powershell
cd backend
python -m app.seed          # refuses if data exists
python -m scripts.migrate_engagement   # additive engagement tables + demo wallets
```

Database: `postgresql+psycopg://postgres@localhost:5433/pulseops`
