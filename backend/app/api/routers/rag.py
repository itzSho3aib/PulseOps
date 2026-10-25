import threading
import uuid

from fastapi import APIRouter, Depends, File, Form, UploadFile

from app.ai import rag as rag_module
from app.api import deps
from app.auth.dependencies import Actor, require_permissions
from app.core.exceptions import NotFoundError, ValidationError
from app.core.responses import ok
from app.models.documents import HospitalDocument
from app.models.enums import DocumentStatus, DocumentType
from app.schemas.rag import RagSearchRequest
from app.services import audit_service
from app.services.serializers import document_out

router = APIRouter(prefix="/rag", tags=["rag"])

ALLOWED_TYPES = {t.value for t in DocumentType}


@router.post("/documents", status_code=202)
async def upload_document(
    file: UploadFile = File(...),
    document_type: str = Form(...),
    version: int = Form(1),
    db=Depends(deps.db_session),
    actor: Actor = Depends(require_permissions("documents:manage")),
):
    hospital_id = actor.require_hospital()
    if document_type not in ALLOWED_TYPES:
        raise ValidationError(f"document_type must be one of: {', '.join(sorted(ALLOWED_TYPES))}.")
    if version < 1 or version > 999:
        raise ValidationError("version must be between 1 and 999.")

    content = await file.read()
    stored_name = rag_module.validate_pdf_upload(file.filename or "document.pdf", content)
    stored_path = rag_module.store_pdf(stored_name, content)

    import hashlib
    document = HospitalDocument(
        hospital_id=hospital_id,
        filename=file.filename or "document.pdf",
        stored_filename=stored_name,
        document_type=document_type,
        version=version,
        mime_type="application/pdf",
        size_bytes=len(content),
        checksum=hashlib.sha256(content).hexdigest(),
        status=DocumentStatus.PENDING.value,
        uploaded_by=actor.user_id,
    )
    db.add(document)
    db.flush()
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=hospital_id,
                               action="rag.document_uploaded",
                               resource_type="document", resource_id=document.id)
    db.commit()

    # Process asynchronously; status stays PENDING/PROCESSING until READY
    thread = threading.Thread(target=rag_module.process_document, args=(db, document.id), daemon=True)
    thread.start()

    return ok(document_out(document))


@router.get("/documents")
def list_documents(status: str | None = None, db=Depends(deps.db_session),
                   actor: Actor = Depends(require_permissions("documents:manage", "rag:search"))):
    hospital_id = actor.require_hospital()
    query = db.query(HospitalDocument).filter(
        HospitalDocument.hospital_id == hospital_id,
        HospitalDocument.deleted_at.is_(None),
    )
    if status:
        query = query.filter(HospitalDocument.status == status)
    rows = query.order_by(HospitalDocument.created_at.desc()).limit(100).all()
    return ok([document_out(d) for d in rows])


@router.delete("/documents/{document_id}")
def delete_document(document_id: uuid.UUID, db=Depends(deps.db_session),
                    actor: Actor = Depends(require_permissions("documents:manage"))):
    from datetime import datetime, timezone
    hospital_id = actor.require_hospital()
    document = db.get(HospitalDocument, document_id)
    if document is None or document.hospital_id != hospital_id or document.deleted_at is not None:
        raise NotFoundError("Document not found.")
    document.deleted_at = datetime.now(timezone.utc)
    audit_service.record_audit(db, user_id=actor.user_id, hospital_id=hospital_id,
                               action="rag.document_deleted",
                               resource_type="document", resource_id=document.id)
    db.commit()
    return ok({"deleted": True})


@router.post("/search")
def search(payload: RagSearchRequest, db=Depends(deps.db_session),
           actor: Actor = Depends(require_permissions("rag:search", "ai:use"))):
    from app.core.config import get_settings
    settings = get_settings()
    if not settings.gemini_configured:
        return ok({"hospital_id": str(actor.hospital_id), "results": [], "degraded": True,
                   "message": "AI service is not configured; search is unavailable."})
    hospital_id = actor.require_hospital()
    result = rag_module.search(db, hospital_id, payload.query, payload.k)
    return ok(result)
