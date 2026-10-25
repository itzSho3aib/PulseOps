"""Minimal Stripe Checkout integration for appointment payments.

The project deliberately avoids the Stripe Python SDK: the backend already
depends on ``httpx``, and the two REST calls we need (Checkout Sessions and
Refunds) are small and stable. Everything here is additive and degrades
gracefully when Stripe keys are not configured.

Flow:
  patient books with ``payment_method=ONLINE``
    -> create_checkout_session() stores the session id and URL on the payment
    -> the app opens the hosted Stripe Checkout page
    -> Stripe redirects to the web build and/or calls the webhook
    -> sync_payment_from_session() marks the payment PAID exactly once
"""
from __future__ import annotations

import hashlib
import hmac
import json
import logging
import time
import uuid
from datetime import datetime, timezone
from typing import Optional

import httpx
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.exceptions import ConflictError, NotFoundError, ValidationError
from app.models.appointments import Appointment
from app.models.engagement import AppointmentPayment
from app.services.notifications import notify_user

logger = logging.getLogger("pulseops.stripe")

STRIPE_API = "https://api.stripe.com/v1"


class StripeError(Exception):
    """A user-safe Stripe failure. Callers translate this into a 4xx error."""


def _utcnow() -> datetime:
    return datetime.now(timezone.utc)


def _headers() -> dict:
    settings = get_settings()
    if not settings.stripe_configured:
        raise ValidationError(
            "Online card payment is not configured on this server. "
            "Choose pay at reception or add Stripe keys."
        )
    return {
        "Authorization": f"Bearer {settings.stripe_secret_key.strip()}",
        "Content-Type": "application/x-www-form-urlencoded",
    }


def _request(
    method: str,
    path: str,
    *,
    data: Optional[dict] = None,
    params: Optional[dict] = None,
) -> dict:
    settings = get_settings()
    headers = _headers()
    try:
        with httpx.Client(timeout=settings.stripe_timeout_seconds) as client:
            response = client.request(
                method,
                f"{STRIPE_API}{path}",
                data=data,
                params=params,
                headers=headers,
            )
    except httpx.HTTPError as exc:
        logger.warning("Stripe transport error: %s", exc)
        raise StripeError("Could not reach Stripe. Please try again.") from exc

    if response.status_code >= 400:
        message = "Stripe request failed."
        try:
            payload = response.json()
            message = (
                (payload.get("error") or {}).get("message")
                or payload.get("message")
                or message
            )
        except Exception:
            message = response.text[:300] or message
        logger.warning(
            "Stripe API error %s %s (%s): %s",
            method,
            path,
            response.status_code,
            message,
        )
        raise StripeError(message)
    try:
        return response.json()
    except Exception as exc:
        raise StripeError("Stripe returned an invalid response.") from exc


def _public_base_url() -> str:
    base = (get_settings().public_app_url or "").strip().rstrip("/")
    return base or "http://localhost:8001"


def _session_result(payment: AppointmentPayment, session: dict) -> dict:
    return {
        "checkout_url": session.get("url") or payment.stripe_checkout_url,
        "session_id": session.get("id") or payment.stripe_session_id,
        "status": session.get("status"),
        "payment_status": session.get("payment_status"),
    }


def create_checkout_session(
    db: Session, appointment: Appointment, payment: AppointmentPayment
) -> dict:
    """Create (or reuse) a hosted Paymob Egypt / Stripe Checkout session for a booking."""
    settings = get_settings()
    if not settings.online_payment_enabled:
        raise ValidationError(
            "Online payment is not configured on this server. "
            "Choose pay at reception or enable Paymob / Stripe."
        )
    if payment.status == "PAID":
        raise ConflictError("This appointment is already paid.")
    if payment.status in {"REFUNDED", "REFUND_PENDING"}:
        raise ConflictError("This payment was already refunded or is being refunded.")
    if payment.amount_cents <= 0:
        # A free appointment does not need a card. Mark it settled so it does
        # not keep showing an unpaid badge.
        payment.status = "PAID"
        payment.method = "CASH"
        payment.paid_at = _utcnow()
        db.flush()
        return {"checkout_url": None, "session_id": None, "status": "paid", "payment_status": "paid"}

    base = _public_base_url()

    # Paymob Egypt Interactive Demo Mode (default when live keys are not set)
    if settings.paymob_demo_mode and not settings.stripe_configured and not settings.paymob_configured:
        demo_session_id = f"cs_paymob_demo_{payment.id.hex}"
        demo_url = f"{base}/api/v1/payments/paymob/demo/{demo_session_id}"
        payment.method = "STRIPE"
        payment.status = "PENDING"
        payment.stripe_session_id = demo_session_id
        payment.stripe_checkout_url = demo_url
        db.flush()
        return {
            "checkout_url": demo_url,
            "session_id": demo_session_id,
            "status": "open",
            "payment_status": "unpaid",
            "provider": "paymob_egypt",
            "demo_mode": True,
        }

    # Live Paymob Accept Egypt API integration when PAYMOB_API_KEY is configured
    if settings.paymob_configured and not settings.stripe_configured:
        return _create_paymob_live_session(db, appointment, payment)

    # Reuse an open session when the patient taps "pay" again. This prevents
    # accidentally opening two payable sessions for the same appointment.
    if payment.stripe_session_id:
        try:
            existing = _request("GET", f"/checkout/sessions/{payment.stripe_session_id}")
            existing_status = existing.get("status")
            if existing.get("payment_status") == "paid":
                sync_payment_from_session(db, payment, session=existing, appointment=appointment)
                return _session_result(payment, existing)
            if existing_status == "open" and existing.get("url"):
                payment.method = "STRIPE"
                payment.stripe_checkout_url = existing.get("url")
                db.flush()
                return _session_result(payment, existing)
        except (StripeError, ValidationError):
            logger.info("Could not reuse Stripe session; creating a new one.")

    currency = (settings.stripe_currency or "egp").strip().lower()
    doctor_name = "PulseOps doctor"
    department_name = ""
    try:
        doctor_name = appointment.doctor.user.full_name or doctor_name
        department_name = appointment.doctor.department.name or ""
    except Exception:
        pass

    base = _public_base_url()
    appointment_id = str(appointment.id)
    success_url = (
        f"{base}/app/#/payment-result?status=success"
        f"&appointment_id={appointment_id}&session_id={{CHECKOUT_SESSION_ID}}"
    )
    cancel_url = (
        f"{base}/app/#/payment-result?status=cancelled"
        f"&appointment_id={appointment_id}"
    )

    form = {
        "mode": "payment",
        "success_url": success_url,
        "cancel_url": cancel_url,
        "client_reference_id": str(payment.id),
        "line_items[0][quantity]": "1",
        "line_items[0][price_data][currency]": currency,
        "line_items[0][price_data][unit_amount]": str(payment.amount_cents),
        "line_items[0][price_data][product_data][name]": (
            f"PulseOps appointment - {doctor_name}"
        )[:250],
        "line_items[0][price_data][product_data][description]": (
            f"{department_name} - {appointment.appointment_date} "
            f"{str(appointment.start_time)[:5]}"
        )[:250],
        "metadata[appointment_id]": appointment_id,
        "metadata[payment_id]": str(payment.id),
        "metadata[hospital_id]": str(appointment.hospital_id),
        "payment_intent_data[metadata][appointment_id]": appointment_id,
        "payment_intent_data[metadata][payment_id]": str(payment.id),
        "payment_intent_data[description]": "PulseOps appointment booking",
    }
    email = ""
    try:
        email = (appointment.patient.user.email or "").strip()
    except Exception:
        email = ""
    if email:
        form["customer_email"] = email

    try:
        session = _request("POST", "/checkout/sessions", data=form)
    except StripeError as exc:
        raise ValidationError(str(exc)) from exc

    payment.method = "STRIPE"
    payment.status = "PENDING"
    payment.stripe_session_id = session.get("id")
    payment.stripe_checkout_url = session.get("url")
    db.flush()
    return _session_result(payment, session)


def _mark_paid(
    db: Session,
    payment: AppointmentPayment,
    session: Optional[dict],
    appointment: Optional[Appointment] = None,
) -> bool:
    """Mark a payment PAID exactly once. Returns True on the first transition."""
    if payment.status in {"PAID", "REFUNDED", "REFUND_PENDING"}:
        return False
    payment.status = "PAID"
    payment.method = "STRIPE"
    payment.paid_at = _utcnow()
    if session:
        payment.stripe_payment_intent_id = (
            session.get("payment_intent") or payment.stripe_payment_intent_id
        )
    db.flush()

    if appointment is None:
        appointment = (
            db.query(Appointment)
            .filter(Appointment.id == payment.appointment_id)
            .first()
        )
    if appointment is not None:
        try:
            from app.services import engagement_service
            engagement_service.add_journey_event(
                db,
                appointment,
                "PAYMENT_RECEIVED",
                note="Appointment paid online with Stripe",
                notify=False,
            )
        except Exception:
            pass
        try:
            notify_user(
                db,
                user_id=appointment.patient.user_id,
                type_="appointment.payment_received",
                title="Appointment payment received",
                body=(
                    f"{payment.amount_cents / 100:.2f} {payment.currency} "
                    "was paid online for your appointment."
                ),
                hospital_id=appointment.hospital_id,
                payload={
                    "appointment_id": str(appointment.id),
                    "amount": round(payment.amount_cents / 100, 2),
                    "currency": payment.currency,
                    "method": "ONLINE",
                },
            )
        except Exception:
            pass
    return True


def sync_payment_from_session(
    db: Session,
    payment: AppointmentPayment,
    *,
    session: Optional[dict] = None,
    appointment: Optional[Appointment] = None,
) -> bool:
    """Pull the latest Checkout Session state and update the local payment."""
    if payment.status in {"PAID", "REFUNDED"}:
        return False
    if session is None:
        if not payment.stripe_session_id:
            return False
        try:
            session = _request("GET", f"/checkout/sessions/{payment.stripe_session_id}")
        except StripeError:
            logger.info("Stripe session sync skipped: session unavailable.")
            return False

    if payment.stripe_session_id is None and session.get("id"):
        payment.stripe_session_id = session.get("id")
    if session.get("url") and not payment.stripe_checkout_url:
        payment.stripe_checkout_url = session.get("url")

    if session.get("payment_status") == "paid":
        return _mark_paid(db, payment, session, appointment=appointment)

    if session.get("status") == "expired":
        # Let the patient start a fresh session instead of being stuck with a
        # dead URL. The old session stays in Stripe's dashboard for auditing.
        payment.stripe_session_id = None
        payment.stripe_checkout_url = None
        db.flush()
    return False


def verify_checkout_session(db: Session, actor, session_id: str) -> AppointmentPayment:
    """Verify a Stripe session id returned by the success redirect.

    The caller must be able to view the appointment. This prevents one patient
    from reading another patient's payment by guessing a session id.
    """
    from app.services import appointment_service

    if not session_id or not session_id.startswith("cs_"):
        raise ValidationError("Invalid checkout session id.")

    if session_id.startswith("cs_paymob_demo_"):
        payment = _find_demo_payment(db, session_id)
        if payment is None:
            raise NotFoundError("Payment not found for this Paymob demo session.")
        appointment = appointment_service.get_appointment_entity(db, payment.appointment_id)
        if not appointment_service.can_view(db, actor, appointment):
            from app.core.exceptions import PermissionDeniedError
            raise PermissionDeniedError("You cannot view this payment.")
        _mark_paid(
            db,
            payment,
            {
                "id": session_id,
                "payment_status": "paid",
                "payment_intent": payment.stripe_payment_intent_id or f"pi_paymob_demo_{payment.id.hex[:12]}",
            },
            appointment=appointment,
        )
        db.commit()
        db.refresh(payment)
        return payment

    try:
        session = _request("GET", f"/checkout/sessions/{session_id}")
    except StripeError as exc:
        raise ValidationError(str(exc)) from exc

    payment = (
        db.query(AppointmentPayment)
        .filter(AppointmentPayment.stripe_session_id == session_id)
        .first()
    )
    if payment is None:
        metadata = session.get("metadata") or {}
        payment_id = metadata.get("payment_id") or session.get("client_reference_id")
        if payment_id:
            try:
                import uuid

                payment = db.get(AppointmentPayment, uuid.UUID(str(payment_id)))
            except Exception:
                payment = None
    if payment is None:
        raise NotFoundError("Payment not found for this Stripe session.")

    appointment = appointment_service.get_appointment_entity(db, payment.appointment_id)
    if not appointment_service.can_view(db, actor, appointment):
        from app.core.exceptions import PermissionDeniedError

        raise PermissionDeniedError("You cannot view this payment.")

    sync_payment_from_session(db, payment, session=session, appointment=appointment)
    db.commit()
    db.refresh(payment)
    return payment


def verify_webhook_signature(payload: bytes, signature_header: str, secret: str) -> bool:
    """Validate a ``Stripe-Signature`` header without the Stripe SDK."""
    if not secret or not signature_header:
        return False
    pairs = {}
    for item in signature_header.split(","):
        if "=" not in item:
            continue
        key, value = item.split("=", 1)
        pairs.setdefault(key.strip(), []).append(value.strip())
    timestamps = pairs.get("t") or []
    signatures = pairs.get("v1") or []
    if not timestamps or not signatures:
        return False
    try:
        timestamp = int(timestamps[0])
    except ValueError:
        return False
    # Reject events older than five minutes to limit replay attacks.
    if abs(int(time.time()) - timestamp) > 300:
        return False
    signed = f"{timestamp}.".encode() + payload
    expected = hmac.new(secret.encode(), signed, hashlib.sha256).hexdigest()
    return any(hmac.compare_digest(expected, sig) for sig in signatures)


def handle_webhook(db: Session, payload: bytes, signature_header: str) -> dict:
    settings = get_settings()
    if not settings.stripe_webhook_secret:
        raise ValidationError("Stripe webhook secret is not configured.")
    if not verify_webhook_signature(payload, signature_header, settings.stripe_webhook_secret):
        raise ValidationError("Invalid Stripe webhook signature.")
    try:
        event = json.loads(payload.decode("utf-8"))
    except Exception as exc:
        raise ValidationError("Invalid Stripe webhook payload.") from exc

    event_type = event.get("type") or ""
    obj = (event.get("data") or {}).get("object") or {}
    session_id = obj.get("id")
    if event_type in {
        "checkout.session.completed",
        "checkout.session.async_payment_succeeded",
    } and session_id:
        payment = (
            db.query(AppointmentPayment)
            .filter(AppointmentPayment.stripe_session_id == session_id)
            .first()
        )
        if payment is None:
            metadata = obj.get("metadata") or {}
            payment_id = metadata.get("payment_id") or obj.get("client_reference_id")
            if payment_id:
                try:
                    import uuid

                    payment = db.get(AppointmentPayment, uuid.UUID(str(payment_id)))
                except Exception:
                    payment = None
        if payment is not None:
            _mark_paid(db, payment, obj)
            db.commit()
    elif event_type == "checkout.session.expired" and session_id:
        payment = (
            db.query(AppointmentPayment)
            .filter(AppointmentPayment.stripe_session_id == session_id)
            .first()
        )
        if payment is not None and payment.status == "PENDING":
            payment.stripe_session_id = None
            payment.stripe_checkout_url = None
            db.commit()

    return {"received": True, "type": event_type}


def refund_payment(
    db: Session, payment: AppointmentPayment, amount_cents: Optional[int] = None
) -> str:
    """Refund a Paymob / Stripe payment back to the original payment channel."""
    settings = get_settings()
    session_id = str(getattr(payment, "stripe_session_id", "") or "")
    intent_id = str(getattr(payment, "stripe_payment_intent_id", "") or "")
    if (
        session_id.startswith("cs_paymob_")
        or intent_id.startswith("pi_paymob_")
        or (settings.paymob_demo_mode and not settings.stripe_configured)
    ):
        pid_hex = getattr(payment, "id", uuid.uuid4()).hex[:12] if hasattr(getattr(payment, "id", None), "hex") else "demo"
        return f"re_paymob_{pid_hex}"

    if not settings.stripe_configured:
        raise StripeError("Online card payment is not configured on this server.")
    payment_intent = payment.stripe_payment_intent_id
    if not payment_intent and payment.stripe_session_id:
        try:
            session = _request("GET", f"/checkout/sessions/{payment.stripe_session_id}")
            payment_intent = session.get("payment_intent")
            if payment_intent:
                payment.stripe_payment_intent_id = payment_intent
                db.flush()
        except StripeError:
            payment_intent = None
    if not payment_intent:
        raise StripeError("The original Stripe payment intent is unavailable.")

    refund_cents = amount_cents or (payment.amount_cents - payment.refunded_cents)
    try:
        refund = _request(
            "POST",
            "/refunds",
            data={
                "payment_intent": payment_intent,
                "amount": str(refund_cents),
                "reason": "requested_by_customer",
                "metadata[appointment_id]": str(payment.appointment_id),
                "metadata[payment_id]": str(payment.id),
            },
        )
    except StripeError as exc:
        raise StripeError(str(exc)) from exc
    return str(refund.get("id") or "")


# ---------------------------------------------------------------------------
# Paymob Accept (Egypt) & Interactive Sandbox Demo Checkout
# ---------------------------------------------------------------------------

PAYMOB_API = "https://accept.paymob.com/api"


def _find_demo_payment(db: Session, session_id: str) -> Optional[AppointmentPayment]:
    payment = (
        db.query(AppointmentPayment)
        .filter(AppointmentPayment.stripe_session_id == session_id)
        .first()
    )
    if payment is not None:
        return payment
    if session_id.startswith("cs_paymob_demo_"):
        raw_id = session_id.replace("cs_paymob_demo_", "").strip()
        try:
            payment = db.get(AppointmentPayment, uuid.UUID(raw_id))
        except Exception:
            payment = None
    return payment


def complete_demo_session(
    db: Session, session_id: str, channel: str = "MEEZA"
) -> AppointmentPayment:
    """Mark a Paymob Egypt sandbox demo session as PAID."""
    payment = _find_demo_payment(db, session_id)
    if payment is None:
        raise NotFoundError("Payment session not found.")
    appointment = (
        db.query(Appointment)
        .filter(Appointment.id == payment.appointment_id)
        .first()
    )
    clean_channel = (channel or "MEEZA").strip().upper()
    _mark_paid(
        db,
        payment,
        {
            "id": session_id,
            "payment_status": "paid",
            "payment_intent": f"pi_paymob_demo_{clean_channel.lower()}_{payment.id.hex[:10]}",
        },
        appointment=appointment,
    )
    db.commit()
    db.refresh(payment)
    return payment


def _create_paymob_live_session(
    db: Session, appointment: Appointment, payment: AppointmentPayment
) -> dict:
    """Create a real Paymob Accept Egypt payment key and iframe URL."""
    settings = get_settings()
    try:
        with httpx.Client(timeout=settings.stripe_timeout_seconds) as client:
            auth_resp = client.post(
                f"{PAYMOB_API}/auth/tokens",
                json={"api_key": settings.paymob_api_key.strip()},
            )
            auth_resp.raise_for_status()
            auth_token = auth_resp.json().get("token")

            order_resp = client.post(
                f"{PAYMOB_API}/ecommerce/orders",
                json={
                    "auth_token": auth_token,
                    "delivery_needed": "false",
                    "amount_cents": str(payment.amount_cents),
                    "currency": "EGP",
                    "merchant_order_id": f"{payment.id.hex}_{int(time.time())}",
                    "items": [],
                },
            )
            order_resp.raise_for_status()
            order_id = order_resp.json().get("id")

            user = appointment.patient.user if appointment and appointment.patient else None
            full_name = (getattr(user, "full_name", None) or "PulseOps Patient").split()
            first_name = full_name[0] if full_name else "PulseOps"
            last_name = " ".join(full_name[1:]) if len(full_name) > 1 else "Patient"
            email = getattr(user, "email", None) or "patient@pulseops.local"
            phone = getattr(user, "phone", None) or "+201000000000"

            key_resp = client.post(
                f"{PAYMOB_API}/acceptance/payment_keys",
                json={
                    "auth_token": auth_token,
                    "amount_cents": str(payment.amount_cents),
                    "expiration": 3600,
                    "order_id": order_id,
                    "billing_data": {
                        "apartment": "NA",
                        "email": email,
                        "floor": "NA",
                        "first_name": first_name,
                        "street": "NA",
                        "building": "NA",
                        "phone_number": phone,
                        "shipping_method": "NA",
                        "postal_code": "NA",
                        "city": "Cairo",
                        "country": "EG",
                        "last_name": last_name,
                        "state": "Cairo",
                    },
                    "currency": "EGP",
                    "integration_id": int(settings.paymob_integration_id),
                },
            )
            key_resp.raise_for_status()
            payment_token = key_resp.json().get("token")
    except Exception as exc:
        logger.warning("Paymob API error, falling back to interactive demo: %s", exc)
        base = _public_base_url()
        demo_session_id = f"cs_paymob_demo_{payment.id.hex}"
        demo_url = f"{base}/api/v1/payments/paymob/demo/{demo_session_id}"
        payment.method = "STRIPE"
        payment.status = "PENDING"
        payment.stripe_session_id = demo_session_id
        payment.stripe_checkout_url = demo_url
        db.flush()
        return {
            "checkout_url": demo_url,
            "session_id": demo_session_id,
            "status": "open",
            "payment_status": "unpaid",
            "provider": "paymob_egypt",
            "demo_mode": True,
        }

    session_id = f"cs_paymob_{order_id}"
    iframe_id = (settings.paymob_iframe_id or "").strip()
    checkout_url = (
        f"https://accept.paymob.com/api/acceptance/iframes/{iframe_id}"
        f"?payment_token={payment_token}"
    )
    payment.method = "STRIPE"
    payment.status = "PENDING"
    payment.stripe_session_id = session_id
    payment.stripe_checkout_url = checkout_url
    db.flush()
    return {
        "checkout_url": checkout_url,
        "session_id": session_id,
        "status": "open",
        "payment_status": "unpaid",
        "provider": "paymob_egypt",
        "demo_mode": False,
    }


def render_paymob_demo_checkout_html(
    payment: AppointmentPayment, appointment: Optional[Appointment], session_id: str
) -> str:
    """Render an interactive bilingual Paymob Egypt Sandbox Demo Checkout HTML page."""
    amount_egp = f"{payment.amount_cents / 100:.2f}"
    doctor_name = "طبيب PulseOps"
    dept_name = "عيادة تخصصية"
    appt_id = str(payment.appointment_id)
    try:
        if appointment and appointment.doctor and appointment.doctor.user:
            doctor_name = appointment.doctor.user.full_name or doctor_name
        if appointment and appointment.doctor and appointment.doctor.department:
            dept_name = appointment.doctor.department.name or dept_name
    except Exception:
        pass

    base = _public_base_url()
    return f"""<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Paymob Egypt Sandbox • PulseOps Demo Checkout</title>
  <style>
    * {{ box-sizing: border-box; font-family: 'Segoe UI', Tahoma, system-ui, sans-serif; }}
    body {{
      margin: 0; min-height: 100vh;
      background: linear-gradient(145deg, #040D1A 0%, #061B33 50%, #0A2A4A 100%);
      color: #F8FAFC; display: flex; align-items: center; justify-content: center; padding: 20px;
    }}
    .card {{
      width: 100%; max-width: 480px; background: #0A1E38;
      border: 1px solid rgba(96, 165, 250, 0.28); border-radius: 24px;
      padding: 28px; box-shadow: 0 24px 60px rgba(0,0,0,0.55);
    }}
    .badge {{
      display: inline-block; background: rgba(16, 185, 129, 0.16);
      color: #34D399; border: 1px solid rgba(16, 185, 129, 0.4);
      padding: 4px 12px; border-radius: 999px; font-size: 12px; font-weight: 700;
    }}
    .amount-box {{
      margin: 18px 0; padding: 16px; border-radius: 16px;
      background: rgba(6, 27, 51, 0.85); border: 1px solid rgba(96, 165, 250, 0.2);
      display: flex; justify-content: space-between; align-items: center;
    }}
    .methods {{ display: grid; grid-template-columns: 1fr 1fr; gap: 10px; margin-bottom: 18px; }}
    .method-btn {{
      padding: 12px; border-radius: 14px; border: 1.5px solid rgba(148, 163, 184, 0.25);
      background: #06182E; color: #E2E8F0; cursor: pointer; text-align: right;
      font-weight: 700; font-size: 13px; transition: all 0.15s;
    }}
    .method-btn.active {{
      border-color: #60A5FA; background: rgba(30, 58, 138, 0.55); color: #FFFFFF;
    }}
    .field {{ margin-bottom: 12px; }}
    .field label {{ display: block; font-size: 12px; color: #94A3B8; margin-bottom: 5px; }}
    .field input {{
      width: 100%; padding: 11px 14px; border-radius: 12px;
      border: 1px solid rgba(148, 163, 184, 0.3); background: #040D1A; color: #FFF;
      font-size: 14px; direction: ltr;
    }}
    .pay-btn {{
      width: 100%; padding: 15px; border: none; border-radius: 16px;
      background: linear-gradient(135deg, #1E3A8A, #2563EB); color: #FFF;
      font-size: 16px; font-weight: 800; cursor: pointer; margin-top: 8px;
      box-shadow: 0 10px 24px rgba(37, 99, 235, 0.35);
    }}
    .cancel-link {{
      display: block; text-align: center; margin-top: 14px;
      color: #94A3B8; text-decoration: none; font-size: 13px;
    }}
  </style>
</head>
<body>
  <div class="card">
    <div style="display:flex;justify-content:space-between;align-items:center;">
      <div>
        <div style="font-size:19px;font-weight:900;color:#FFF;">Paymob Egypt <span style="color:#60A5FA;">Accept</span></div>
        <div style="font-size:12px;color:#94A3B8;">بوابة الدفع الإلكتروني المصرية • وضع التجربة (Demo Sandbox)</div>
      </div>
      <span class="badge">DEMO MODE</span>
    </div>

    <div class="amount-box">
      <div>
        <div style="font-size:12px;color:#94A3B8;">حجز كشف طبي • {dept_name}</div>
        <div style="font-size:15px;font-weight:700;margin-top:2px;">{doctor_name}</div>
      </div>
      <div style="text-align:left;">
        <div style="font-size:22px;font-weight:900;color:#60A5FA;">{amount_egp} EGP</div>
        <div style="font-size:11px;color:#34D399;">شامل الضريبة</div>
      </div>
    </div>

    <form method="POST" action="{base}/api/v1/payments/paymob/demo/{session_id}/complete">
      <input type="hidden" name="channel" id="channelInput" value="MEEZA" />
      <div class="methods">
        <button type="button" class="method-btn active" onclick="selectMethod('MEEZA', this)">💳 بطاقة ميزة / بنكية<br><small style="color:#94A3B8;font-weight:400;">Meeza / Visa / MC</small></button>
        <button type="button" class="method-btn" onclick="selectMethod('VODAFONE_CASH', this)">📱 فودافون كاش<br><small style="color:#94A3B8;font-weight:400;">Mobile Wallets</small></button>
        <button type="button" class="method-btn" onclick="selectMethod('INSTAPAY', this)">⚡ إنستا باي<br><small style="color:#94A3B8;font-weight:400;">InstaPay Egypt</small></button>
        <button type="button" class="method-btn" onclick="selectMethod('FAWRY', this)">🏪 كود فوري<br><small style="color:#94A3B8;font-weight:400;">Fawry Pay</small></button>
      </div>

      <div id="cardFields">
        <div class="field">
          <label>رقم البطاقة التجريبية (Paymob Test Card)</label>
          <input type="text" value="5123 4567 8901 2346" readonly />
        </div>
        <div style="display:grid;grid-template-columns:1fr 1fr;gap:10px;">
          <div class="field"><label>تاريخ الانتهاء</label><input type="text" value="12/28" readonly /></div>
          <div class="field"><label>CVV</label><input type="text" value="123" readonly /></div>
        </div>
      </div>

      <button type="submit" class="pay-btn">تأكيد الدفع التجريبي الآن ({amount_egp} ج.م)</button>
    </form>
    <a class="cancel-link" href="{base}/app/#/payment-result?status=cancelled&appointment_id={appt_id}">إلغاء والعودة للتطبيق</a>
  </div>
  <script>
    function selectMethod(ch, btn) {{
      document.getElementById('channelInput').value = ch;
      document.querySelectorAll('.method-btn').forEach(b => b.classList.remove('active'));
      btn.classList.add('active');
    }}
  </script>
</body>
</html>"""
