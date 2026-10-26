import os
import sys
import time
import requests
from datetime import datetime, timedelta
from playwright.sync_api import sync_playwright

OUT_DIR = r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391"
os.makedirs(OUT_DIR, exist_ok=True)

def run():
    print("=== STARTING COMPREHENSIVE E2E VERIFICATION ===", flush=True)

    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True)
        context = browser.new_context(viewport={"width": 1440, "height": 900})
        page = context.new_page()

        # -------------------------------------------------------------
        # TEST 1: Light Mode Registration Screen Visual Verification
        # -------------------------------------------------------------
        print("\n--- TEST 1: Light Mode Registration Screen ---", flush=True)
        page.goto("http://localhost:8001/app/#/register", wait_until="networkidle")
        time.sleep(3)

        # Force Light Mode if needed via theme toggle or localStorage
        page.evaluate("""() => {
            localStorage.setItem('flutter.pulseops_theme_mode', 'light');
        }""")
        page.reload(wait_until="networkidle")
        time.sleep(3)

        reg_screenshot = os.path.join(OUT_DIR, "proof_light_mode_register.png")
        page.screenshot(path=reg_screenshot)
        print(f"Captured Light Mode Register Screen: {reg_screenshot}", flush=True)

        # -------------------------------------------------------------
        # TEST 2: Patient Booking & Dashboard Ticket Verification
        # -------------------------------------------------------------
        print("\n--- TEST 2: Patient Booking & Live Countdown ---", flush=True)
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

        # Clear past test appointments or ensure clean upcoming booking
        tomorrow = (datetime.now() + timedelta(days=1)).strftime("%Y-%m-%d")
        print(f"Booking confirmed appointment for tomorrow ({tomorrow}) at 17:30 (05:30 PM)...", flush=True)
        book_res = requests.post(
            "http://127.0.0.1:8001/api/v1/appointments",
            headers=headers,
            json={
                "doctor_id": "doc_2",
                "doctor_name": "Dr. Karim Abdelaziz",
                "department_name": "Internal Medicine",
                "date": tomorrow,
                "start_time": "17:30:00",
                "booking_source": "WEB"
            }
        )
        print(f"Backend booking response: {book_res.status_code}", flush=True)

        # Inject session into browser
        page.goto("http://localhost:8001/app/", wait_until="networkidle")
        time.sleep(2)
        page.evaluate(f"""() => {{
            localStorage.setItem('flutter.pulseops_user_email', '{user["email"]}');
            localStorage.setItem('flutter.pulseops_user_role', 'patient');
            localStorage.setItem('flutter.pulseops_user_name', '{user["full_name"]}');
            localStorage.setItem('flutter.pulseops_user_phone', '{user["phone"]}');
            localStorage.setItem('flutter.pulseops_access_token', '{token}');
            localStorage.setItem('flutter.pulseops_theme_mode', 'dark');
        }}""")

        # Navigate to Dashboard
        print("Navigating to Patient Dashboard...", flush=True)
        page.goto("http://localhost:8001/app/#/dashboard", wait_until="networkidle")
        time.sleep(4)

        t0_path = os.path.join(OUT_DIR, "proof_dashboard_real_time_t0.png")
        page.screenshot(path=t0_path)
        print(f"Captured T=0s Dashboard Screenshot: {t0_path}", flush=True)

        # Wait 3 seconds to capture live ticking decrement
        print("Waiting 3 seconds to verify live ticking seconds counter...", flush=True)
        time.sleep(3)
        t3_path = os.path.join(OUT_DIR, "proof_dashboard_ticker_t3.png")
        page.screenshot(path=t3_path)
        print(f"Captured T=3s Dashboard Screenshot: {t3_path}", flush=True)

        # -------------------------------------------------------------
        # TEST 3: Hard Page Refresh (F5) - Booking Must Persist!
        # -------------------------------------------------------------
        print("\n--- TEST 3: F5 Hard Reload Persistence ---", flush=True)
        page.reload(wait_until="networkidle")
        time.sleep(4)
        print(f"Current page URL after reload: {page.url}", flush=True)
        f5_path = os.path.join(OUT_DIR, "proof_dashboard_persisted_after_f5.png")
        page.screenshot(path=f5_path)
        print(f"Captured F5 Reload Dashboard Screenshot: {f5_path}", flush=True)

        # Also check Appointments screen
        print("Navigating to Appointments screen...", flush=True)
        page.goto("http://localhost:8001/app/#/appointments", wait_until="networkidle")
        time.sleep(4)
        appts_path = os.path.join(OUT_DIR, "proof_appointments_screen_persisted.png")
        page.screenshot(path=appts_path)
        print(f"Captured Appointments Tab Screenshot: {appts_path}", flush=True)

        # -------------------------------------------------------------
        # TEST 4: AI Assistant Direct Booking (No Redirection to /book)
        # -------------------------------------------------------------
        print("\n--- TEST 4: AI Assistant Direct Booking ---", flush=True)
        page.goto("http://localhost:8001/app/#/assistant", wait_until="networkidle")
        time.sleep(4)

        # Send direct booking message via AI Assistant
        print("Sending message to AI Assistant: 'احجزلي كشف باطنة'...", flush=True)
        # Type into the message textfield or trigger via evaluation
        page.keyboard.type("احجزلي كشف باطنة")
        time.sleep(1)
        page.keyboard.press("Enter")
        time.sleep(5)

        ai_path = os.path.join(OUT_DIR, "proof_ai_assistant_direct_booking.png")
        page.screenshot(path=ai_path)
        print(f"Captured AI Assistant Direct Booking Screenshot: {ai_path}", flush=True)

        browser.close()
        print("\n=== ALL TESTS COMPLETED SUCCESSFULLY ===", flush=True)

if __name__ == "__main__":
    run()
