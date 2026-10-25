import urllib.request
import urllib.parse
import json
import sys
from datetime import date

BASE_URL = "http://localhost:8001/api/v1"

def post_json(endpoint, data, token=None):
    url = f"{BASE_URL}{endpoint}"
    payload = json.dumps(data).encode("utf-8") if isinstance(data, dict) else data
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(url, data=payload, headers=headers, method="POST")
    try:
        with urllib.request.urlopen(req) as resp:
            return resp.status, json.loads(resp.read().decode())
    except urllib.error.HTTPError as e:
        body = e.read().decode()
        return e.code, json.loads(body) if body.startswith("{") else body

def get_json(endpoint, token=None):
    url = f"{BASE_URL}{endpoint}"
    headers = {}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    req = urllib.request.Request(url, headers=headers, method="GET")
    try:
        with urllib.request.urlopen(req) as resp:
            return resp.status, json.loads(resp.read().decode())
    except urllib.error.HTTPError as e:
        body = e.read().decode()
        return e.code, json.loads(body) if body.startswith("{") else body

def extract_token(login_res):
    if not isinstance(login_res, dict):
        return None
    data = login_res.get("data", login_res)
    tokens = data.get("tokens", {})
    return tokens.get("access_token") or data.get("access_token")

def main():
    print("==================================================")
    print("PULSEOPS END-TO-END PATIENT BARCODE & ATTENDANCE AUDIT")
    print("==================================================")

    # 1. Patient Login
    print("\n--- 1. Authenticating Patient (Sara Ahmed) ---")
    status, login_res = post_json("/auth/login", {
        "email": "patient.sara@pulseops.dev",
        "password": "Password@123!"
    })
    assert status == 200, f"Login failed: {login_res}"
    patient_token = extract_token(login_res)
    print("[OK] Patient logged in successfully.")

    # 2. Get Code 128 Barcode
    print("\n--- 2. Fetching Patient Code 128 Barcode Identifier ---")
    status, barcode_res = get_json("/patients/me/barcode", patient_token)
    assert status == 200, f"Barcode fetch failed: {barcode_res}"
    barcode_data = barcode_res.get("data", {})
    identifier = barcode_data.get("barcode_value") or barcode_data.get("patient_identifier")
    symbology = barcode_data.get("symbology")
    print(f"[OK] Barcode Identifier: {identifier}")
    print(f"[OK] Symbology: {symbology}")
    assert identifier.startswith("PO-"), f"Invalid format: {identifier}"
    assert symbology == "CODE128", f"Unexpected symbology: {symbology}"

    # 3. Receptionist Login
    print("\n--- 3. Authenticating Reception Desk (Karim Mahmoud) ---")
    status, rec_login = post_json("/auth/login", {
        "email": "reception.karim@pulseops.dev",
        "password": "Password@123!"
    })
    assert status == 200, f"Reception login failed: {rec_login}"
    rec_token = extract_token(rec_login)
    hospital_name = rec_login.get("data", {}).get("active_hospital", {}).get("name", "Active Hospital")
    hospital_id = rec_login.get("data", {}).get("active_hospital", {}).get("id")
    print(f"[OK] Receptionist authenticated at: {hospital_name} (ID: {hospital_id})")

    # 4. Check or create today's appointment for Sara
    today_str = date.today().isoformat()
    print(f"\n--- 4. Ensuring Today's Appointment for Patient ({today_str}) ---")
    status, doctors_res = get_json(f"/doctors?hospital_id={hospital_id}", rec_token)
    doctors = doctors_res.get("data", {}).get("items", []) if isinstance(doctors_res, dict) else []
    
    if not doctors:
        status, doctors_res = get_json("/doctors", rec_token)
        doctors = doctors_res.get("data", {}).get("items", [])

    assert len(doctors) > 0, "No doctors available in test database."
    selected_doc = doctors[0]
    doc_id = selected_doc["id"]
    doc_name = selected_doc.get("name", "Dr. Ahmed")
    print(f"[OK] Selected Doctor: {doc_name} (ID: {doc_id})")

    # Book appointment for today
    book_payload = {
        "doctor_id": doc_id,
        "date": today_str,
        "start_time": "11:30",
        "booking_source": "RECEPTION"
    }
    # Receptionist books on behalf of Sara using Sara's patient ID or Sara books
    status, my_appts = get_json("/appointments?mine=true", patient_token)
    today_appt = None
    for a in my_appts.get("data", {}).get("items", []):
        if a.get("appointment_date") == today_str and a.get("status") in ("BOOKED", "CONFIRMED", "ARRIVED"):
            today_appt = a
            break
            
    if not today_appt:
        print(f"Booking appointment for patient Sara on {today_str}...")
        status, book_res = post_json("/appointments", {
            "doctor_id": doc_id,
            "date": today_str,
            "start_time": "12:00"
        }, patient_token)
        print(f"Booking response: HTTP {status}")
        today_appt = book_res.get("data", book_res)
    else:
        print(f"[OK] Found existing appointment today: ID {today_appt['id']} (Status: {today_appt['status']})")

    # 5. Scan & Lookup Barcode at Reception
    print("\n--- 5. Simulating Barcode Scan at Reception Desk ---")
    status, lookup_res = post_json("/patients/barcode/lookup", {"barcode": identifier}, rec_token)
    print(f"POST /patients/barcode/lookup -> HTTP {status}")
    print(f"Lookup Payload: {json.dumps(lookup_res, indent=2, ensure_ascii=True)}")
    assert status == 200, f"Lookup failed with status {status}"

    lookup_data = lookup_res.get("data", {})
    scanned_patient_name = lookup_data.get("patient", {}).get("name")
    eligibility = lookup_data.get("eligibility")
    can_check_in = lookup_data.get("can_check_in")
    appointment_id = lookup_data.get("appointment", {}).get("id")

    print(f"[OK] Scanned Patient: {scanned_patient_name}")
    print(f"[OK] Check-in Eligibility: {eligibility}")
    print(f"[OK] Can Check-in: {can_check_in}")

    # 6. Perform Check-In
    print("\n--- 6. Executing Barcode Check-In & Queue Ticket Generation ---")
    if can_check_in:
        status, checkin_res = post_json("/patients/barcode/check-in", {
            "barcode": identifier,
            "appointment_id": appointment_id,
            "force": True
        }, rec_token)
        print(f"POST /patients/barcode/check-in -> HTTP {status}")
        checkin_data = checkin_res.get("data", {})
        print(f"Check-in Result: {json.dumps(checkin_data, indent=2, ensure_ascii=True)}")
        assert status == 200, f"Check-in failed with status {status}"
        ticket_num = checkin_data.get("queue_entry", {}).get("ticket_number")
        print(f"[OK] Ticket Issued: #{ticket_num}")
        print(f"[OK] Appointment Status: {checkin_data.get('appointment', {}).get('status')}")
    else:
        print(f"[NOTE] Patient is already in state: {eligibility}")

    # 7. Re-scan Barcode to verify idempotency
    print("\n--- 7. Re-scanning Barcode to Verify Idempotency ---")
    status, rescan_res = post_json("/patients/barcode/lookup", {"barcode": identifier}, rec_token)
    rescan_data = rescan_res.get("data", {})
    print(f"[OK] Re-scan Eligibility: {rescan_data.get('eligibility')} (can_check_in = {rescan_data.get('can_check_in')})")
    assert rescan_data.get("eligibility") == "ALREADY_CHECKED_IN", "Expected ALREADY_CHECKED_IN on rescan"

    print("\n==================================================")
    print("ALL PATIENT BARCODE & ATTENDANCE TESTS PASSED 100%!")
    print("==================================================")
    return 0

if __name__ == "__main__":
    sys.exit(main())
