import uuid

from fastapi import APIRouter, Depends, Query

from app.api import deps
from app.auth.dependencies import Actor, require_permissions
from app.core.exceptions import AppError, NotFoundError
from app.core.responses import ok
from app.ml import demand as demand_module
from app.ml import no_show as no_show_module
from app.schemas.ml import (
    DemandDay, DemandForecast, DemandHour, ModelStatus, NoShowFactor,
    NoShowPrediction, TrainRequest,
)
from app.services import appointment_service

router = APIRouter(prefix="/ml", tags=["ml"])


@router.post("/no-show/{appointment_id}")
def predict_no_show(appointment_id: uuid.UUID, db=Depends(deps.db_session),
                    actor: Actor = Depends(require_permissions("ml:use"))):
    appointment = appointment_service.get_appointment_entity(db, appointment_id)
    if actor.hospital_id != appointment.hospital_id and not actor.is_system_admin:
        raise AppError("Wrong hospital scope.", code="FORBIDDEN")
    result = no_show_module.predict_appointment(db, appointment)
    if result is None:
        return ok({"appointment_id": str(appointment_id), "probability": None,
                   "factors": [], "model_version": None, "disclaimer": (
                       "The model is not trained yet. Ask a hospital admin to run "
                       "POST /ml/train first.")})
    prediction = NoShowPrediction(
        appointment_id=str(appointment_id),
        probability=result["probability"],
        factors=[NoShowFactor(**f) for f in no_show_module.explain_factors(
            result["features"], result["probability"])],
        model_version=result["model_version"],
    )
    from app.models.ml import MlPrediction
    db.add(MlPrediction(
        hospital_id=appointment.hospital_id, department_id=appointment.department_id,
        prediction_type="NO_SHOW", target_id=appointment.id,
        input_features=result["features"], prediction={"probability": result["probability"]},
        probability=result["probability"], model_version=result["model_version"],
        created_by=actor.user_id,
    ))
    db.commit()
    return ok(prediction.model_dump())


@router.get("/demand")
def get_demand(days: int = Query(7, ge=1, le=30), department_id: str | None = None,
               db=Depends(deps.db_session),
               actor: Actor = Depends(require_permissions("ml:use"))):
    hospital_id = actor.require_hospital()
    if actor.hospital_role == "DEPARTMENT_MANAGER" and actor.managed_department_id:
        department_id = str(actor.managed_department_id)
    forecast = demand_module.demand_forecast(db, hospital_id, days, department_id)
    department_name = None
    if department_id:
        from app.models.hospital import Department
        department = db.get(Department, uuid.UUID(department_id))
        department_name = department.name if department else None
    payload = DemandForecast(
        department_id=department_id, department_name=department_name,
        forecast=[DemandDay(**day) for day in forecast],
    )
    return ok(payload.model_dump())


@router.post("/train")
def train(payload: TrainRequest, db=Depends(deps.db_session),
          actor: Actor = Depends(require_permissions("ml:train"))):
    frame = no_show_module.history_query(db)
    if frame.empty:
        raise AppError("No historical appointment data found to train on.", code="VALIDATION_ERROR")
    metrics = no_show_module.train_from_dataframe(frame)
    if "error" in metrics:
        raise AppError(metrics["error"], code="VALIDATION_ERROR")
    return ok({"model": "no_show", "metrics": metrics,
               "trained_at": __import__("datetime").datetime.now(__import__("datetime").timezone.utc).isoformat()})


@router.get("/models")
def model_status(db=Depends(deps.db_session),
                 actor: Actor = Depends(require_permissions("ml:use"))):
    from datetime import datetime, timezone
    model = no_show_module.load_model()
    statuses = []
    if model is not None:
        path = no_show_module.artifact_path()
        stat = path.stat()
        statuses.append(ModelStatus(
            name="no_show", version=no_show_module.MODEL_VERSION,
            trained_at=datetime.fromtimestamp(stat.st_mtime, tz=timezone.utc),
        ).model_dump())
    else:
        statuses.append(ModelStatus(name="no_show", version=None).model_dump())
    return ok(statuses)
