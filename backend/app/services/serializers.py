"""ORM → dict serializers shared by routers, AI tools and seeders."""
from datetime import date, datetime, time
from typing import Any, Optional
from uuid import UUID


def _iso(value: Any) -> Optional[str]:
    if value is None:
        return None
    if isinstance(value, (datetime, date, time)):
        return value.isoformat()
    return str(value)


def _uuid(value: Any) -> Optional[str]:
    return str(value) if value is not None else None


def hospital_out(h, with_departments: bool = False) -> dict:
    data = {
        "id": _uuid(h.id), "name": h.name, "code": h.code, "address": h.address,
        "city": h.city, "country": h.country, "phone": h.phone, "email": h.email,
        "timezone": h.timezone, "is_active": h.is_active, "settings": h.settings or {},
    }
    if with_departments and hasattr(h, "departments"):
        data["departments"] = [
            {"id": _uuid(d.id), "name": d.name, "code": d.code}
            for d in h.departments if d.is_active
        ]
    return data


def hospital_brief(h) -> dict:
    return {"id": _uuid(h.id), "name": h.name, "code": h.code, "city": h.city}


def department_out(d) -> dict:
    return {
        "id": _uuid(d.id), "hospital_id": _uuid(d.hospital_id), "name": d.name,
        "code": d.code, "description": d.description, "location": d.location,
        "is_active": d.is_active,
    }


def clinic_out(c) -> dict:
    return {
        "id": _uuid(c.id), "hospital_id": _uuid(c.hospital_id),
        "department_id": _uuid(c.department_id), "name": c.name,
        "room_number": c.room_number, "capacity": c.capacity, "is_active": c.is_active,
        "department": {"id": _uuid(c.department_id), "name": c.department.name} if c.department else None,
    }


def doctor_out(d, next_availability=None) -> dict:
    department = None
    if d.department:
        department = {
            "id": _uuid(d.department_id),
            "name": d.department.name,
            "code": d.department.code,
        }
    hospital = None
    if d.department and d.department.hospital:
        hospital = hospital_brief(d.department.hospital)
    profile = getattr(d, "profile", None)
    if profile is not None:
        fee_cents = profile.consultation_fee_cents
        chat_fee_cents = profile.chat_fee_cents
        rating = round(profile.rating_sum / profile.rating_count, 2) if profile.rating_count else 0
        reviews = profile.rating_count
        chat_enabled = profile.chat_enabled
    else:
        title = (d.title or "").lower()
        fee_cents = 40000 if ("consultant" in title or "senior" in title) else (
            30000 if "special" in title else 25000
        )
        chat_fee_cents = max(10000, int(fee_cents * 0.6))
        rating = 0
        reviews = 0
        chat_enabled = True
    return {
        "id": _uuid(d.id), "hospital_id": _uuid(d.hospital_id),
        "hospital": hospital,
        "department": department,
        "name": d.user.full_name, "title": d.title, "license_number": d.license_number,
        "consultation_minutes": d.consultation_minutes, "bio": d.bio,
        "is_active": d.is_active,
        "fee": round(fee_cents / 100, 2),
        "fee_cents": fee_cents,
        "consultation_fee": round(fee_cents / 100, 2),
        "consultation_fee_cents": fee_cents,
        "chat_fee": round(chat_fee_cents / 100, 2),
        "chat_fee_cents": chat_fee_cents,
        "chat_enabled": chat_enabled,
        "rating": rating,
        "reviews_count": reviews,
        "next_availability": next_availability or [],
    }


def doctor_brief(d) -> dict:
    profile = getattr(d, "profile", None) if d else None
    if profile is not None:
        fee_cents = profile.consultation_fee_cents
        rating = round(profile.rating_sum / profile.rating_count, 2) if profile.rating_count else 0
        reviews = profile.rating_count
    else:
        title = (getattr(d, "title", "") or "").lower() if d else ""
        fee_cents = 40000 if ("consultant" in title or "senior" in title) else (
            30000 if "special" in title else 25000
        )
        rating = 0
        reviews = 0
    return {
        "id": _uuid(d.id), "name": d.user.full_name,
        "title": d.title,
        "department_id": _uuid(d.department_id),
        "department_name": d.department.name if d.department else None,
        "fee": round(fee_cents / 100, 2),
        "fee_cents": fee_cents,
        "rating": rating,
        "reviews_count": reviews,
    }


def patient_brief(p) -> dict:
    return {
        "id": _uuid(p.id), "name": p.user.full_name, "phone": p.user.phone,
        "date_of_birth": _iso(p.date_of_birth), "gender": p.gender,
    }


def schedule_out(s) -> dict:
    return {
        "id": _uuid(s.id), "doctor_id": _uuid(s.doctor_id), "clinic_id": _uuid(s.clinic_id),
        "weekday": s.weekday, "specific_date": _iso(s.specific_date),
        "start_time": _iso(s.start_time), "end_time": _iso(s.end_time),
        "slot_minutes": s.slot_minutes, "max_daily_appointments": s.max_daily_appointments,
        "is_active": s.is_active,
        "breaks": [
            {"id": _uuid(b.id), "schedule_id": _uuid(s.id), "start_time": _iso(b.start_time),
             "end_time": _iso(b.end_time), "reason": b.reason}
            for b in s.breaks
        ],
    }


def time_off_out(t) -> dict:
    return {
        "id": _uuid(t.id), "doctor_id": _uuid(t.doctor_id), "date_from": _iso(t.date_from),
        "date_to": _iso(t.date_to), "type": t.type, "reason": t.reason,
    }


def appointment_out(a, history=None, include_patient=True) -> dict:
    payment = getattr(a, "payment", None)
    profile = getattr(a.doctor, "profile", None) if a.doctor else None
    if profile is not None:
        fee_cents = profile.consultation_fee_cents
    else:
        title = (getattr(a.doctor, "title", "") or "").lower() if a.doctor else ""
        fee_cents = 40000 if ("consultant" in title or "senior" in title) else (
            30000 if "special" in title else 25000
        )
    paid_cents = payment.amount_cents if payment is not None else fee_cents
    discount_cents = max(0, fee_cents - paid_cents)
    discount_percent = (
        round(discount_cents * 100 / fee_cents) if fee_cents > 0 else 0
    )
    return {
        "id": _uuid(a.id),
        "hospital_id": _uuid(a.hospital_id),
        "hospital": hospital_brief(a.doctor.department.hospital) if a.doctor and a.doctor.department else None,
        "patient": patient_brief(a.patient) if include_patient and a.patient else None,
        "doctor": doctor_brief(a.doctor) if a.doctor else None,
        "department": {"id": _uuid(a.department_id), "name": a.doctor.department.name} if a.doctor and a.doctor.department else None,
        "clinic": None,
        "date": _iso(a.appointment_date),
        "start_time": _iso(a.start_time)[:5],
        "end_time": _iso(a.end_time)[:5],
        "status": a.status,
        "booking_source": a.booking_source,
        "no_show": a.no_show,
        "arrival_time": _iso(a.arrival_time),
        "consultation_start": _iso(a.consultation_start),
        "consultation_end": _iso(a.consultation_end),
        "cancellation_reason": a.cancellation_reason,
        "rescheduled_from_id": _uuid(a.rescheduled_from_id),
        "superseded_by_id": _uuid(a.superseded_by_id),
        "created_at": _iso(a.created_at),
        "fee": round(fee_cents / 100, 2),
        "fee_cents": fee_cents,
        "original_fee": round(fee_cents / 100, 2),
        "discount_cents": discount_cents,
        "discount": round(discount_cents / 100, 2),
        "discount_percent": discount_percent,
        "payment": {
            "id": _uuid(payment.id),
            "amount_cents": payment.amount_cents,
            "amount": round(payment.amount_cents / 100, 2),
            "original_amount_cents": fee_cents,
            "original_amount": round(fee_cents / 100, 2),
            "discount_cents": discount_cents,
            "discount": round(discount_cents / 100, 2),
            "discount_percent": discount_percent,
            "refunded_cents": payment.refunded_cents,
            "refunded": round(payment.refunded_cents / 100, 2),
            "currency": payment.currency,
            "status": payment.status,
            "method": payment.method,
            "refund_pending": payment.status == "REFUND_PENDING",
        } if payment is not None else None,
        "history": [
            {"id": _uuid(h.id), "from_status": h.from_status, "to_status": h.to_status,
             "note": h.note, "created_at": _iso(h.created_at)}
            for h in (history or [])
        ],
    }


def queue_out(q, entries) -> dict:
    return {
        "id": _uuid(q.id),
        "department": {"id": _uuid(q.department_id), "name": q.department.name} if q.department else None,
        "date": _iso(q.queue_date),
        "status": q.status,
        "entries": [queue_entry_out(e) for e in entries],
    }


def queue_entry_out(e) -> dict:
    dept = None
    date_val = None
    if getattr(e, "queue", None):
        if getattr(e.queue, "department", None):
            dept = {"id": _uuid(e.queue.department_id), "name": e.queue.department.name}
        if getattr(e.queue, "queue_date", None):
            date_val = _iso(e.queue.queue_date)

    doctor = None
    if e.doctor_id:
        doc = getattr(e, "doctor", None)
        doctor = {"id": _uuid(e.doctor_id)}
        if doc is not None and getattr(doc, "user", None) is not None:
            doctor["name"] = doc.user.full_name

    appt = getattr(e, "appointment", None)
    appointment_date = getattr(e, "appointment_date", None)
    if appointment_date is None and appt is not None:
        appointment_date = _iso(appt.appointment_date)
    appointment_time = getattr(e, "appointment_time", None)
    if appointment_time is None and appt is not None:
        appointment_time = _iso(appt.start_time)
    appointment_end_time = getattr(e, "appointment_end_time", None)
    if appointment_end_time is None and appt is not None:
        appointment_end_time = _iso(appt.end_time)

    return {
        "id": _uuid(e.id), "ticket_number": e.ticket_number, "position": e.position,
        "status": e.status, "is_reserved": e.status == "RESERVED",
        "entry_type": e.entry_type,
        "patient": patient_brief(e.patient) if e.patient else None,
        "appointment_id": _uuid(e.appointment_id),
        "arrival_time": _iso(e.arrival_time), "called_time": _iso(e.called_time),
        "service_start": _iso(e.service_start), "service_end": _iso(e.service_end),
        "estimated_wait_minutes": e.estimated_wait_minutes,
        # Live metrics computed by queue_service._estimate_waits
        "people_ahead": getattr(e, "people_ahead", None),
        "avg_service_minutes": getattr(e, "avg_service_minutes", None),
        "doctor": doctor,
        "department": dept,
        "date": date_val,
        # Dedicated separation of appointment time, countdown, and actual clinic wait
        "appointment_date": appointment_date,
        "appointment_time": appointment_time,
        "appointment_end_time": appointment_end_time,
        "time_until_appointment_minutes": getattr(e, "time_until_appointment_minutes", None),
        "is_future_appointment": getattr(e, "is_future_appointment", False),
        "queue_ahead_wait_minutes": getattr(e, "queue_ahead_wait_minutes", None),
        "doctor_delay_minutes": getattr(e, "doctor_delay_minutes", 0),
        "queue_state_label": getattr(e, "queue_state_label", "WAITING"),
        "can_enter_now": getattr(e, "can_enter_now", False),
        "estimated_wait_status": getattr(e, "estimated_wait_status", "ESTIMATED"),
        "wait_explanation": getattr(e, "wait_explanation", None),
        "waiting_elapsed_minutes": getattr(e, "waiting_elapsed_minutes", 0),
    }



def notification_out(n) -> dict:
    return {
        "id": _uuid(n.id), "type": n.type, "title": n.title, "body": n.body,
        "is_read": n.is_read, "payload": n.payload, "created_at": _iso(n.created_at),
    }


def document_out(d) -> dict:
    return {
        "id": _uuid(d.id), "filename": d.filename, "document_type": d.document_type,
        "version": d.version, "status": d.status, "page_count": d.page_count,
        "size_bytes": d.size_bytes, "error": d.error, "created_at": _iso(d.created_at),
    }


def conversation_out(c) -> dict:
    return {
        "id": _uuid(c.id), "hospital_id": _uuid(c.hospital_id), "title": c.title,
        "status": c.status, "created_at": _iso(c.created_at),
        "last_message_at": _iso(c.last_message_at),
    }


def ai_message_out(m) -> dict:
    return {
        "id": _uuid(m.id), "role": m.role, "content": m.content,
        "tool_name": m.tool_name, "tool_payload": m.tool_payload,
        "citations": m.citations, "safety_flag": m.safety_flag,
        "created_at": _iso(m.created_at),
    }


def recommendation_out(r, department_name=None) -> dict:
    return {
        "id": _uuid(r.id), "hospital_id": _uuid(r.hospital_id),
        "department_id": _uuid(r.department_id), "department_name": department_name,
        "type": r.type, "title": r.title, "description": r.description,
        "rationale": r.rationale, "proposed_action": r.proposed_action, "status": r.status,
        "reviewed_by": _uuid(r.reviewed_by), "reviewed_at": _iso(r.reviewed_at),
        "review_note": r.review_note, "executed_at": _iso(r.executed_at),
        "created_at": _iso(r.created_at),
    }


def audit_log_out(log, user_email=None) -> dict:
    return {
        "id": _uuid(log.id), "user_id": _uuid(log.user_id), "user_email": user_email,
        "hospital_id": _uuid(log.hospital_id), "action": log.action,
        "resource_type": log.resource_type, "resource_id": log.resource_id,
        "ip_address": log.ip_address, "details": log.details,
        "created_at": _iso(log.created_at),
    }


def ai_audit_log_out(log, user_email=None) -> dict:
    return {
        "id": _uuid(log.id), "user_id": _uuid(log.user_id), "user_email": user_email,
        "hospital_id": _uuid(log.hospital_id), "conversation_id": _uuid(log.conversation_id),
        "intent": log.intent, "safety_result": log.safety_result,
        "retrieved_documents": log.retrieved_documents, "tool_requested": log.tool_requested,
        "tool_arguments": log.tool_arguments, "tool_result": log.tool_result,
        "final_response": (log.final_response[:2000] if log.final_response else None),
        "model": log.model, "execution_status": log.execution_status,
        "latency_ms": log.latency_ms, "created_at": _iso(log.created_at),
    }


def n8n_event_out(e) -> dict:
    return {
        "id": _uuid(e.id), "event_type": e.event_type, "hospital_id": _uuid(e.hospital_id),
        "payload": e.payload, "status": e.status, "attempts": e.attempts,
        "last_error": e.last_error, "response_code": e.response_code,
        "created_at": _iso(e.created_at), "sent_at": _iso(e.sent_at),
    }
