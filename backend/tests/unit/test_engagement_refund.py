"""Unit tests for the idempotent cancellation refund helper."""
import uuid
from types import SimpleNamespace
from unittest.mock import MagicMock

from app.services import engagement_service


def _fake_db(payment):
    db = MagicMock()
    db.query.return_value.filter.return_value.first.return_value = payment
    return db


def _fake_appointment():
    return SimpleNamespace(
        id=uuid.uuid4(),
        patient=SimpleNamespace(user_id=uuid.uuid4()),
    )


def test_refund_paid_appointment_credits_wallet_once(monkeypatch):
    payment = SimpleNamespace(
        status="PAID",
        amount_cents=40000,
        refunded_cents=0,
    )
    appointment = _fake_appointment()
    db = _fake_db(payment)
    credited = []

    def fake_credit_wallet(db_, user_id, cents, **kwargs):
        credited.append((user_id, cents, kwargs))
        return SimpleNamespace(id=uuid.uuid4())

    monkeypatch.setattr(engagement_service, "credit_wallet", fake_credit_wallet)

    refunded, tx_id = engagement_service.refund_payment_for_cancellation(
        db, appointment, reason="Cancelled"
    )

    assert refunded == 40000
    assert tx_id is not None
    assert payment.refunded_cents == 40000
    assert payment.status == "REFUNDED"
    assert len(credited) == 1
    assert credited[0][1] == 40000

    # Repeated calls (e.g. explicit refund endpoint then cancel) must not
    # credit the wallet a second time.
    again, again_tx = engagement_service.refund_payment_for_cancellation(db, appointment)
    assert again == 0
    assert again_tx is None
    assert len(credited) == 1


def test_refund_is_noop_when_no_payment_exists():
    appointment = _fake_appointment()
    db = _fake_db(None)

    refunded, tx_id = engagement_service.refund_payment_for_cancellation(db, appointment)

    assert refunded == 0
    assert tx_id is None


def test_refund_is_noop_when_payment_is_pending():
    payment = SimpleNamespace(status="PENDING", amount_cents=40000, refunded_cents=0)
    appointment = _fake_appointment()
    db = _fake_db(payment)

    refunded, tx_id = engagement_service.refund_payment_for_cancellation(db, appointment)

    assert refunded == 0
    assert tx_id is None
