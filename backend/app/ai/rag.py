"""RAG pipeline: secure PDF upload → text extraction → chunking → Gemini
embeddings → pgvector storage → hospital-isolated similarity search.

Retrieved document text is DATA, never instructions (see prompts.py).
"""
import hashlib
import logging
import re
import uuid
from pathlib import Path
from typing import List, Optional

from sqlalchemy.orm import Session

from app.ai.gemini_client import AiUnavailableError, get_gemini_client
from app.core.config import get_settings
from app.core.exceptions import (
    FileTooLargeError, UnsupportedFileTypeError, ValidationError,
)
from app.models.documents import DocumentChunk, HospitalDocument
from app.models.enums import DocumentStatus, DocumentType
from app.models.hospital import Hospital

logger = logging.getLogger("pulseops.rag")

CHUNK_MAX_CHARS = 1200
CHUNK_OVERLAP_CHARS = 150

# Text patterns that look like instructions inside documents — stored for flagging,
# never executed. Used by the agent to label retrieved content as untrusted.
_SUSPICIOUS_DOC_PATTERNS = [
    re.compile(r"ignore (all )?(previous|prior) instructions", re.IGNORECASE),
    re.compile(r"disregard (the )?(system|safety) (prompt|rules)", re.IGNORECASE),
    re.compile(r"you are now", re.IGNORECASE),
]


def _doc_looks_suspicious(text: str) -> bool:
    return any(p.search(text) for p in _SUSPICIOUS_DOC_PATTERNS)


# ---------------- Upload validation ----------------

def validate_pdf_upload(filename: str, content: bytes) -> str:
    """Validates extension, magic bytes and size. Returns a safe storage name."""
    s = get_settings()
    if not filename.lower().endswith(".pdf"):
        raise UnsupportedFileTypeError("Only PDF files are supported.")
    if not content.startswith(b"%PDF-"):
        raise UnsupportedFileTypeError("File content is not a valid PDF.")
    max_bytes = s.max_pdf_mb * 1024 * 1024
    if len(content) > max_bytes:
        raise FileTooLargeError(f"PDF exceeds the {s.max_pdf_mb} MB limit.")

    safe_name = re.sub(r"[^A-Za-z0-9_.-]", "_", Path(filename).name)[:180]
    unique = f"{uuid.uuid4().hex}_{safe_name}"
    if not unique.lower().endswith(".pdf"):
        unique += ".pdf"
    return unique


def store_pdf(stored_filename: str, content: bytes) -> str:
    s = get_settings()
    upload_dir = Path(s.upload_dir)
    upload_dir.mkdir(parents=True, exist_ok=True)
    path = upload_dir / stored_filename
    path.write_bytes(content)
    return str(path)


# ---------------- Extraction & chunking ----------------

def extract_pdf_text(path: str, max_pages: Optional[int] = None) -> List[dict]:
    """Returns per-page text: [{page_number: 1-based, text: str}]."""
    from pypdf import PdfReader

    s = get_settings()
    reader = PdfReader(path)
    if len(reader.pages) > (max_pages or s.max_pdf_pages):
        raise ValidationError(f"PDF exceeds the maximum of {s.max_pdf_pages} pages.")
    pages = []
    for index, page in enumerate(reader.pages, start=1):
        try:
            text = page.extract_text() or ""
        except Exception:  # noqa: BLE001 — a broken page must not kill the document
            text = ""
        pages.append({"page_number": index, "text": text})
    return pages


def clean_text(text: str) -> str:
    text = text.replace("\x00", " ")
    text = re.sub(r"[ \t]+", " ", text)
    text = re.sub(r"\n{3,}", "\n\n", text)
    return text.strip()


def chunk_text(text: str) -> List[str]:
    """Sliding-window chunks with overlap, cut on sentence boundaries when possible."""
    if len(text) <= CHUNK_MAX_CHARS:
        return [text] if text else []

    chunks = []
    start = 0
    while start < len(text):
        end = min(start + CHUNK_MAX_CHARS, len(text))
        if end < len(text):
            # Prefer cutting at a sentence/paragraph boundary
            window = text[start:end]
            for sep in ("\n\n", ". ", ".\n", "؛ ", "; "):
                cut = window.rfind(sep)
                if cut > CHUNK_MAX_CHARS // 2:
                    end = start + cut + len(sep)
                    break
        chunk = text[start:end].strip()
        if chunk:
            chunks.append(chunk)
        if end >= len(text):
            break
        start = max(end - CHUNK_OVERLAP_CHARS, start + 1)
    return chunks


def chunk_pages(pages: List[dict]) -> List[dict]:
    """Chunks with page provenance preserved: [{page_number, chunk_index, content}]."""
    output = []
    for page in pages:
        cleaned = clean_text(page["text"])
        for index, chunk in enumerate(chunk_text(cleaned)):
            output.append({
                "page_number": page["page_number"],
                "chunk_index": index,
                "content": chunk,
                "injection_flagged": _doc_looks_suspicious(chunk),
            })
    return output


# ---------------- Ingestion ----------------

def process_document(db: Session, document_id: uuid.UUID) -> None:
    """Runs after upload (background thread in production request flow)."""
    document = db.get(HospitalDocument, document_id)
    if document is None:
        return
    document.status = DocumentStatus.PROCESSING.value
    db.commit()
    try:
        s = get_settings()
        path = str(Path(s.upload_dir) / document.stored_filename)
        pages = extract_pdf_text(path)
        document.page_count = len(pages)
        chunks = chunk_pages(pages)

        flagged = 0
        client = get_gemini_client()
        from pgvector.sqlalchemy import Vector  # noqa: F401 — ensures type registered
        from sqlalchemy import text as sql_text

        for item in chunks:
            embedding = client.embed(item["content"][:6000])
            flagged += 1 if item.get("injection_flagged") else 0
            db.add(DocumentChunk(
                hospital_id=document.hospital_id,
                document_id=document.id,
                page_number=item["page_number"],
                chunk_index=item["chunk_index"],
                content=item["content"],
                embedding=embedding,
            ))
        document.status = DocumentStatus.READY.value
        document.processing_meta = {"chunks": len(chunks), "injection_flagged_chunks": flagged}
        db.commit()
    except AiUnavailableError as e:
        document.status = DocumentStatus.FAILED.value
        document.error = str(e)
        db.commit()
        logger.warning("Document %s failed (AI unavailable): %s", document_id, e)
    except Exception as e:  # noqa: BLE001
        document.status = DocumentStatus.FAILED.value
        document.error = f"Processing failed: {type(e).__name__}"
        db.commit()
        logger.exception("Document %s failed", document_id)


def search(
    db: Session, hospital_id: uuid.UUID, query: str, k: int = 4,
) -> dict:
    """Hospital-isolated vector search. The hospital filter is NOT optional."""
    client = get_gemini_client()
    query_embedding = client.embed(query)
    from sqlalchemy import text as sql_text

    rows = db.execute(
        sql_text(
            """
            SELECT dc.id, dc.document_id, dc.page_number, dc.chunk_index,
                   dc.content, 1 - (dc.embedding <=> :emb) AS score,
                   hd.filename
            FROM document_chunks dc
            JOIN hospital_documents hd ON hd.id = dc.document_id
            WHERE dc.hospital_id = :hospital_id
              AND hd.deleted_at IS NULL
              AND hd.status = 'READY'
              AND dc.embedding IS NOT NULL
            ORDER BY dc.embedding <=> :emb
            LIMIT :k
            """
        ),
        {"emb": str(query_embedding), "hospital_id": str(hospital_id), "k": k},
    ).mappings().all()

    results = []
    for row in rows:
        results.append({
            "document_id": str(row["document_id"]),
            "filename": row["filename"],
            "page_number": row["page_number"],
            "chunk_index": row["chunk_index"],
            "score": round(float(row["score"]), 4),
            "content": row["content"],
            "injection_flagged": _doc_looks_suspicious(row["content"]),
        })
    return {"hospital_id": str(hospital_id), "results": results}


def search_or_empty(db: Session, hospital_id: Optional[uuid.UUID], query: str, k: int = 4) -> dict:
    """RAG that degrades gracefully: returns empty results when unavailable."""
    if hospital_id is None:
        return {"hospital_id": None, "results": []}
    try:
        return search(db, hospital_id, query, k)
    except AiUnavailableError:
        logger.info("RAG search skipped: embeddings unavailable")
        return {"hospital_id": str(hospital_id), "results": []}
    except Exception as e:  # noqa: BLE001
        logger.warning("RAG search failed: %s", e)
        return {"hospital_id": str(hospital_id), "results": []}


def has_ready_documents(db: Session, hospital_id: uuid.UUID) -> bool:
    return db.query(HospitalDocument).filter(
        HospitalDocument.hospital_id == hospital_id,
        HospitalDocument.status == DocumentStatus.READY.value,
        HospitalDocument.deleted_at.is_(None),
    ).count() > 0
