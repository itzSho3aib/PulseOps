"""Unit tests for the two appointment payment options and Stripe helpers."""
import hashlib
import hmac
import time
import uuid
from types import SimpleNamespace
from unittest.mock import MagicMock

from app.services import engagement_service, stripe_service


def _payment(**overrides):
    values = {
        "id": uuid.uuid4(),
        "appointment_id": uuid.uuid4(),
        "amount_cents": 40000,
        "refunded_cents": 0,
        "currency": "EGP",
        "status": "PENDING",
        "method": "CASH",
        "stripe_session_id": None,
        "stripe_checkout_url": None,
        "stripe_payment_intent_id": None,
        "paid_at": None,
        "created_at": None,
    }
    values.update(overrides)
    return SimpleNamespace(**values)


def _appointment():
    return SimpleNamespace(
        id=uuid.uuid4(),
        patient=SimpleNamespace(user_id=uuid.uuid4()),
    )


def test_payment_method_choices_map_to_storage_methods():
    assert engagement_service.normalize_payment_method("ONLINE") == "STRIPE"
    assert engagement_service.normalize_payment_method("stripe") == "STRIPE"
    assert engagement_service.normalize_payment_method("RECEPTION") == "CASH"
    assert engagement_service.normalize_payment_method(None) == "CASH"
    assert engagement_service.normalize_payment_method("CARD") == "STRIPE"


def test_prepare_payment_does_not_debit_wallet(monkeypatch):
    payment = _payment()
    db = MagicMock()
    appointment = _appointment()
    charged = []
    monkeypatch.setattr(
        engagement_service, "get_or_create_payment", lambda db_, appt: payment
    )
    monkeypatch.setattr(
        engagement_service,
        "charge_appointment",
        lambda db_, appt: charged.append(appt) or payment,
    )

    result = engagement_service.prepare_appointment_payment(
        db, appointment, payment_method="ONLINE"
    )

    assert result is payment
    assert payment.method == "STRIPE"
    assert payment.status == "PENDING"
    assert charged == []
    db.flush.assert_called()


def test_prepare_reception_payment_marks_cash(monkeypatch):
    payment = _payment()
    db = MagicMock()
    appointment = _appointment()
    monkeypatch.setattr(
        engagement_service, "get_or_create_payment", lambda db_, appt: payment
    )

    engagement_service.prepare_appointment_payment(
        db, appointment, payment_method="RECEPTION"
    )

    assert payment.method == "CASH"
    assert payment.status == "PENDING"


def test_payment_out_exposes_pending_method_and_flags():
    output = engagement_service.payment_out(_payment(method="STRIPE"))

    assert output["method"] == "STRIPE"
    assert output["online"] is True
    assert output["status"] == "PENDING"
    assert output["refund_pending"] is False


def test_stripe_refund_does_not_credit_wallet(monkeypatch):
    payment = _payment(status="PAID", method="STRIPE")
    appointment = _appointment()
    db = MagicMock()
    db.query.return_value.filter.return_value.first.return_value = payment
    credited = []
    monkeypatch.setattr(
        engagement_service,
        "credit_wallet",
        lambda *args, **kwargs: credited.append(True),
    )
    monkeypatch.setattr(
        stripe_service, "refund_payment", lambda *args, **kwargs: "re_test"
    )

    refunded, refund_id = engagement_service.refund_payment_for_cancellation(
        db, appointment
    )

    assert refunded == 40000
    assert refund_id == "re_test"
    assert payment.status == "REFUNDED"
    assert payment.refunded_cents == 40000
    assert credited == []


def test_failed_stripe_refund_marks_refund_pending(monkeypatch):
    def fail_refund(*args, **kwargs):
        raise stripe_service.StripeError("Stripe unavailable")

    payment = _payment(status="PAID", method="STRIPE")
    appointment = _appointment()
    db = MagicMock()
    db.query.return_value.filter.return_value.first.return_value = payment
    monkeypatch.setattr(stripe_service, "refund_payment", fail_refund)

    refunded, refund_id = engagement_service.refund_payment_for_cancellation(
        db, appointment
    )

    assert refunded == 40000
    assert refund_id is None
    assert payment.status == "REFUND_PENDING"


def test_stripe_webhook_signature_roundtrip():
    payload = b'{"type":"checkout.session.completed"}'
    secret = "whsec_test"
    timestamp = int(time.time())
    signature = hmac.new(
        secret.encode(), f"{timestamp}.".encode() + payload, hashlib.sha256
    ).hexdigest()
    header = f"t={timestamp},v1={signature}"

    assert stripe_service.verify_webhook_signature(payload, header, secret) is True
    assert (
        stripe_service.verify_webhook_signature(payload, header, "wrong_secret")
        is False
    )
    assert stripe_service.verify_webhook_signature(payload, "", secret) is False
