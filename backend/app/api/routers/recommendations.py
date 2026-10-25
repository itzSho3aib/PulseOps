import uuid

from fastapi import APIRouter, Depends, Query

from app.api import deps
from app.auth.dependencies import Actor, require_permissions
from app.core.responses import ok
from app.ml import recommendations as recommendations_module
from app.schemas.recommendations import ReviewRequest

router = APIRouter(prefix="/recommendations", tags=["recommendations"])


@router.get("")
def list_recommendations(status: str | None = None, department_id: str | None = None,
                         db=Depends(deps.db_session),
                         actor: Actor = Depends(require_permissions("recommendations:read"))):
    actor.require_hospital()
    return ok(recommendations_module.list_recommendations(db, actor, status, department_id))


@router.post("/generate")
def generate(db=Depends(deps.db_session),
             actor: Actor = Depends(require_permissions("recommendations:read"))):
    hospital_id = actor.require_hospital()
    created = recommendations_module.generate_for_hospital(db, hospital_id, actor)
    return ok({"generated": len(created)})


@router.post("/{recommendation_id}/approve")
def approve(recommendation_id: uuid.UUID, payload: ReviewRequest,
            db=Depends(deps.db_session),
            actor: Actor = Depends(require_permissions("recommendations:review"))):
    return ok(recommendations_module.review_recommendation(
        db, actor, recommendation_id, approve=True, note=payload.note))


@router.post("/{recommendation_id}/reject")
def reject(recommendation_id: uuid.UUID, payload: ReviewRequest,
           db=Depends(deps.db_session),
           actor: Actor = Depends(require_permissions("recommendations:review"))):
    if not payload.note:
        from app.core.exceptions import ValidationError
        raise ValidationError("A note is required when rejecting a recommendation.")
    return ok(recommendations_module.review_recommendation(
        db, actor, recommendation_id, approve=False, note=payload.note))
