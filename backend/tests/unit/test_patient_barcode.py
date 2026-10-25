import re

import pytest
from pydantic import ValidationError

from app.models.people import generate_patient_identifier
from app.schemas.patients import BarcodeCheckInRequest, BarcodeLookupRequest, normalize_barcode_value


class TestPatientBarcodeContract:
    def test_identifier_is_opaque_code128_safe_value(self):
        value = generate_patient_identifier()
        assert re.fullmatch(r"PO-[A-F0-9]{12}", value)

    @pytest.mark.parametrize(
        ("scanned", "expected"),
        [
            ("po-a1b2c3d4e5f6", "PO-A1B2C3D4E5F6"),
            ("  PO-A1B2 C3D4E5F6 ", "PO-A1B2C3D4E5F6"),
        ],
    )
    def test_keyboard_wedge_input_is_normalized(self, scanned, expected):
        assert normalize_barcode_value(scanned) == expected
        assert BarcodeLookupRequest(barcode=scanned).barcode == expected

    @pytest.mark.parametrize("scanned", ["", "QR:patient-123", "PO-1234", "PO-ABCDEFGHIJKL"])
    def test_invalid_or_non_linear_codes_are_rejected(self, scanned):
        with pytest.raises(ValidationError):
            BarcodeLookupRequest(barcode=scanned)

    def test_check_in_contract_inherits_normalization(self):
        payload = BarcodeCheckInRequest(
            barcode="po-a1b2c3d4e5f6",
            appointment_id="7b4a7a5c-8cc4-435b-bcf0-219c582d4f42",
        )
        assert payload.barcode == "PO-A1B2C3D4E5F6"
        assert payload.force is False
