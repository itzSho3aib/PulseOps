import uuid
from datetime import date as date_type
from datetime import timedelta
from typing import Optional

from fastapi import APIRouter, Depends, Query

from app.api import deps
from app.auth.dependencies import Actor, require_permissions
from app.core.responses import ok
from app.ml import demand as demand_module
from app.ml.demand import detect_bottlenecks, waiting_time_by_department
from app.schemas.analytics import (
    BottleneckReport, LoadPoint, OverviewKPIs, UtilizationRow, WaitingTimeRow,
)

router = APIRouter(prefix="/analytics", tags=["analytics"])


def _scope_department(actor: Actor) -> Optional[str]:
    if actor.hospital_role == "DEPARTMENT_MANAGER" and actor.managed_department_id:
        return str(actor.managed_department_id)
    return None


@router.get("/overview")
def overview(date: Optional[date_type] = None, db=Depends(deps.db_session),
             actor: Actor = Depends(require_permissions("analytics:read"))):
    from datetime import datetime, timezone
    from sqlalchemy import text as sql_text
    hospital_id = actor.require_hospital()
    day = date or datetime.now(timezone.utc).date()
    department_scope = _scope_department(actor)
    dept_filter = "AND a.department_id = CAST(:department_id AS uuid)" if department_scope else ""
    queue_dept_filter = "AND q.department_id = CAST(:department_id AS uuid)" if department_scope else ""

    by_status = dict(db.execute(sql_text(f"""
        SELECT a.status, COUNT(*) FROM appointments a
        WHERE a.hospital_id = :hospital_id AND a.appointment_date = :day {dept_filter}
        GROUP BY a.status
    """), {"hospital_id": str(hospital_id), "day": day,
           "department_id": department_scope}).all())

    total = sum(by_status.values())
    active_queue = db.execute(sql_text(f"""
        SELECT COUNT(*) FROM queue_entries e
        JOIN queues q ON q.id = e.queue_id
        WHERE q.hospital_id = :hospital_id AND q.queue_date = :day {queue_dept_filter}
          AND e.status IN ('WAITING','CALLED','IN_SERVICE')
    """), {"hospital_id": str(hospital_id), "day": day, "department_id": department_scope}).scalar()

    avg_wait = db.execute(sql_text(f"""
        SELECT AVG(EXTRACT(EPOCH FROM (e.called_time - e.arrival_time)) / 60.0)
        FROM queue_entries e JOIN queues q ON q.id = e.queue_id
        WHERE q.hospital_id = :hospital_id AND q.queue_date = :day AND e.called_time IS NOT NULL {queue_dept_filter}
    """), {"hospital_id": str(hospital_id), "day": day, "department_id": department_scope}).scalar()

    no_show_rate = db.execute(sql_text(f"""
        SELECT COUNT(*) FILTER (WHERE a.status = 'NO_SHOW')::float
             / GREATEST(COUNT(*) FILTER (WHERE a.status IN ('NO_SHOW','COMPLETED')), 1)
        FROM appointments a
        WHERE a.hospital_id = :hospital_id
          AND a.appointment_date >= CURRENT_DATE - 30 {dept_filter}
    """), {"hospital_id": str(hospital_id), "department_id": department_scope}).scalar()

    upcoming = db.execute(sql_text(f"""
        SELECT COUNT(*) FROM appointments a
        WHERE a.hospital_id = :hospital_id AND a.appointment_date > :day
          AND a.status IN ('BOOKED','CONFIRMED') {dept_filter}
    """), {"hospital_id": str(hospital_id), "day": day, "department_id": department_scope}).scalar()

    dept_table_filter = "AND d.id = CAST(:department_id AS uuid)" if department_scope else ""
    per_department = [dict(r) for r in db.execute(sql_text(f"""
        SELECT d.name AS department, COUNT(a.id) AS count
        FROM departments d
        LEFT JOIN appointments a ON a.department_id = d.id AND a.appointment_date = :day
        WHERE d.hospital_id = :hospital_id AND d.is_active = TRUE {dept_table_filter}
        GROUP BY d.name ORDER BY d.name
    """), {"hospital_id": str(hospital_id), "day": day, "department_id": department_scope}).mappings().all()]

    kpis = OverviewKPIs(
        date=day, total_appointments=total, by_status=by_status,
        active_queue_entries=active_queue or 0,
        avg_wait_minutes_today=round(float(avg_wait), 1) if avg_wait is not None else None,
        no_show_rate_30d=round(float(no_show_rate), 3) if no_show_rate is not None else None,
        upcoming_7d=upcoming or 0, per_department=per_department,
    )
    return ok(kpis.model_dump(mode="json"))


@router.get("/hospital-load")
def hospital_load(date_from: Optional[date_type] = None, date_to: Optional[date_type] = None,
                  department_id: Optional[str] = None, db=Depends(deps.db_session),
                  actor: Actor = Depends(require_permissions("analytics:read"))):
    from datetime import datetime, timezone
    from sqlalchemy import text as sql_text
    hospital_id = actor.require_hospital()
    scoped = _scope_department(actor)
    if scoped:
        department_id = scoped
    end = date_to or datetime.now(timezone.utc).date()
    start = date_from or end - timedelta(days=30)
    rows = db.execute(sql_text("""
        SELECT a.appointment_date AS date, d.id AS department_id, d.name AS department_name,
               COUNT(a.id) AS count
        FROM appointments a JOIN departments d ON d.id = a.department_id
        WHERE a.hospital_id = :hospital_id
          AND a.appointment_date BETWEEN :start AND :end
          AND (CAST(:department_id AS uuid) IS NULL OR a.department_id = CAST(:department_id AS uuid))
        GROUP BY a.appointment_date, d.id, d.name
        ORDER BY a.appointment_date
    """), {"hospital_id": str(hospital_id), "start": start, "end": end,
           "department_id": department_id}).mappings().all()
    return ok([
        LoadPoint(
            date=r["date"],
            department_id=str(r["department_id"]),
            department_name=r["department_name"],
            count=int(r["count"]),
        ).model_dump(mode="json")
        for r in rows
    ])


@router.get("/waiting-time")
def waiting_time(department_id: Optional[str] = None, days: int = Query(14, ge=1, le=90),
                 db=Depends(deps.db_session),
                 actor: Actor = Depends(require_permissions("analytics:read"))):
    hospital_id = actor.require_hospital()
    rows = waiting_time_by_department(db, hospital_id, days)
    scoped = _scope_department(actor)
    if scoped:
        rows = [r for r in rows if str(r["department_id"]) == scoped]
    elif department_id:
        rows = [r for r in rows if str(r["department_id"]) == department_id]
    result = [WaitingTimeRow(
        department_id=str(r["department_id"]), department_name=r["department_name"],
        avg_wait_minutes=round(r["avg_wait"], 1) if r["avg_wait"] is not None else None,
        avg_delay_minutes=round(r["avg_delay"], 1) if r["avg_delay"] is not None else None,
        avg_consultation_minutes=round(r["avg_consult"], 1) if r["avg_consult"] is not None else None,
        no_show_rate=round(r["no_show_rate"], 3) if r["no_show_rate"] is not None else None,
        appointments=int(r["appointments"] or 0),
    ).model_dump() for r in rows]
    return ok(result)


@router.get("/utilization")
def utilization(days: int = Query(14, ge=1, le=90), db=Depends(deps.db_session),
                actor: Actor = Depends(require_permissions("analytics:read"))):
    from sqlalchemy import text as sql_text
    hospital_id = actor.require_hospital()
    scoped = _scope_department(actor)
    dept_filter = "AND doc.department_id = CAST(:scoped_dept AS uuid)" if scoped else ""
    rows = db.execute(sql_text(f"""
        SELECT doc.id AS doctor_id, u.full_name AS doctor_name, d.name AS department_name,
               COUNT(a.id) FILTER (WHERE a.status IN ('BOOKED','CONFIRMED','ARRIVED','WAITING',
                                     'IN_CONSULTATION','COMPLETED')) AS booked_slots,
               COALESCE(SUM(GREATEST(
                   (EXTRACT(EPOCH FROM (s.end_time - s.start_time)) / 60.0 / s.slot_minutes)::int, 0)
                   * (CASE WHEN a.id IS NOT NULL THEN 1 ELSE 0 END)), 0) AS capacity_used,
               COUNT(DISTINCT a.id) AS appts
        FROM doctors doc
        JOIN users u ON u.id = doc.user_id
        JOIN departments d ON d.id = doc.department_id
        LEFT JOIN doctor_schedules s ON s.doctor_id = doc.id AND s.is_active = TRUE
        LEFT JOIN appointments a ON a.doctor_id = doc.id
             AND a.appointment_date >= CURRENT_DATE - :days
        WHERE doc.hospital_id = :hospital_id AND doc.is_active = TRUE {dept_filter}
        GROUP BY doc.id, u.full_name, d.name
        ORDER BY u.full_name
    """), {"hospital_id": str(hospital_id), "days": days, "scoped_dept": scoped}).mappings().all()
    result = []
    for row in rows:
        capacity = db.execute(sql_text("""
            SELECT COALESCE(SUM(
                (EXTRACT(EPOCH FROM (s.end_time - s.start_time)) / 60.0 / s.slot_minutes)::int), 0)
            FROM doctor_schedules s WHERE s.doctor_id = :doc AND s.is_active = TRUE
        """), {"doc": str(row["doctor_id"])}).scalar() or 0
        weekly_capacity = int(capacity)
        # booked over N days vs weekly capacity × (days/7)
        expected_capacity = max(1, int(weekly_capacity * days / 7))
        booked = int(row["booked_slots"] or 0)
        result.append(UtilizationRow(
            doctor_id=str(row["doctor_id"]), doctor_name=row["doctor_name"],
            department_name=row["department_name"], booked_slots=booked,
            capacity_slots=expected_capacity,
            utilization=round(booked / expected_capacity, 3),
        ).model_dump())
    return ok(result)


@router.get("/bottlenecks")
def bottlenecks(days: int = Query(14, ge=1, le=90), db=Depends(deps.db_session),
                actor: Actor = Depends(require_permissions("analytics:read"))):
    hospital_id = actor.require_hospital()
    report = detect_bottlenecks(db, hospital_id, days)
    scoped = _scope_department(actor)
    if scoped:
        report["bottlenecks"] = [b for b in report["bottlenecks"]
                                 if str(b["department_id"]) == scoped]
        report["all_departments"] = [d for d in report["all_departments"]
                                     if str(d["department_id"]) == scoped]
    return ok(BottleneckReport(**report).model_dump(mode="json"))
