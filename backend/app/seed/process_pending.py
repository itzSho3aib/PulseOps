"""Processes PENDING RAG documents. Run after seeding with a configured Gemini
key:  python -m app.seed.process_pending
Documents without an available AI service stay PENDING and can be retried."""
import sys

from app.ai.rag import process_document
from app.database.session import SessionLocal
from app.models.documents import HospitalDocument
from app.models.enums import DocumentStatus


def main():
    db = SessionLocal()
    try:
        pending = db.query(HospitalDocument).filter(
            HospitalDocument.status == DocumentStatus.PENDING.value
        ).all()
        print(f">> Processing {len(pending)} pending documents")
        for document in pending:
            process_document(db, document.id)
            print(f"   {document.filename}: {document.status}")
    finally:
        db.close()


if __name__ == "__main__":
    main()
