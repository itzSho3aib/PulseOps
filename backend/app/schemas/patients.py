import re
import uuid

from pydantic import BaseModel, Field, field_validator


def normalize_barcode_value(value: str) -> str:
    """Normalize keyboard-wedge scanner input without accepting arbitrary text."""
    normalized = value.strip().upper().replace(" ", "")
    if not re.fullmatch(r"PO-[A-F0-9]{12}", normalized):
        raise ValueError("Invalid patient barcode.")
    return normalized


class BarcodeLookupRequest(BaseModel):
    barcode: str = Field(min_length=8, max_length=24)

    @field_validator("barcode")
    @classmethod
    def validate_barcode(cls, value: str) -> str:
        return normalize_barcode_value(value)


class BarcodeCheckInRequest(BarcodeLookupRequest):
    appointment_id: uuid.UUID
    force: bool = False
