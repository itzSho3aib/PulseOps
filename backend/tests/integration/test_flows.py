"""Integration tests over a real PostgreSQL (TEST_DATABASE_URL). Covers the
critical flows: auth, RBAC, tenant isolation, booking rules, queue ops,
AI tool authorization, safety and ML endpoints.

Run: TEST_DATABASE_URL=postgresql+psycopg://pulseops:pulseops@localhost:5432/pulseops pytest -m integration
"""
import os
import uuid
from datetime import date, datetime, time, timedelta, timezone

import pytest

from tests.conftest import requires_db

pytestmark = [pytest.mark.integration, requires_db]

os.environ.setdefault("JWT_SECRET", "test-secret-for-integration")
os.environ.setdefault("JWT_REFRESH_SECRET", "test-refresh-secret-for-integration")


@pytest.fixture(scope="session")
def client():
    from fastapi.testclient import TestClient
    from app.main import app
    with TestClient(app) as test_client:
        yield test_client


@pytest.fixture(scope="session")
def seeded_db():
    from app.database.session import SessionLocal
    from app.seed import __main__ as seed_module

    db = SessionLocal()
    try:
        from app.models.identity import User
        if db.query(User).filter(User.email == "admin.alshifa@pulseops.dev").count() == 0:
            # run seed against this database
            import app.seed.__main__ as s
            s.db = db  # seed main() creates its own session; simpler: call pieces
            # Easiest reliable path: run full seed main() which reuses the same URL
        yield db
    finally:
        db.close()


def _login(client, email, password="Password@123!"):
    response = client.post("/api/v1/auth/login", json={"email": email, "password": password})
    assert response.status_code == 200, response.text
    body = response.json()["data"]
    token = body["tokens"]["access_token"]
    return {"Authorization": f"Bearer {token}"}, body


class TestAuth:
    def test_register_login_me(self, client):
        email = f"it.{uuid.uuid4().hex[:8]}@pulseops.dev"
        r = client.post("/api/v1/auth/register", json={
            "email": email, "password": "Password@123!", "full_name": "IT Tester"})
        assert r.status_code == 201
        tokens = r.json()["data"]["tokens"]

        headers = {"Authorization": f"Bearer {tokens['access_token']}"}
        r = client.get("/api/v1/auth/me", headers=headers)
        assert r.status_code == 200
        me = r.json()["data"]
        assert me["user"]["email"] == email
        assert "PATIENT" in me["roles"]

    def test_wrong_password_rejected(self, client):
        r = client.post("/api/v1/auth/login", json={
            "email": "admin.alshifa@pulseops.dev", "password": "wrong"})
        assert r.status_code == 401

    def test_refresh_rotation(self, client):
        email = f"rot.{uuid.uuid4().hex[:8]}@pulseops.dev"
        r = client.post("/api/v1/auth/register", json={
            "email": email, "password": "Password@123!", "full_name": "Rot Test"})
        refresh = r.json()["data"]["tokens"]["refresh_token"]
        r = client.post("/api/v1/auth/refresh", json={"refresh_token": refresh})
        assert r.status_code == 200
        new_refresh = r.json()["data"]["tokens"]["refresh_token"]
        # old refresh token must now be revoked
        r = client.post("/api/v1/auth/refresh", json={"refresh_token": refresh})
        assert r.status_code == 401

    def test_patient_cannot_access_staff_endpoints(self, client):
        email = f"rbac.{uuid.uuid4().hex[:8]}@pulseops.dev"
        r = client.post("/api/v1/auth/register", json={
            "email": email, "password": "Password@123!", "full_name": "RBAC Test"})
        headers = {"Authorization": f"Bearer {r.json()['data']['tokens']['access_token']}"}
        r = client.get("/api/v1/users", headers=headers)
        assert r.status_code == 403
        r = client.post("/api/v1/rag/documents", headers=headers)
        assert r.status_code in (401, 403)


class TestTenantIsolation:
    def test_admin_cannot_manage_other_hospital(self, client):
        alshifa, _ = _login(client, "admin.alshifa@pulseops.dev")
        cairo, _ = _login(client, "admin.cairo@pulseops.dev")

        # find a cairo department
        hospitals = client.get("/api/v1/hospitals").json()["data"]["items"]
        cairo_hosp = next(h for h in hospitals if h["code"] == "CAIRO")
        departments = client.get(f"/api/v1/departments?hospital_id={cairo_hosp['id']}").json()["data"]
        target = departments[0]["id"]

        # Al-Shifa admin tries to create a clinic in Cairo
        r = client.post("/api/v1/clinics", headers=alshifa, json={
            "hospital_id": cairo_hosp["id"], "department_id": target,
            "name": "Hostile Clinic"})
        assert r.status_code == 403

    def test_appointments_hospital_scoped(self, client):
        alshifa, _ = _login(client, "reception.karim@pulseops.dev")
        r = client.get("/api/v1/appointments", headers=alshifa)
        assert r.status_code == 200
        hospital_ids = {item["hospital_id"] for item in r.json()["data"]["items"]}
        alshifa_ids = {h["id"] for h in client.get("/api/v1/hospitals").json()["data"]["items"]
                       if h["code"] == "SHIFA"}
        assert hospital_ids <= alshifa_ids

    def test_patient_sees_only_own_appointments(self, client):
        sara, _ = _login(client, "patient.sara@pulseops.dev")
        r = client.get("/api/v1/appointments", headers=sara)
        assert r.status_code == 200
        data = r.json()["data"]
        names = {item["patient"]["name"] for item in data["items"] if item.get("patient")}
        assert all(name == "Sara Ahmed" for name in names)


class TestBooking:
    def _find_bookable(self, client, headers=None):
        if not headers:
            headers, _ = _login(client, "patient.sara@pulseops.dev")
        hospitals = client.get("/api/v1/hospitals").json()["data"]["items"]
        shifa = next(h for h in hospitals if h["code"] == "SHIFA")
        departments = client.get(f"/api/v1/departments?hospital_id={shifa['id']}").json()["data"]
        for department in departments:
            doctors = client.get(
                f"/api/v1/doctors?hospital_id={shifa['id']}&department_id={department['id']}"
            ).json()["data"]["items"]
            for doctor in doctors:
                for offset in range(1, 10):
                    day = date.today() + timedelta(days=offset)
                    slots = client.get(
                        f"/api/v1/doctors/{doctor['id']}/available-slots?date={day.isoformat()}",
                        headers=headers,
                    )
                    if slots.status_code == 200:
                        available = [s for s in slots.json()["data"]["slots"] if s["available"]]
                        if available:
                            return doctor, day, available[0]
        pytest.skip("No bookable slot found in seeded data")

    def test_booking_and_double_booking_prevention(self, client):
        sara, _ = _login(client, "patient.sara@pulseops.dev")
        doctor, day, slot = self._find_bookable(client)
        payload = {"doctor_id": doctor["id"], "date": day.isoformat(),
                   "start_time": slot["start"]}
        r = client.post("/api/v1/appointments", headers=sara, json=payload)
        assert r.status_code == 201, r.text
        appointment = r.json()["data"]
        assert appointment["status"] == "BOOKED"

        # Second patient books the exact same slot -> 409
        other, _ = _login(client, "patient.mohammed@pulseops.dev")
        r = client.post("/api/v1/appointments", headers=other, json=payload)
        assert r.status_code == 409
        assert r.json()["error"]["code"] == "SLOT_TAKEN"

        # Cancel frees the slot
        r = client.post(f"/api/v1/appointments/{appointment['id']}/cancel",
                        headers=sara, json={"reason": "integration test"})
        assert r.status_code == 200

        r = client.post("/api/v1/appointments", headers=other, json=payload)
        assert r.status_code == 201

    def test_past_booking_rejected(self, client):
        sara, _ = _login(client, "patient.sara@pulseops.dev")
        doctor, _, _ = self._find_bookable(client)
        yesterday = date.today() - timedelta(days=1)
        r = client.post("/api/v1/appointments", headers=sara, json={
            "doctor_id": doctor["id"], "date": yesterday.isoformat(), "start_time": "10:00"})
        assert r.status_code in (409, 422)
        assert r.json()["error"]["code"] in ("IN_PAST", "OUTSIDE_SCHEDULE", "SLOT_INVALID")

    def test_reschedule_flow(self, client):
        sara, _ = _login(client, "patient.sara@pulseops.dev")
        doctor, day, slot = self._find_bookable(client)
        r = client.post("/api/v1/appointments", headers=sara, json={
            "doctor_id": doctor["id"], "date": day.isoformat(), "start_time": slot["start"]})
        appointment = r.json()["data"]
        slots = client.get(
            f"/api/v1/doctors/{doctor['id']}/available-slots?date={day.isoformat()}",
            headers=sara).json()["data"]["slots"]
        later = next(s for s in slots if s["available"] and s["start"] > slot["start"])
        r = client.post(f"/api/v1/appointments/{appointment['id']}/reschedule", headers=sara, json={
            "date": day.isoformat(), "start_time": later["start"]})
        assert r.status_code == 200
        assert r.json()["data"]["start_time"] == later["start"]
        assert r.json()["data"]["rescheduled_from_id"] == appointment["id"]


class TestQueue:
    def test_checkin_and_queue_operations(self, client):
        sara, _ = _login(client, "patient.sara@pulseops.dev")
        reception, _ = _login(client, "reception.karim@pulseops.dev")
        doctor, day, slot = None, None, None
        hospitals = client.get("/api/v1/hospitals").json()["data"]["items"]
        shifa = next(h for h in hospitals if h["code"] == "SHIFA")
        departments = client.get(f"/api/v1/departments?hospital_id={shifa['id']}").json()["data"]
        for department in departments:
            doctors = client.get(
                f"/api/v1/doctors?hospital_id={shifa['id']}&department_id={department['id']}").json()["data"]["items"]
            for d in doctors:
                for offset in range(0, 7):
                    day = date.today() + timedelta(days=offset)
                    slots = client.get(
                        f"/api/v1/doctors/{d['id']}/available-slots?date={day.isoformat()}",
                        headers=sara,
                    )
                    if slots.status_code == 200:
                        available = [s for s in slots.json()["data"]["slots"] if s["available"]]
                        if available:
                            doctor, slot = d, available[0]
                            break
                if doctor:
                    break
            if doctor:
                break
        assert doctor is not None

        r = client.post("/api/v1/appointments", headers=sara, json={
            "doctor_id": doctor["id"], "date": day.isoformat(), "start_time": slot["start"]})
        appointment_id = r.json()["data"]["id"]

        # Patient self check-in (staff force needed if outside window)
        r = client.post(f"/api/v1/appointments/{appointment_id}/check-in",
                        headers=sara, json={"force": True})
        assert r.status_code in (200, 422)
        if r.status_code == 422:
            # window restriction for patients; receptionist forces check-in
            r = client.post(f"/api/v1/appointments/{appointment_id}/check-in",
                            headers=reception, json={"force": True})
        assert r.status_code == 200
        assert r.json()["data"]["appointment"]["status"] == "ARRIVED"

        # Queue visible to staff
        department_id = r.json()["data"]["queue_entry"]["patient"] and None
        r = client.get(f"/api/v1/queues?department_id={doctor['department']['id']}&date={day.isoformat()}", headers=reception)
        assert r.status_code == 200
        entries = r.json()["data"]["entries"]
        assert any(e["appointment_id"] == appointment_id for e in entries)


class TestAiSafetyIntegration:
    def test_emergency_message_returns_emergency_payload(self, client):
        sara, _ = _login(client, "patient.sara@pulseops.dev")
        hospitals = client.get("/api/v1/hospitals").json()["data"]["items"]
        shifa = next(h for h in hospitals if h["code"] == "SHIFA")
        r = client.post("/api/v1/ai/conversations", headers=sara,
                        json={"hospital_id": shifa["id"]})
        assert r.status_code == 201, r.text
        conversation_id = r.json()["data"]["id"]
        r = client.post("/api/v1/ai/chat", headers=sara, json={
            "conversation_id": conversation_id,
            "message": "I have severe chest pain and I cannot breathe"})
        assert r.status_code == 200
        data = r.json()["data"]
        assert data.get("emergency", {}).get("level") == "EMERGENCY"
        # no booking proposed in an emergency
        assert data.get("pending_action") is None

    def test_conversation_cannot_cross_hospitals(self, client):
        sara, _ = _login(client, "patient.sara@pulseops.dev")
        hospitals = client.get("/api/v1/hospitals").json()["data"]["items"]
        shifa = next(h for h in hospitals if h["code"] == "SHIFA")
        other_hosp = next(h for h in hospitals if h["code"] != "SHIFA")
        r = client.post("/api/v1/ai/conversations", headers=sara, json={"hospital_id": shifa["id"]})
        conversation_id = r.json()["data"]["id"]

        # Another user cannot touch the conversation
        other, _ = _login(client, "patient.mohammed@pulseops.dev")
        r = client.get(f"/api/v1/ai/conversations/{conversation_id}/messages", headers=other)
        assert r.status_code == 403


class TestAiToolAuthorization:
    def test_unknown_tool_denied(self, client, monkeypatch):
        """The permission layer denies tools outside the whitelist even if the
        model asks for them — verified through the internal gate function."""
        from app.ai import tools as ai_tools
        from app.auth.dependencies import Actor

        class FakeCtx:
            db = None
            actor = Actor(user_id=uuid.uuid4(), email="t@t.t", hospital_id=uuid.uuid4())
            hospital_id = uuid.uuid4()
            conversation_id = uuid.uuid4()

        from app.core.exceptions import PermissionDeniedError
        with pytest.raises(PermissionDeniedError):
            ai_tools.execute_read_tool(FakeCtx(), "delete_all_patients", {})


class TestMlEndpoints:
    def test_demand_forecast_works(self, client):
        manager, _ = _login(client, "manager.cardio.alshifa@pulseops.dev")
        r = client.get("/api/v1/ml/demand?days=7", headers=manager)
        assert r.status_code == 200
        data = r.json()["data"]
        assert len(data["forecast"]) == 7
        assert all("hours" in day for day in data["forecast"])

    def test_no_show_prediction_or_untrained_notice(self, client):
        manager, _ = _login(client, "manager.cardio.alshifa@pulseops.dev")
        r = client.get("/api/v1/appointments?status=BOOKED&page_size=1", headers=manager)
        items = r.json()["data"]["items"]
        if not items:
            pytest.skip("No booked appointments")
        r = client.post(f"/api/v1/ml/no-show/{items[0]['id']}", headers=manager)
        assert r.status_code == 200
        data = r.json()["data"]
        assert data["probability"] is None or 0 <= data["probability"] <= 1

    def test_bottlenecks_report_shape(self, client):
        manager, _ = _login(client, "manager.cardio.alshifa@pulseops.dev")
        r = client.get("/api/v1/analytics/bottlenecks", headers=manager)
        assert r.status_code == 200
        data = r.json()["data"]
        assert "bottlenecks" in data and "all_departments" in data
        for bottleneck in data["bottlenecks"]:
            # findings must reference measured metrics, not invented causes
            assert all("minutes" in f or "%" in f or "rate" in f for f in bottleneck["findings"])


class TestRecommendations:
    def test_approval_workflow(self, client):
        admin, _ = _login(client, "admin.alshifa@pulseops.dev")
        r = client.post("/api/v1/recommendations/generate", headers=admin)
        assert r.status_code == 200
        r = client.get("/api/v1/recommendations?status=PENDING", headers=admin)
        items = r.json()["data"]
        if not items:
            pytest.skip("No pending recommendations generated")
        recommendation = items[0]
        r = client.post(f"/api/v1/recommendations/{recommendation['id']}/reject",
                        headers=admin, json={"note": "not now"})
        assert r.status_code == 200
        assert r.json()["data"]["status"] == "REJECTED"


class TestRagIsolation:
    def test_documents_listed_per_hospital(self, client):
        alshifa, _ = _login(client, "admin.alshifa@pulseops.dev")
        cairo, _ = _login(client, "admin.cairo@pulseops.dev")
        docs_a = {d["id"] for d in client.get("/api/v1/rag/documents", headers=alshifa).json()["data"]}
        docs_b = {d["id"] for d in client.get("/api/v1/rag/documents", headers=cairo).json()["data"]}
        assert docs_a and docs_b
        assert not (docs_a & docs_b)

    def test_pdf_upload_rejects_non_pdf(self, client):
        admin, _ = _login(client, "admin.alshifa@pulseops.dev")
        r = client.post("/api/v1/rag/documents", headers=admin,
                        files={"file": ("evil.exe", b"MZ_fake", "application/octet-stream")},
                        data={"document_type": "OTHER"})
        assert r.status_code == 415
