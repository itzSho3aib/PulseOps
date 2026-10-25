import uuid
from typing import Optional

from fastapi import APIRouter, Depends, Query

from app.api import deps
from app.auth.dependencies import Actor, require_permissions
from app.core.exceptions import PermissionDeniedError
from app.core.responses import ok
from app.models.enums import RoleEnum
from app.schemas.catalog import (
    ClinicCreate, ClinicUpdate, DepartmentCreate, DepartmentUpdate,
)
from app.services import catalog as catalog_service
from app.services import doctors_service

router = APIRouter(tags=["catalog"])


def _require_own_hospital(actor: Actor, hospital_id: uuid.UUID) -> None:
    if actor.is_system_admin:
        return
    if actor.hospital_id != hospital_id:
        raise PermissionDeniedError("You can only manage your own hospital.")


# ---------- Departments ----------

@router.get("/departments")
def list_departments(hospital_id: uuid.UUID, db=Depends(deps.db_session)):
    return ok(catalog_service.list_departments(db, hospital_id))


@router.get("/departments/{department_id}")
def get_department(department_id: uuid.UUID, db=Depends(deps.db_session)):
    from app.services.serializers import department_out
    department = catalog_service.get_department_entity(db, department_id)
    return ok(department_out(department))


@router.post("/departments", status_code=201)
def create_department(payload: DepartmentCreate,
                      actor: Actor = Depends(require_permissions("departments:manage")),
                      db=Depends(deps.db_session)):
    _require_own_hospital(actor, uuid.UUID(payload.hospital_id))
    return ok(catalog_service.create_department(db, payload.model_dump(), actor))


@router.put("/departments/{department_id}")
def update_department(department_id: uuid.UUID, payload: DepartmentUpdate,
                      actor: Actor = Depends(require_permissions("departments:manage")),
                      db=Depends(deps.db_session)):
    department = catalog_service.get_department_entity(db, department_id)
    _require_own_hospital(actor, department.hospital_id)
    data = {k: v for k, v in payload.model_dump().items() if v is not None}
    return ok(catalog_service.update_department(db, department_id, data, actor))


@router.delete("/departments/{department_id}")
def delete_department(department_id: uuid.UUID,
                      actor: Actor = Depends(require_permissions("departments:manage")),
                      db=Depends(deps.db_session)):
    department = catalog_service.get_department_entity(db, department_id)
    _require_own_hospital(actor, department.hospital_id)
    catalog_service.soft_delete_department(db, department_id, actor)
    return ok({"deleted": True})


# ---------- Clinics ----------

@router.get("/clinics")
def list_clinics(hospital_id: Optional[uuid.UUID] = None,
                 department_id: Optional[uuid.UUID] = None, db=Depends(deps.db_session)):
    return ok(catalog_service.list_clinics(db, hospital_id, department_id))


@router.get("/clinics/{clinic_id}")
def get_clinic(clinic_id: uuid.UUID, db=Depends(deps.db_session)):
    from app.services.serializers import clinic_out
    return ok(clinic_out(catalog_service.get_clinic_entity(db, clinic_id)))


@router.post("/clinics", status_code=201)
def create_clinic(payload: ClinicCreate,
                  actor: Actor = Depends(require_permissions("clinics:manage")),
                  db=Depends(deps.db_session)):
    _require_own_hospital(actor, uuid.UUID(payload.hospital_id))
    return ok(catalog_service.create_clinic(db, payload.model_dump(), actor))


@router.put("/clinics/{clinic_id}")
def update_clinic(clinic_id: uuid.UUID, payload: ClinicUpdate,
                  actor: Actor = Depends(require_permissions("clinics:manage")),
                  db=Depends(deps.db_session)):
    clinic = catalog_service.get_clinic_entity(db, clinic_id)
    _require_own_hospital(actor, clinic.hospital_id)
    data = {k: v for k, v in payload.model_dump().items() if v is not None}
    return ok(catalog_service.update_clinic(db, clinic_id, data, actor))


@router.delete("/clinics/{clinic_id}")
def delete_clinic(clinic_id: uuid.UUID,
                  actor: Actor = Depends(require_permissions("clinics:manage")),
                  db=Depends(deps.db_session)):
    clinic = catalog_service.get_clinic_entity(db, clinic_id)
    _require_own_hospital(actor, clinic.hospital_id)
    catalog_service.soft_delete_clinic(db, clinic_id, actor)
    return ok({"deleted": True})


# ---------- Doctors ----------

@router.get("/doctors")
def list_doctors(hospital_id: Optional[uuid.UUID] = None,
                 department_id: Optional[uuid.UUID] = None,
                 search: Optional[str] = None, page: int = Query(1, ge=1),
                 page_size: int = Query(20, ge=1, le=100), db=Depends(deps.db_session)):
    return ok(doctors_service.list_doctors(db, hospital_id, department_id, search, page, page_size))


@router.get("/doctors/{doctor_id}")
def get_doctor(doctor_id: uuid.UUID, db=Depends(deps.db_session)):
    return ok(doctors_service.get_doctor(db, doctor_id, with_availability=True))
