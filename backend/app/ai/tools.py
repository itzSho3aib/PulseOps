"""AI tools. The LLM can only REQUEST these; every call passes through
execute_tool(), which re-validates: authenticated actor → hospital scope →
permissions → business rules. Tool results are structured dicts, never raw text.

Mutating tools never execute inside the agent loop — they create a pending
AiToolCall that only the explicit user confirmation endpoint can execute.
"""
import logging
import uuid
from datetime import date, datetime, time, timedelta, timezone
from typing import Any, Dict, List, Optional

from sqlalchemy import or_
from sqlalchemy.orm import Session

from app.ai.gemini_client import AiUnavailableError
from app.core.exceptions import AppError, PermissionDeniedError
from app.models.ai import AiToolCall
from app.models.appointments import Appointment
from app.models.enums import BookingSource, RoleEnum
from app.models.hospital import Department, Hospital
from app.models.people import Doctor, Patient
from app.services import appointment_service  # noqa: F401
from app.services import catalog as catalog_service
from app.services import doctors_service, hospitals, schedule_service
from app.services.serializers import appointment_out, doctor_out

logger = logging.getLogger("pulseops.ai.tools")

CONFIRMATION_TOOLS = {"create_booking_request", "cancel_appointment", "cancel_all_appointments", "reschedule_appointment", "check_in_appointment"}

TOOL_SCHEMAS = [
    {"name": "search_departments", "description": "List hospital departments with descriptions",
     "parameters": {"type": "OBJECT", "properties": {}}},
    {"name": "search_doctors", "description": "Search doctors across the service network, optionally by department or hospital name. Returns exact doctor UUIDs and hospital names.",
     "parameters": {"type": "OBJECT", "properties": {
         "department_name": {"type": "STRING"},
         "search": {"type": "STRING"},
         "hospital_name": {"type": "STRING"},
     }}},
    {"name": "get_available_slots", "description": "Get real available appointment slots for a doctor on a date (YYYY-MM-DD)",
     "parameters": {"type": "OBJECT", "properties": {
         "doctor_id": {"type": "STRING"},
         "date": {"type": "STRING"},
     }, "required": ["doctor_id", "date"]}},
    {"name": "get_patient_appointments", "description": "List the patient's appointments. Always returns upcoming appointments (today onwards) first.",
     "parameters": {"type": "OBJECT", "properties": {
         "status": {"type": "STRING", "description": "Optional filter by status e.g. BOOKED, CONFIRMED, ARRIVED"},
         "include_past": {"type": "BOOLEAN", "description": "Set to true to include past/completed appointments. Defaults to false."},
     }}},
    {"name": "get_hospital_policies", "description": "Search hospital policy documents (RAG) — call before answering policy questions",
     "parameters": {"type": "OBJECT", "properties": {
         "query": {"type": "STRING"},
     }, "required": ["query"]}},
    {"name": "get_hospital_information", "description": "Get hospital general information (address, phone, settings). Patients may name any hospital in the service network.",
     "parameters": {"type": "OBJECT", "properties": {
         "hospital_name": {"type": "STRING"},
     }}},
    {"name": "create_booking_request", "description": "PREPARE a booking for user confirmation. Do NOT book yet.",
     "parameters": {"type": "OBJECT", "properties": {
         "doctor_id": {"type": "STRING"},
         "date": {"type": "STRING"},
         "start_time": {"type": "STRING", "description": "HH:MM"},
     }, "required": ["doctor_id", "date", "start_time"]}},
    {"name": "cancel_appointment", "description": "PREPARE a cancellation of a single appointment for user confirmation. Requires appointment_id.",
     "parameters": {"type": "OBJECT", "properties": {
         "appointment_id": {"type": "STRING"},
         "reason": {"type": "STRING"},
     }, "required": ["appointment_id"]}},
    {"name": "cancel_all_appointments", "description": "PREPARE cancelling ALL upcoming active appointments for the patient for user confirmation. Use whenever the patient asks to cancel all their appointments or bookings.",
     "parameters": {"type": "OBJECT", "properties": {
         "reason": {"type": "STRING", "description": "Optional cancellation reason"},
     }}},
    {"name": "reschedule_appointment", "description": "PREPARE a reschedule for user confirmation.",
     "parameters": {"type": "OBJECT", "properties": {
         "appointment_id": {"type": "STRING"},
         "date": {"type": "STRING"},
         "start_time": {"type": "STRING"},
     }, "required": ["appointment_id", "date", "start_time"]}},
    {"name": "check_in_appointment", "description": "PREPARE check-in / attendance confirmation for the patient's appointment (today or upcoming within 48 hours) so they can get their queue ticket and join the clinic queue. Requires appointment_id.",
     "parameters": {"type": "OBJECT", "properties": {
         "appointment_id": {"type": "STRING"},
     }, "required": ["appointment_id"]}},
    {"name": "get_queue_status", "description": "Get current clinic queue status. If caller is a doctor, returns doctor's clinic queue.",
     "parameters": {"type": "OBJECT", "properties": {}}},
    {"name": "get_doctor_appointments", "description": "For doctors and staff: list appointments from doctor schedule. Can filter by date (YYYY-MM-DD or 'today'), date range (from_date to to_date), or status ('CANCELLED', 'BOOKED', 'CONFIRMED', 'WAITING', 'COMPLETED', 'ALL'). Always returns patient names, appointment date, time, phone, and status.",
     "parameters": {"type": "OBJECT", "properties": {
         "date": {"type": "STRING", "description": "Optional single date YYYY-MM-DD or 'today'"},
         "from_date": {"type": "STRING", "description": "Optional start date YYYY-MM-DD"},
         "to_date": {"type": "STRING", "description": "Optional end date YYYY-MM-DD"},
         "status": {"type": "STRING", "description": "Optional status filter e.g. CANCELLED, BOOKED, CONFIRMED, ALL"},
         "doctor_id": {"type": "STRING", "description": "Optional doctor UUID"},
     }}},
    {"name": "get_doctor_queue", "description": "For doctors: get the live clinic queue for this doctor today. Returns patients currently waiting, in consultation, ticket numbers, positions, and average wait time.",
     "parameters": {"type": "OBJECT", "properties": {}}},
]

READ_TOOLS = {
    "search_departments", "search_doctors", "get_available_slots",
    "get_patient_appointments", "get_hospital_policies", "get_hospital_information",
    "get_queue_status", "get_doctor_appointments", "get_doctor_queue",
}


class ToolContext:
    """Everything a tool needs, bound to the authenticated actor."""

    def __init__(self, db: Session, actor, hospital_id: uuid.UUID, conversation_id: uuid.UUID):
        self.db = db
        self.actor = actor
        self.hospital_id = hospital_id
        self.conversation_id = conversation_id
        # Patients using the public assistant can discover and book doctors at
        # any active hospital. Staff remain strictly scoped to their hospital.
        self.cross_hospital = bool(
            not getattr(actor, "hospital_role", None)
            and RoleEnum.PATIENT.value in set(getattr(actor, "global_roles", set()))
        )


# ---------------- read tools ----------------

def search_departments(ctx: ToolContext, **kwargs) -> dict:
    if ctx.cross_hospital:
        rows = (
            ctx.db.query(Department)
            .join(Hospital, Department.hospital_id == Hospital.id)
            .filter(
                Hospital.is_active.is_(True),
                Department.is_active.is_(True),
                Department.deleted_at.is_(None),
            )
            .order_by(Hospital.name, Department.name)
            .all()
        )
        return {"departments": [
            {
                "id": str(d.id),
                "name": d.name,
                "code": d.code,
                "description": d.description,
                "hospital_id": str(d.hospital_id),
                "hospital_name": d.hospital.name if d.hospital else None,
            }
            for d in rows
        ]}
    departments = catalog_service.list_departments(ctx.db, ctx.hospital_id)
    return {"departments": [
        {"id": d["id"], "name": d["name"], "code": d["code"], "description": d["description"]}
        for d in departments
    ]}


AR_EN_DEPTS = {
    "قلب": "Cardiology",
    "جلدية": "Dermatology",
    "جلديه": "Dermatology",
    "عظام": "Orthopedics",
    "أطفال": "Pediatrics",
    "اطفال": "Pediatrics",
    "باطنة": "General Medicine",
    "باطنه": "General Medicine",
    "عام": "General Medicine",
    "أنف": "Ear, Nose and Throat",
    "انف": "Ear, Nose and Throat",
    "أذن": "Ear, Nose and Throat",
    "اذن": "Ear, Nose and Throat",
    "مخ": "Neurology",
    "أعصاب": "Neurology",
    "اعصاب": "Neurology",
    "عيون": "Ophthalmology",
    "رمد": "Ophthalmology",
}


def search_doctors(ctx: ToolContext, department_name: Optional[str] = None,
                   search: Optional[str] = None, hospital_name: Optional[str] = None,
                   **kwargs) -> dict:
    target_department = None
    if department_name:
        dep_clean = department_name.strip()
        dep_en = None
        for ar, en in AR_EN_DEPTS.items():
            if ar in dep_clean:
                dep_en = en
                break
        target_department = (dep_en or dep_clean).lower()

    if ctx.cross_hospital:
        result = doctors_service.list_doctors(
            ctx.db, None, search=search, page=1, page_size=100
        )
        items = result["items"]
        if target_department:
            items = [
                d for d in items
                if target_department in ((d.get("department") or {}).get("name") or "").lower()
            ]
        if hospital_name:
            hospital_clean = hospital_name.strip().lower()
            items = [
                d for d in items
                if hospital_clean in ((d.get("hospital") or {}).get("name") or "").lower()
                or ((d.get("hospital") or {}).get("name") or "").lower() in hospital_clean
            ]
        if not items:
            return {
                "doctors": [],
                "note": "No matching doctors in the service network.",
            }
        return {"doctors": [
            {
                "id": d["id"],
                "name": d["name"],
                "title": d["title"],
                "department": (d["department"] or {}).get("name"),
                "hospital_id": d.get("hospital_id"),
                "hospital_name": (d.get("hospital") or {}).get("name"),
            }
            for d in items[:12]
        ]}

    department_id = None
    if target_department:
        department = (
            ctx.db.query(Department)
            .filter(Department.hospital_id == ctx.hospital_id,
                    Department.name.ilike(f"%{target_department}%"))
            .first()
        )
        if department is None:
            return {"doctors": [], "note": f"No department matching '{department_name}'."}
        department_id = department.id
    result = doctors_service.list_doctors(
        ctx.db, ctx.hospital_id, department_id=department_id, search=search, page=1, page_size=8
    )
    return {"doctors": [
        {"id": d["id"], "name": d["name"], "title": d["title"],
         "department": (d["department"] or {}).get("name"),
         "hospital_id": d.get("hospital_id"),
         "hospital_name": (d.get("hospital") or {}).get("name")}
        for d in result["items"]
    ]}


def get_available_slots(ctx: ToolContext, doctor_id: str, date: str, **kwargs) -> dict:
    from datetime import datetime as dt
    try:
        day = dt.strptime(date, "%Y-%m-%d").date()
    except ValueError:
        return {"error": "Invalid date format, expected YYYY-MM-DD."}
    doctor = doctors_service.get_doctor_entity(
        ctx.db, doctor_id, hospital_id=None if ctx.cross_hospital else ctx.hospital_id
    )
    if not ctx.cross_hospital and doctor.hospital_id != ctx.hospital_id:
        return {"error": "Doctor not found in this hospital."}
    slots = schedule_service.generate_slots(ctx.db, doctor, day)
    available = [s for s in slots if s["available"]]
    return {
        "doctor_id": str(doctor.id),
        "doctor_name": doctor.user.full_name,
        "hospital_id": str(doctor.hospital_id),
        "hospital_name": doctor.department.hospital.name
        if doctor.department and doctor.department.hospital else None,
        "date": day.isoformat(),
        "available_slots": available[:12],
        "total_available": len(available),
    }


def get_patient_appointments(
    ctx: ToolContext,
    status: Optional[str] = None,
    include_past: bool = False,
    **kwargs,
) -> dict:
    patient = ctx.db.query(Patient).filter(Patient.user_id == ctx.actor.user_id).first()
    if patient is None:
        actor_roles = set(getattr(ctx.actor, "roles", set()))
        if getattr(ctx.actor, "hospital_role", None):
            actor_roles.add(ctx.actor.hospital_role)
        if "DOCTOR" in actor_roles:
            return get_doctor_appointments(ctx, status=status, **kwargs)
        return {"appointments": [], "upcoming_count": 0, "total": 0}

    today = date.today()
    base_query = ctx.db.query(Appointment).filter(
        Appointment.patient_id == patient.id,
        Appointment.status.notin_(["RESCHEDULED", "CANCELLED"]),
    )
    if status:
        base_query = base_query.filter(Appointment.status == status)

    # 1. Always prioritize upcoming/active appointments (today onwards), ordered soonest first
    upcoming_rows = (
        base_query.filter(Appointment.appointment_date >= today)
        .order_by(Appointment.appointment_date.asc(), Appointment.start_time.asc())
        .limit(20)
        .all()
    )

    # 2. If include_past requested or no upcoming appointments exist, fetch recent past appointments (most recent first)
    past_rows = []
    if include_past or not upcoming_rows:
        limit_past = 10 if include_past else 5
        past_rows = (
            base_query.filter(Appointment.appointment_date < today)
            .order_by(Appointment.appointment_date.desc(), Appointment.start_time.desc())
            .limit(limit_past)
            .all()
        )

    rows = upcoming_rows + past_rows

    return {
        "appointments": [
            {
                "appointment_id": str(a.id),
                "doctor": a.doctor.user.full_name if a.doctor and a.doctor.user else None,
                "department": a.doctor.department.name if a.doctor and a.doctor.department else None,
                "date": str(a.appointment_date),
                "start_time": str(a.start_time)[:5],
                "status": a.status,
                "is_upcoming": a.appointment_date >= today,
                "is_today": a.appointment_date == today,
                "is_cancellable": a.status in ["BOOKED", "CONFIRMED"] and a.appointment_date >= today,
            }
            for a in rows
        ],
        "upcoming_count": len(upcoming_rows),
        "total_returned": len(rows),
        "today": today.isoformat(),
    }


def get_hospital_policies(ctx: ToolContext, query: str, **kwargs) -> dict:
    from app.ai.rag import search_or_empty
    result = search_or_empty(ctx.db, ctx.hospital_id, query, k=4)
    return {
        "found": bool(result["results"]),
        "results": [
            {"filename": r["filename"], "page_number": r["page_number"],
             "content": r["content"][:700], "score": r["score"],
             "injection_flagged": r["injection_flagged"]}
            for r in result["results"]
        ],
        "degraded": not bool(result["results"]),
    }


def get_hospital_information(ctx: ToolContext, hospital_name: Optional[str] = None,
                             **kwargs) -> dict:
    hospital = None
    if ctx.cross_hospital and hospital_name:
        hospital = (
            ctx.db.query(Hospital)
            .filter(
                Hospital.is_active.is_(True),
                Hospital.name.ilike(f"%{hospital_name.strip()}%"),
            )
            .first()
        )
        if hospital is None:
            return {"error": f"No active hospital matching '{hospital_name}'."}
    if hospital is None:
        hospital = hospitals.get_hospital_entity(ctx.db, ctx.hospital_id)
    return {
        "name": hospital.name, "address": hospital.address, "city": hospital.city,
        "phone": hospital.phone, "email": hospital.email,
        "settings": hospital.settings or {},
    }


def get_queue_status(ctx: ToolContext, **kwargs) -> dict:
    actor_roles = set(getattr(ctx.actor, "roles", set()))
    if getattr(ctx.actor, "hospital_role", None):
        actor_roles.add(ctx.actor.hospital_role)
    if "DOCTOR" in actor_roles:
        return get_doctor_queue(ctx, **kwargs)

    from app.services.queue_service import my_queue_entry
    entry_out = my_queue_entry(ctx.db, ctx.actor)
    if not entry_out:
        patient = ctx.db.query(Patient).filter(Patient.user_id == ctx.actor.user_id).first()
        today = date.today()
        today_appt = (
            ctx.db.query(Appointment)
            .filter(
                Appointment.patient_id == patient.id,
                Appointment.appointment_date == today,
                Appointment.status.in_(["BOOKED", "CONFIRMED"]),
            )
            .first()
            if patient
            else None
        )
        if today_appt:
            doc_name = today_appt.doctor.user.full_name if today_appt.doctor and today_appt.doctor.user else "your doctor"
            dept_name = today_appt.doctor.department.name if today_appt.doctor and today_appt.doctor.department else "the clinic"
            return {
                "in_queue": False,
                "has_today_appointment": True,
                "appointment_id": str(today_appt.id),
                "doctor": doc_name,
                "department": dept_name,
                "start_time": today_appt.start_time.isoformat()[:5],
                "message": f"You have an appointment today with Dr. {doc_name} at {today_appt.start_time.isoformat()[:5]}. You can check in directly on the website or ask me to check you in to get your queue ticket.",
            }
        return {"in_queue": False, "message": "You are not currently in any clinic waiting line."}
    return {
        "in_queue": True,
        "ticket_number": entry_out.get("ticket_number"),
        "position": entry_out.get("position"),
        "people_ahead": entry_out.get("people_ahead"),
        "status": entry_out.get("status"),
        "estimated_wait_minutes": entry_out.get("estimated_wait_minutes"),
        "doctor": entry_out.get("doctor", {}).get("name") if entry_out.get("doctor") else None,
        "department": entry_out.get("department", {}).get("name") if entry_out.get("department") else None,
        "queue_entry": entry_out,
    }


def get_doctor_appointments(
    ctx: ToolContext,
    date: Optional[str] = None,
    from_date: Optional[str] = None,
    to_date: Optional[str] = None,
    status: Optional[str] = None,
    doctor_id: Optional[str] = None,
    limit: int = 50,
    **kwargs,
) -> dict:
    from datetime import date as dt_date, datetime as dt_datetime, timedelta
    today = dt_date.today()

    target_doctor = None
    if doctor_id:
        try:
            target_doctor = doctors_service.get_doctor_entity(ctx.db, doctor_id, hospital_id=ctx.hospital_id)
        except Exception:
            target_doctor = None

    if not target_doctor:
        target_doctor = (
            ctx.db.query(Doctor)
            .filter(
                Doctor.user_id == ctx.actor.user_id,
                Doctor.hospital_id == ctx.hospital_id,
                Doctor.deleted_at.is_(None),
            )
            .first()
        )
        if not target_doctor:
            target_doctor = (
                ctx.db.query(Doctor)
                .filter(
                    Doctor.user_id == ctx.actor.user_id,
                    Doctor.deleted_at.is_(None),
                )
                .first()
            )

    if not target_doctor:
        return {
            "error": "No doctor record found for this user in this hospital.",
            "appointments": [],
            "total_count": 0,
        }

    query = ctx.db.query(Appointment).filter(
        Appointment.doctor_id == target_doctor.id,
    )

    def _parse_d(d_str: str) -> Optional[dt_date]:
        if not d_str:
            return None
        s = d_str.strip().lower()
        if s == "today":
            return today
        if s == "tomorrow":
            return today + timedelta(days=1)
        if s == "yesterday":
            return today - timedelta(days=1)
        try:
            return dt_datetime.strptime(s, "%Y-%m-%d").date()
        except ValueError:
            return None

    parsed_single = _parse_d(date) if date else None
    parsed_from = _parse_d(from_date) if from_date else None
    parsed_to = _parse_d(to_date) if to_date else None

    if parsed_single:
        query = query.filter(Appointment.appointment_date == parsed_single)
    else:
        if parsed_from:
            query = query.filter(Appointment.appointment_date >= parsed_from)
        if parsed_to:
            query = query.filter(Appointment.appointment_date <= parsed_to)

    if status:
        st_clean = status.strip().upper()
        if st_clean != "ALL":
            if st_clean in ["CANCELLED", "CANCELED"]:
                query = query.filter(Appointment.status == "CANCELLED")
            elif st_clean in ["ACTIVE", "UPCOMING", "BOOKED"]:
                query = query.filter(Appointment.status.in_(["BOOKED", "CONFIRMED", "ARRIVED", "WAITING", "IN_CONSULTATION"]))
            elif st_clean in ["COMPLETED", "DONE"]:
                query = query.filter(Appointment.status == "COMPLETED")
            else:
                query = query.filter(Appointment.status == st_clean)

    rows = query.order_by(Appointment.appointment_date.asc(), Appointment.start_time.asc()).limit(limit).all()

    appt_items = []
    for a in rows:
        p_name = a.patient.user.full_name if a.patient and a.patient.user else "Patient"
        p_phone = a.patient.user.phone if a.patient and a.patient.user else None
        appt_items.append({
            "appointment_id": str(a.id),
            "patient_name": p_name,
            "patient_phone": p_phone,
            "date": str(a.appointment_date),
            "start_time": str(a.start_time)[:5],
            "end_time": str(a.end_time)[:5] if a.end_time else None,
            "status": a.status,
            "is_cancelled": a.status == "CANCELLED",
            "is_today": a.appointment_date == today,
            "is_upcoming": a.appointment_date >= today,
            "department": target_doctor.department.name if target_doctor.department else None,
        })

    cancelled_items = [item for item in appt_items if item["is_cancelled"]]
    active_items = [item for item in appt_items if item["status"] in ["BOOKED", "CONFIRMED", "ARRIVED", "WAITING", "IN_CONSULTATION"]]
    today_items = [item for item in appt_items if item["is_today"]]

    return {
        "doctor_name": target_doctor.user.full_name,
        "department": target_doctor.department.name if target_doctor.department else None,
        "total_returned": len(appt_items),
        "cancelled_count": len(cancelled_items),
        "active_count": len(active_items),
        "today_count": len(today_items),
        "appointments": appt_items,
        "cancelled_appointments": cancelled_items,
    }


def get_doctor_queue(ctx: ToolContext, **kwargs) -> dict:
    from app.models.queue import Queue, QueueEntry
    from datetime import date as dt_date
    today = dt_date.today()

    target_doctor = (
        ctx.db.query(Doctor)
        .filter(
            Doctor.user_id == ctx.actor.user_id,
            Doctor.hospital_id == ctx.hospital_id,
            Doctor.deleted_at.is_(None),
        )
        .first()
    )
    if not target_doctor:
        target_doctor = (
            ctx.db.query(Doctor)
            .filter(
                Doctor.user_id == ctx.actor.user_id,
                Doctor.deleted_at.is_(None),
            )
            .first()
        )

    if not target_doctor:
        return {"error": "Doctor profile not found.", "queue_entries": []}

    entries = (
        ctx.db.query(QueueEntry)
        .join(Queue)
        .filter(
            Queue.queue_date == today,
            or_(
                QueueEntry.doctor_id == target_doctor.id,
                Queue.department_id == target_doctor.department_id,
            ),
        )
        .order_by(QueueEntry.position.asc(), QueueEntry.ticket_number.asc())
        .all()
    )

    waiting = []
    in_consultation = []
    completed = []
    for e in entries:
        p_name = e.patient.user.full_name if e.patient and e.patient.user else "Patient"
        p_phone = e.patient.user.phone if e.patient and e.patient.user else None
        item = {
            "ticket_number": e.ticket_number,
            "position": e.position,
            "status": e.status,
            "patient_name": p_name,
            "patient_phone": p_phone,
            "estimated_wait_minutes": e.estimated_wait_minutes,
            "arrival_time": e.arrival_time.strftime("%H:%M") if e.arrival_time else None,
        }
        if e.status == "WAITING":
            waiting.append(item)
        elif e.status in ["IN_CONSULTATION", "CALLED"]:
            in_consultation.append(item)
        elif e.status in ["DONE", "COMPLETED"]:
            completed.append(item)

    return {
        "doctor_name": target_doctor.user.full_name,
        "department": target_doctor.department.name if target_doctor.department else None,
        "queue_date": str(today),
        "total_patients_today": len(entries),
        "waiting_count": len(waiting),
        "in_consultation_count": len(in_consultation),
        "completed_count": len(completed),
        "currently_waiting": waiting,
        "in_consultation": in_consultation,
        "next_patient": waiting[0] if waiting else None,
    }


READ_TOOL_FUNCTIONS = {
    "search_departments": search_departments,
    "search_doctors": search_doctors,
    "get_available_slots": get_available_slots,
    "get_patient_appointments": get_patient_appointments,
    "get_hospital_policies": get_hospital_policies,
    "get_hospital_information": get_hospital_information,
    "get_queue_status": get_queue_status,
    "get_doctor_appointments": get_doctor_appointments,
    "get_doctor_queue": get_doctor_queue,
}


# ---------------- mutating tools (prepare-only) ----------------

def _patient_for_actor(ctx: ToolContext) -> Patient:
    patient = ctx.db.query(Patient).filter(Patient.user_id == ctx.actor.user_id).first()
    if patient is None:
        raise AppError("Only patients can prepare booking actions here.", code="PROFILE_INCOMPLETE")
    return patient


def prepare_booking(ctx: ToolContext, doctor_id: str, date: str, start_time: str, **kwargs) -> dict:
    from datetime import datetime as dt
    try:
        doctor = doctors_service.get_doctor_entity(
            ctx.db, doctor_id, hospital_id=None if ctx.cross_hospital else ctx.hospital_id
        )
    except Exception:
        # Fallback: check recent tool calls in this conversation for the most recently queried doctor
        from app.models.ai import AiAuditLog
        last_audit = (
            ctx.db.query(AiAuditLog)
            .filter(
                AiAuditLog.conversation_id == ctx.conversation_id,
                AiAuditLog.tool_requested.in_(["get_available_slots", "search_doctors"]),
            )
            .order_by(AiAuditLog.created_at.desc())
            .first()
        )
        fallback_doctor = None
        if last_audit and last_audit.tool_arguments:
            doc_arg = last_audit.tool_arguments.get("doctor_id")
            if doc_arg:
                try:
                    fallback_doctor = doctors_service.get_doctor_entity(
                        ctx.db, doc_arg,
                        hospital_id=None if ctx.cross_hospital else ctx.hospital_id,
                    )
                except Exception:
                    pass
        if fallback_doctor:
            doctor = fallback_doctor
        else:
            raise

    if not ctx.cross_hospital and doctor.hospital_id != ctx.hospital_id:
        raise PermissionDeniedError("Doctor not found in this hospital.")
    try:
        day = dt.strptime(date, "%Y-%m-%d").date()
    except ValueError:
        raise AppError("Invalid date format, expected YYYY-MM-DD.", code="VALIDATION_ERROR")
    try:
        from app.schemas.appointments import _parse_flexible_time
        start = _parse_flexible_time(start_time)
        if not isinstance(start, time):
            start = time.fromisoformat(str(start_time).strip())
    except Exception:
        raise AppError("Invalid time format, expected HH:MM.", code="VALIDATION_ERROR")
    end = appointment_service._grid_end_time(ctx.db, doctor, day, start)
    # validate now so the confirmation card is never for an invalid slot
    schedule_service.validate_slot_bookable(ctx.db, doctor, day, start, end)
    appointment_service._assert_slot_free(ctx.db, doctor.id, day, start, end)
    return {
        "action": "BOOK",
        "summary": {
            "doctor_id": str(doctor.id), "doctor_name": doctor.user.full_name,
            "department_name": doctor.department.name if doctor.department else None,
            "hospital_id": str(doctor.hospital_id),
            "hospital_name": doctor.department.hospital.name
            if doctor.department and doctor.department.hospital else None,
            "date": day.isoformat(), "start_time": start.isoformat()[:5],
            "end_time": end.isoformat()[:5],
        },
    }


def prepare_cancel(ctx: ToolContext, appointment_id: str, reason: Optional[str] = None, **kwargs) -> dict:
    patient = _patient_for_actor(ctx)
    appointment = None
    try:
        appointment = appointment_service.get_appointment_entity(ctx.db, appointment_id)
    except Exception:
        upcoming = (
            ctx.db.query(Appointment)
            .filter(
                Appointment.patient_id == patient.id,
                Appointment.status.in_(["BOOKED", "CONFIRMED"]),
                Appointment.appointment_date >= date.today(),
            )
            .order_by(Appointment.appointment_date.asc(), Appointment.start_time.asc())
            .all()
        )
        clean_id = str(appointment_id).strip()
        if clean_id.isdigit():
            idx = int(clean_id) - 1
            if 0 <= idx < len(upcoming):
                appointment = upcoming[idx]
        if appointment is None and len(upcoming) == 1:
            appointment = upcoming[0]
        if appointment is None:
            from app.models.ai import AiMessage
            recent_msgs = (
                ctx.db.query(AiMessage)
                .filter(AiMessage.conversation_id == ctx.conversation_id)
                .order_by(AiMessage.created_at.desc())
                .limit(6)
                .all()
            )
            conv_text = " ".join(m.content for m in recent_msgs).lower()
            query_text = f"{clean_id} {reason or ''} {conv_text}".lower()
            for u in upcoming:
                doc_name = u.doctor.user.full_name.lower() if u.doctor and u.doctor.user else ""
                if any(part in query_text for part in doc_name.split() if len(part) > 2):
                    appointment = u
                    break
        if appointment is None:
            raise AppError("لم نتمكن من تحديد الموعد المطلوب. يرجى اختيار الموعد من قائمة مواعيدك.", code="NOT_FOUND")

    if appointment.patient_id != patient.id:
        raise PermissionDeniedError("This appointment does not belong to you.")
    if appointment.status in {"CANCELLED", "COMPLETED", "RESCHEDULED"}:
        raise AppError(f"الموعد محدد بالفعل كـ {appointment.status}.", code="VALIDATION_ERROR")
    return {
        "action": "CANCEL",
        "summary": {
            "appointment_id": str(appointment.id),
            "doctor_name": appointment.doctor.user.full_name if appointment.doctor and appointment.doctor.user else None,
            "department_name": appointment.doctor.department.name if appointment.doctor and appointment.doctor.department else None,
            "hospital_name": appointment.doctor.department.hospital.name
            if appointment.doctor and appointment.doctor.department and appointment.doctor.department.hospital else None,
            "date": str(appointment.appointment_date), "start_time": str(appointment.start_time)[:5],
        },
        "reason": reason,
    }


def prepare_cancel_all(ctx: ToolContext, reason: Optional[str] = None, **kwargs) -> dict:
    patient = _patient_for_actor(ctx)
    today = date.today()
    upcoming = (
        ctx.db.query(Appointment)
        .filter(
            Appointment.patient_id == patient.id,
            Appointment.status.in_(["BOOKED", "CONFIRMED", "ARRIVED", "WAITING"]),
            Appointment.appointment_date >= today,
        )
        .order_by(Appointment.appointment_date.asc(), Appointment.start_time.asc())
        .all()
    )
    if not upcoming:
        raise AppError("ليس لديك أي مواعيد قادمة للإلغاء في الوقت الحالي.", code="NOT_FOUND")

    items = [
        {
            "appointment_id": str(a.id),
            "doctor_name": a.doctor.user.full_name if a.doctor and a.doctor.user else None,
            "department_name": a.doctor.department.name if a.doctor and a.doctor.department else None,
            "hospital_name": a.doctor.department.hospital.name
            if a.doctor and a.doctor.department and a.doctor.department.hospital else None,
            "date": str(a.appointment_date),
            "start_time": str(a.start_time)[:5],
        }
        for a in upcoming
    ]
    return {
        "action": "CANCEL_ALL",
        "count": len(items),
        "appointments": items,
        "summary": {
            "count": len(items),
            "appointments": items,
            "appointment_ids": [str(a.id) for a in upcoming],
            "description": f"إلغاء جميع المواعيد القادمة ({len(items)} مواعيد)",
        },
        "reason": reason,
    }


def prepare_reschedule(ctx: ToolContext, appointment_id: str, date: str, start_time: str, **kwargs) -> dict:
    from datetime import datetime as dt
    patient = _patient_for_actor(ctx)
    appointment = None
    try:
        appointment = appointment_service.get_appointment_entity(ctx.db, appointment_id)
    except Exception:
        upcoming = (
            ctx.db.query(Appointment)
            .filter(
                Appointment.patient_id == patient.id,
                Appointment.status.in_(["BOOKED", "CONFIRMED"]),
                Appointment.appointment_date >= dt.today().date(),
            )
            .order_by(Appointment.appointment_date.asc(), Appointment.start_time.asc())
            .all()
        )
        clean_id = str(appointment_id).strip()
        if clean_id.isdigit():
            idx = int(clean_id) - 1
            if 0 <= idx < len(upcoming):
                appointment = upcoming[idx]
        if appointment is None and len(upcoming) == 1:
            appointment = upcoming[0]
        if appointment is None:
            raise AppError("لم نتمكن من تحديد الموعد المطلوب.", code="NOT_FOUND")

    if appointment.patient_id != patient.id:
        raise PermissionDeniedError("This appointment does not belong to you.")
    doctor = appointment.doctor
    day = dt.strptime(date, "%Y-%m-%d").date()
    start = time.fromisoformat(start_time)
    end = appointment_service._grid_end_time(ctx.db, doctor, day, start)
    schedule_service.validate_slot_bookable(ctx.db, doctor, day, start, end, exclude_appointment_id=appointment.id)
    appointment_service._assert_slot_free(ctx.db, doctor.id, day, start, end, exclude_id=appointment.id)
    return {
        "action": "RESCHEDULE",
        "summary": {
            "appointment_id": str(appointment.id),
            "doctor_name": doctor.user.full_name,
            "department_name": doctor.department.name if doctor.department else None,
            "hospital_name": doctor.department.hospital.name
            if doctor.department and doctor.department.hospital else None,
            "date": day.isoformat(), "start_time": start.isoformat()[:5],
            "end_time": end.isoformat()[:5],
        },
    }


def prepare_check_in(ctx: ToolContext, appointment_id: str, **kwargs) -> dict:
    patient = ctx.db.query(Patient).filter(Patient.user_id == ctx.actor.user_id).first()
    if patient is None:
        raise AppError("Patient profile missing.", code="PROFILE_INCOMPLETE")
    try:
        app_uuid = uuid.UUID(appointment_id)
    except ValueError as e:
        raise AppError(f"Invalid appointment_id: {appointment_id}") from e

    appointment = ctx.db.query(Appointment).filter(
        Appointment.id == app_uuid,
        Appointment.patient_id == patient.id,
    ).first()
    if not appointment:
        raise AppError(f"Appointment {appointment_id} not found.")

    doctor = appointment.doctor
    return {
        "action": "CHECK_IN",
        "summary": {
            "appointment_id": str(appointment.id),
            "doctor_name": doctor.user.full_name if doctor and doctor.user else "Doctor",
            "department_name": doctor.department.name if doctor and doctor.department else "Clinic",
            "hospital_name": doctor.department.hospital.name
            if doctor and doctor.department and doctor.department.hospital else None,
            "date": str(appointment.appointment_date),
            "start_time": appointment.start_time.isoformat()[:5],
        },
    }


MUTATING_TOOL_FUNCTIONS = {
    "create_booking_request": prepare_booking,
    "cancel_appointment": prepare_cancel,
    "cancel_all_appointments": prepare_cancel_all,
    "reschedule_appointment": prepare_reschedule,
    "check_in_appointment": prepare_check_in,
}


# ---------------- execution gate ----------------

def execute_read_tool(ctx: ToolContext, tool_name: str, arguments: dict) -> dict:
    if tool_name not in READ_TOOL_FUNCTIONS:
        raise PermissionDeniedError(f"Unknown tool: {tool_name}")
    return READ_TOOL_FUNCTIONS[tool_name](ctx, **arguments)


def execute_mutating_tool(ctx: ToolContext, tool_name: str, arguments: dict, tool_call_id: uuid.UUID) -> dict:
    """Called ONLY from the confirmation endpoint after an explicit user action."""
    function = MUTATING_TOOL_FUNCTIONS.get(tool_name)
    if function is None:
        raise PermissionDeniedError(f"Unknown mutating tool: {tool_name}")
    return function(ctx, **arguments)


def run_confirmed_action(ctx: ToolContext, tool_call: AiToolCall) -> dict:
    """Executes a PENDING_CONFIRMATION tool call as the user. The pending snapshot
    was validated at prepare time; slot is re-validated at execution time."""
    summary = (tool_call.result or {}).get("summary", {})
    patient = ctx.db.query(Patient).filter(Patient.user_id == ctx.actor.user_id).first()
    if patient is None:
        raise AppError("Patient profile missing.", code="PROFILE_INCOMPLETE")

    if tool_call.tool_name == "create_booking_request":
        doctor = doctors_service.get_doctor_entity(ctx.db, summary["doctor_id"])
        appointment = appointment_service.book_appointment(
            ctx.db, ctx.actor, doctor=doctor, patient=patient,
            day=date.fromisoformat(summary["date"]),
            start=time.fromisoformat(summary["start_time"]),
            booking_source=BookingSource.AI.value,
        )
        return {"appointment": appointment_out(appointment), "action": "BOOK"}

    if tool_call.tool_name == "cancel_appointment":
        result = appointment_service.cancel_appointment(
            ctx.db, ctx.actor, summary["appointment_id"],
            (tool_call.arguments or {}).get("reason"), note="via AI assistant",
        )
        return {"appointment": result, "action": "CANCEL"}

    if tool_call.tool_name == "cancel_all_appointments":
        reason = (tool_call.arguments or {}).get("reason") or "Cancelled by patient via AI"
        result = appointment_service.bulk_cancel_appointments(
            ctx.db, ctx.actor, all_mine=True, reason=reason, note="via AI assistant"
        )
        return {
            "action": "CANCEL_ALL",
            "cancelled_count": result["cancelled_count"],
            "appointments": result["cancelled"],
        }

    if tool_call.tool_name == "reschedule_appointment":
        result = appointment_service.reschedule_appointment(
            ctx.db, ctx.actor, summary["appointment_id"],
            date.fromisoformat(summary["date"]), time.fromisoformat(summary["start_time"]),
        )
        return {"appointment": result, "action": "RESCHEDULE"}

    if tool_call.tool_name == "check_in_appointment":
        from app.services import queue_service
        result = queue_service.check_in(ctx.db, ctx.actor, uuid.UUID(summary["appointment_id"]))
        return {"check_in": result, "action": "CHECK_IN"}

    raise PermissionDeniedError(f"Unknown action: {tool_call.tool_name}")
