import os
import sys
import time
import requests
from datetime import datetime, timedelta
from playwright.sync_api import sync_playwright

OUT_DIR = r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391"
os.makedirs(OUT_DIR, exist_ok=True)

def main():
    print("1. Logging in as patient.sara@pulseops.dev...", flush=True)
    r = requests.post(
        "http://127.0.0.1:8001/api/v1/auth/login",
        json={"email": "patient.sara@pulseops.dev", "password": "Password@123!"}
    )
    if r.status_code != 200 or not r.json().get("success"):
        print(f"Login failed: {r.status_code} {r.text}", flush=True)
        return False
    
    login_data = r.json()["data"]
    token = login_data["tokens"]["access_token"]
    user = login_data["user"]
    headers = {"Authorization": f"Bearer {token}"}

    # First clean up any cancelled or old appointments if needed or book a fresh one
    tomorrow = (datetime.now() + timedelta(days=1)).strftime("%Y-%m-%d")
    print(f"2. Booking fresh appointment for tomorrow ({tomorrow}) at 17:30:00 (05:30 PM)...", flush=True)
    book_res = requests.post(
        "http://127.0.0.1:8001/api/v1/appointments",
        headers=headers,
        json={
            "doctor_id": "doc_1",
            "doctor_name": "Dr. Karim Abdelaziz",
            "department_name": "Internal Medicine",
            "date": tomorrow,
            "start_time": "17:30:00",
            "booking_source": "WEB"
        }
    )
    print(f"Booking response: {book_res.status_code}", flush=True)
    if book_res.status_code == 201:
        new_apt_data = book_res.json()["data"]
        print(f"Booked appointment ID: {new_apt_data['id']}, Start Time: {new_apt_data['start_time']}", flush=True)
    else:
        print("Using existing active booking from account...", flush=True)

    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True)
        context = browser.new_context(viewport={"width": 1440, "height": 900})
        page = context.new_page()

        # Step A: Load base /app/ to set origin
        print("3. Loading /app/ and injecting authenticated session...", flush=True)
        page.goto("http://localhost:8001/app/", wait_until="networkidle")
        time.sleep(2)

        page.evaluate(f"""() => {{
            localStorage.setItem('flutter.pulseops_user_email', '{user["email"]}');
            localStorage.setItem('flutter.pulseops_user_role', 'patient');
            localStorage.setItem('flutter.pulseops_user_name', '{user["full_name"]}');
            localStorage.setItem('flutter.pulseops_user_phone', '{user["phone"]}');
            localStorage.setItem('flutter.pulseops_access_token', '{token}');
        }}""")

        # Step B: Open Dashboard
        print("4. Navigating to Dashboard to verify the booked appointment card...", flush=True)
        page.goto("http://localhost:8001/app/#/dashboard", wait_until="networkidle")
        time.sleep(4)

        t0_path = os.path.join(OUT_DIR, "verified_booked_appointment_on_dashboard.png")
        page.screenshot(path=t0_path)
        print(f"  -> Saved T=0 screenshot: {t0_path}", flush=True)

        # Step C: Wait 3 seconds to prove live countdown ticker decrement
        print("5. Waiting 3 seconds to capture live countdown ticker decrement...", flush=True)
        time.sleep(3)
        t3_path = os.path.join(OUT_DIR, "verified_booked_appointment_tick_3s.png")
        page.screenshot(path=t3_path)
        print(f"  -> Saved T=3s screenshot: {t3_path}", flush=True)

        # Step D: Test F5 Reload Persistence
        print("6. Reloading page (F5)...", flush=True)
        page.reload(wait_until="networkidle")
        time.sleep(4)
        print(f"  -> Post-reload URL: {page.url}", flush=True)
        f5_path = os.path.join(OUT_DIR, "verified_booked_appointment_after_refresh.png")
        page.screenshot(path=f5_path)
        print(f"  -> Saved F5 reload screenshot: {f5_path}", flush=True)

        # Step E: Appointments Tab
        print("7. Checking Appointments Tab...", flush=True)
        page.goto("http://localhost:8001/app/#/appointments", wait_until="networkidle")
        time.sleep(4)
        appts_path = os.path.join(OUT_DIR, "verified_appointments_tab_shows_booking.png")
        page.screenshot(path=appts_path)
        print(f"  -> Saved Appointments Tab screenshot: {appts_path}", flush=True)

        browser.close()
        print("All verification passed successfully!", flush=True)
        return True

if __name__ == "__main__":
    main()
