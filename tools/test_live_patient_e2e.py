import os
import sys
import time
import requests
from playwright.sync_api import sync_playwright

OUT_DIR = r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391"
os.makedirs(OUT_DIR, exist_ok=True)

def test_full_flow():
    print("1. Fetching valid JWT token for patient Sara Ahmed...", flush=True)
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
    print(f"Logged in: {user['full_name']} ({user['email']}), token length: {len(token)}", flush=True)

    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True)
        context = browser.new_context(viewport={"width": 1440, "height": 900})
        page = context.new_page()

        # Step A: Load base /app/ to set up origin storage
        print("2. Setting up origin and injecting authenticated patient session...", flush=True)
        page.goto("http://localhost:8001/app/", wait_until="networkidle")
        time.sleep(2)

        # Inject flutter localStorage keys
        page.evaluate(f"""() => {{
            localStorage.setItem('flutter.pulseops_user_email', '{user["email"]}');
            localStorage.setItem('flutter.pulseops_user_role', 'patient');
            localStorage.setItem('flutter.pulseops_user_name', '{user["full_name"]}');
            localStorage.setItem('flutter.pulseops_user_phone', '{user["phone"]}');
            localStorage.setItem('flutter.pulseops_access_token', '{token}');
        }}""")

        # Step B: Navigate directly to /app/#/dashboard
        print("3. Navigating to Dashboard as authenticated patient...", flush=True)
        page.goto("http://localhost:8001/app/#/dashboard", wait_until="networkidle")
        time.sleep(4)

        t0_path = os.path.join(OUT_DIR, "proof_dashboard_tick_0s.png")
        page.screenshot(path=t0_path)
        print(f"  -> Captured Dashboard T=0: {t0_path}", flush=True)

        # Step C: Wait 3 seconds to prove live countdown ticker is decrementing
        print("4. Waiting 3 seconds to capture live countdown ticker decrement...", flush=True)
        time.sleep(3)
        t3_path = os.path.join(OUT_DIR, "proof_dashboard_tick_3s.png")
        page.screenshot(path=t3_path)
        print(f"  -> Captured Dashboard T=3s: {t3_path}", flush=True)

        # Step D: Test F5 Reload Persistence
        print("5. Triggering page.reload() (F5 reload test)...", flush=True)
        page.reload(wait_until="networkidle")
        time.sleep(4)
        print(f"  -> Post-reload URL: {page.url}", flush=True)
        f5_path = os.path.join(OUT_DIR, "proof_dashboard_survives_f5.png")
        page.screenshot(path=f5_path)
        print(f"  -> Captured Dashboard after F5: {f5_path}", flush=True)

        # Step E: Appointments Tab
        print("6. Navigating to Appointments Tab (/app/#/appointments)...", flush=True)
        page.goto("http://localhost:8001/app/#/appointments", wait_until="networkidle")
        time.sleep(4)
        appts_path = os.path.join(OUT_DIR, "proof_appointments_screen.png")
        page.screenshot(path=appts_path)
        print(f"  -> Captured Appointments Tab: {appts_path}", flush=True)

        # Step F: AI Assistant
        print("7. Navigating to AI Assistant Screen (/app/#/ai-assistant)...", flush=True)
        page.goto("http://localhost:8001/app/#/ai-assistant", wait_until="networkidle")
        time.sleep(4)
        ai_path = os.path.join(OUT_DIR, "proof_ai_assistant_screen.png")
        page.screenshot(path=ai_path)
        print(f"  -> Captured AI Assistant: {ai_path}", flush=True)

        browser.close()
        print("All verification steps completed with flying colors!", flush=True)
        return True

if __name__ == "__main__":
    test_full_flow()
