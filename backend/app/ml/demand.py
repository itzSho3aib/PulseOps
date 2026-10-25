"""Demand forecasting + bottleneck detection.

Demand: weekday-hour seasonal profile computed from real historical appointments
in the database (seeded with patterns). Bottlenecks: rules over observed
operational metrics — findings state measured facts only, never invented causes.
"""
from datetime import date, datetime, time, timedelta, timezone
from typing import Optional

from sqlalchemy import text as sql_text
from sqlalchemy.orm import Session


def demand_forecast(db: Session, hospital_id, days: int = 7,
                    department_id: Optional[str] = None) -> list:
    """Expected appointment volume per hour per day from the weekday×hour profile
    of the last 90 days of bookings for this hospital."""
    profile = db.execute(
        sql_text("""
            WITH day_counts AS (
                SELECT EXTRACT(DOW FROM appointment_date)::int AS weekday,
                       COUNT(DISTINCT appointment_date) AS distinct_days
                FROM appointments
                WHERE hospital_id = :hospital_id
                  AND appointment_date >= CURRENT_DATE - 90
                GROUP BY 1
            ),
            profile AS (
                SELECT EXTRACT(DOW FROM a.appointment_date)::int AS weekday,
                       EXTRACT(HOUR FROM a.start_time)::int AS hour,
                       COUNT(*)::float AS total
                FROM appointments a
                WHERE a.hospital_id = :hospital_id
                  AND a.appointment_date >= CURRENT_DATE - 90
                  AND a.status NOT IN ('CANCELLED', 'RESCHEDULED')
                  AND (CAST(:department_id AS uuid) IS NULL
                       OR a.department_id = CAST(:department_id AS uuid))
                GROUP BY 1, 2
            )
            SELECT p.weekday, p.hour,
                   p.total / GREATEST(dc.distinct_days, 1) AS avg_per_day
            FROM profile p
            JOIN day_counts dc ON dc.weekday = p.weekday
            ORDER BY p.weekday, p.hour
        """),
        {"hospital_id": str(hospital_id), "department_id": department_id},
    ).mappings().all()

    by_weekday: dict = {}
    for row in profile:
        by_weekday.setdefault(int(row["weekday"]), {})[int(row["hour"])] = round(float(row["avg_per_day"]), 1)

    forecast = []
    start = datetime.now(timezone.utc).date()
    for offset in range(1, days + 1):
        day = start + timedelta(days=offset)
        weekday = day.weekday()
        hours = by_weekday.get(weekday, {})
        forecast.append({
            "date": day.isoformat(),
            "hours": [{"hour": hour, "expected_patients": hours.get(hour, 0.0)}
                      for hour in sorted(hours)] or
                     [{"hour": 9, "expected_patients": 0.0}],
        })
    return forecast


def waiting_time_by_department(db: Session, hospital_id, window_days: int = 14) -> list:
    rows = db.execute(
        sql_text("""
            SELECT d.id AS department_id, d.name AS department_name,
                   AVG(EXTRACT(EPOCH FROM (e.called_time - e.arrival_time)) / 60.0) AS avg_wait,
                   AVG(EXTRACT(EPOCH FROM (a.consultation_start - a.arrival_time)) / 60.0) AS avg_delay,
                   AVG(EXTRACT(EPOCH FROM (a.consultation_end - a.consultation_start)) / 60.0) AS avg_consult,
                   COUNT(*) FILTER (WHERE a.status = 'NO_SHOW')::float
                     / GREATEST(COUNT(*) FILTER (WHERE a.status IN ('NO_SHOW','COMPLETED')), 1) AS no_show_rate,
                   COUNT(a.id) AS appointments
            FROM departments d
            LEFT JOIN appointments a
                   ON a.department_id = d.id
                  AND a.appointment_date >= CURRENT_DATE - :days
                  AND a.status IN ('COMPLETED', 'NO_SHOW', 'IN_CONSULTATION')
            LEFT JOIN queue_entries e
                   ON e.appointment_id = a.id
                  AND e.called_time IS NOT NULL
            WHERE d.hospital_id = :hospital_id AND d.is_active = TRUE
            GROUP BY d.id, d.name
            ORDER BY d.name
        """),
        {"hospital_id": str(hospital_id), "days": window_days},
    ).mappings().all()

    def _f(value):
        return float(value) if value is not None else None

    # psycopg returns numeric aggregates as Decimal — normalize for JSON storage
    return [{
        "department_id": r["department_id"],
        "department_name": r["department_name"],
        "avg_wait": _f(r["avg_wait"]),
        "avg_delay": _f(r["avg_delay"]),
        "avg_consult": _f(r["avg_consult"]),
        "no_show_rate": _f(r["no_show_rate"]),
        "appointments": int(r["appointments"] or 0),
    } for r in rows]


def detect_bottlenecks(db: Session, hospital_id, window_days: int = 14) -> dict:
    rows = waiting_time_by_department(db, hospital_id, window_days)
    active = [r for r in rows if r["appointments"] and r["appointments"] > 0]

    hospital_avg_wait = (
        sum(r["avg_wait"] or 0 for r in active) / len(active) if active else 0
    )
    bottlenecks = []
    for row in active:
        findings = []
        metrics = {
            "avg_wait_minutes": round(row["avg_wait"], 1) if row["avg_wait"] is not None else None,
            "avg_delay_minutes": round(row["avg_delay"], 1) if row["avg_delay"] is not None else None,
            "avg_consultation_minutes": round(row["avg_consult"], 1) if row["avg_consult"] is not None else None,
            "no_show_rate": round(row["no_show_rate"], 3) if row["no_show_rate"] is not None else None,
            "appointments": int(row["appointments"]),
        }
        wait = row["avg_wait"]
        if wait is not None and hospital_avg_wait and wait > hospital_avg_wait * 1.4:
            findings.append(
                f"Average waiting time is {round(wait)} minutes "
                f"({round((wait / hospital_avg_wait - 1) * 100)}% above the hospital average of "
                f"{round(hospital_avg_wait)} minutes)."
            )
        if wait is not None and wait > 45:
            findings.append(f"Average waiting time exceeds 45 minutes ({round(wait)} minutes).")
        if row["no_show_rate"] is not None and row["no_show_rate"] > 0.25:
            findings.append(
                f"No-show rate is {round(row['no_show_rate'] * 100)}% over the last {window_days} days."
            )
        delay = row["avg_delay"]
        if delay is not None and delay > 20:
            findings.append(f"Doctor start delays average {round(delay)} minutes after the scheduled time.")
        if findings:
            bottlenecks.append({
                "department_id": str(row["department_id"]),
                "department_name": row["department_name"],
                "metrics": metrics,
                "findings": findings,
            })
    all_rows = [{
        "department_id": str(r["department_id"]), "department_name": r["department_name"],
        "avg_wait_minutes": round(r["avg_wait"], 1) if r["avg_wait"] is not None else None,
        "avg_delay_minutes": round(r["avg_delay"], 1) if r["avg_delay"] is not None else None,
        "avg_consultation_minutes": round(r["avg_consult"], 1) if r["avg_consult"] is not None else None,
        "no_show_rate": round(r["no_show_rate"], 3) if r["no_show_rate"] is not None else None,
        "appointments": int(r["appointments"] or 0),
    } for r in rows]
    return {
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "window_days": window_days,
        "bottlenecks": bottlenecks,
        "all_departments": all_rows,
    }
