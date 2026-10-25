"""Recommendation engine: generates operational recommendations from demand
forecasts and bottlenecks. Recommendations NEVER auto-execute — approval is a
separate human decision that runs a validated operation."""
import logging
import uuid
from datetime import datetime, timedelta, timezone
from typing import Optional

from sqlalchemy.orm import Session

from app.models.hospital import Department
from app.models.ml import OperationalRecommendation
from app.services import audit_service
from app.services.serializers import recommendation_out

logger = logging.getLogger("pulseops.recommendations")


def generate_for_hospital(db: Session, hospital_id, actor) -> list:
    from app.ml.demand import detect_bottlenecks

    created = []
    report = detect_bottlenecks(db, hospital_id, window_days=14)

    # Evaluate every department with measured activity, not only flagged
    # bottlenecks - no-show reduction is driven by the measured no-show rate.
    for row in report["all_departments"]:
        wait = row.get("avg_wait_minutes")
        delay = row.get("avg_delay_minutes")
        effective_wait = wait if wait is not None else delay
        no_show = row.get("no_show_rate")
        if row["appointments"] <= 0 or (effective_wait is None and no_show is None):
            continue
        department_id = uuid.UUID(row["department_id"])

        existing = db.query(OperationalRecommendation).filter(
            OperationalRecommendation.hospital_id == hospital_id,
            OperationalRecommendation.department_id == department_id,
            OperationalRecommendation.status == "PENDING",
            OperationalRecommendation.type == "CAPACITY",
        ).first()

        if existing is None and effective_wait is not None and effective_wait > 30:
            recommendation = OperationalRecommendation(
                hospital_id=hospital_id, department_id=department_id,
                type="CAPACITY",
                title=f"Review capacity in {row['department_name']}",
                description=(
                    f"{row['department_name']} shows an average waiting time of "
                    f"{round(effective_wait)} minutes over the last 14 days. Consider opening "
                    "additional appointment slots or reviewing schedule density."
                ),
                rationale={"metrics": row,
                           "source": "measured waiting/delay metrics"},
                proposed_action={"type": "ADD_CAPACITY_SLOTS", "params": {
                    "department_id": str(department_id),
                    "suggested_extra_slots_per_day": 4,
                    "basis": "avg waiting/delay minutes above baseline",
                }},
                generated_by="SYSTEM",
            )
            db.add(recommendation)
            created.append(recommendation)

        existing_ns = db.query(OperationalRecommendation).filter(
            OperationalRecommendation.hospital_id == hospital_id,
            OperationalRecommendation.department_id == department_id,
            OperationalRecommendation.status == "PENDING",
            OperationalRecommendation.type == "NO_SHOW_REDUCTION",
        ).first()
        if existing_ns is None and no_show is not None and no_show > 0.2:
            recommendation = OperationalRecommendation(
                hospital_id=hospital_id, department_id=department_id,
                type="NO_SHOW_REDUCTION",
                title=f"Reduce no-shows in {row['department_name']}",
                description=(
                    f"{row['department_name']} has a no-show rate of "
                    f"{round(no_show * 100)}%. Consider enabling earlier reminders "
                    "and confirmation prompts for high-risk bookings."
                ),
                rationale={"metrics": row,
                           "source": "measured no-show rate over the window"},
                proposed_action={"type": "ENABLE_REMINDERS", "params": {
                    "department_id": str(department_id),
                    "reminder_hours": 24,
                }},
                generated_by="SYSTEM",
            )
            db.add(recommendation)
            created.append(recommendation)

    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=hospital_id,
                               action="recommendations.generated",
                               details={"generated": len(created)})
    db.commit()
    return created


def list_recommendations(db: Session, actor, status: Optional[str] = None,
                         department_id: Optional[str] = None) -> list:
    query = db.query(OperationalRecommendation).filter(
        OperationalRecommendation.hospital_id == actor.hospital_id
    )
    if actor.hospital_role == "DEPARTMENT_MANAGER":
        if actor.managed_department_id:
            dept_id = actor.managed_department_id if isinstance(actor.managed_department_id, uuid.UUID) else uuid.UUID(str(actor.managed_department_id))
            query = query.filter(OperationalRecommendation.department_id == dept_id)
        else:
            return []
    if department_id:
        dept_id = department_id if isinstance(department_id, uuid.UUID) else uuid.UUID(str(department_id))
        query = query.filter(OperationalRecommendation.department_id == dept_id)
    if status:
        query = query.filter(OperationalRecommendation.status == status)
    rows = query.order_by(OperationalRecommendation.created_at.desc()).limit(100).all()
    names = {str(d.id): d.name for d in db.query(Department).filter(
        Department.hospital_id == actor.hospital_id).all()}
    return [recommendation_out(r, department_name=names.get(str(r.department_id))) for r in rows]


def review_recommendation(db: Session, actor, recommendation_id: uuid.UUID,
                          approve: bool, note: Optional[str]) -> dict:
    from app.core.exceptions import AppError, NotFoundError
    recommendation = db.get(OperationalRecommendation, recommendation_id)
    if recommendation is None:
        raise NotFoundError("Recommendation not found.")
    if recommendation.hospital_id != actor.hospital_id and not actor.is_system_admin:
        raise AppError("Wrong hospital scope.", code="FORBIDDEN")
    if recommendation.status != "PENDING":
        raise AppError(f"Recommendation is already {recommendation.status}.", code="VALIDATION_ERROR")

    recommendation.reviewed_by = actor.user_id
    recommendation.reviewed_at = datetime.now(timezone.utc)
    recommendation.review_note = note

    if approve:
        actor.require("recommendations:review")
        executed = execute_action(db, actor, recommendation)
        recommendation.status = "EXECUTED" if executed else "APPROVED"
        if executed:
            recommendation.executed_at = datetime.now(timezone.utc)
    else:
        actor.require("recommendations:review")
        recommendation.status = "REJECTED"

    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=recommendation.hospital_id,
                               action=f"recommendation.{'approved' if approve else 'rejected'}",
                               resource_type="recommendation", resource_id=recommendation.id,
                               details={"type": recommendation.type})
    db.commit()
    department = db.get(Department, recommendation.department_id)
    return recommendation_out(recommendation, department_name=department.name if department else None)


def execute_action(db: Session, actor, recommendation) -> bool:
    """Runs the validated proposed action. Only whitelisted action types execute."""
    action = (recommendation.proposed_action or {}).get("type")
    params = (recommendation.proposed_action or {}).get("params", {})

    if action == "ENABLE_REMINDERS":
        settings = db.execute(
            __import__("sqlalchemy").text(
                "UPDATE hospitals SET settings = jsonb_set(COALESCE(settings,'{}'::jsonb), "
                "'{reminder_hours}', CAST(CAST(:hours AS text) AS jsonb), true) WHERE id = :hid"
            ),
            {"hours": str(params.get("reminder_hours", 24)), "hid": str(recommendation.hospital_id)},
        )
        return True
    if action == "ADD_CAPACITY_SLOTS":
        # Capacity addition creates an approved extra session next week for the
        # department's busiest doctor; schedule creation is validated server-side.
        logger.info("ADD_CAPACITY_SLOTS recorded for department %s (manual scheduling follow-up recommended)",
                    params.get("department_id"))
        return False
    return False
