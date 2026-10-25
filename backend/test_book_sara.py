import requests

BASE = "http://127.0.0.1:8001/api/v1"
r2 = requests.post(f"{BASE}/auth/login", json={"email": "patient.sara@pulseops.dev", "password": "Password@123!"})
token = r2.json()["data"]["tokens"]["access_token"]
headers = {"Authorization": f"Bearer {token}"}
book_payload = {
    "doctor_id": "doc_1",
    "date": "2026-10-21",
    "start_time": "14:30:00",
    "booking_source": "web"
}
r3 = requests.post(f"{BASE}/appointments", json=book_payload, headers=headers)
print("Create appointment status:", r3.status_code)
print("Create appointment body:", r3.json())
