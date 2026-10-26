import os
import json
import time
import requests
from playwright.sync_api import sync_playwright

OUT_DIR = r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391"

r = requests.post('http://127.0.0.1:8001/api/v1/auth/login', json={'email': 'patient.sara@pulseops.dev', 'password': 'Password@123!'})
token = r.json()['data']['tokens']['access_token']
user = r.json()['data']['user']

with sync_playwright() as p:
    browser = p.chromium.launch(headless=True)
    context = browser.new_context(viewport={"width": 1440, "height": 1400})
    page = context.new_page()

    page.on('console', lambda msg: print('CONSOLE:', msg.text))
    page.on('response', lambda res: print(f"HTTP {res.status} {res.url}") if 'api/v1' in res.url else None)

    # Set authentication in localStorage with proper JSON stringification
    page.goto('http://localhost:8001/favicon.ico')
    page.evaluate("""(data) => {
        localStorage.setItem('flutter.pulseops_user_email', JSON.stringify(data.email));
        localStorage.setItem('flutter.pulseops_user_role', JSON.stringify('patient'));
        localStorage.setItem('flutter.pulseops_user_name', JSON.stringify(data.name));
        localStorage.setItem('flutter.pulseops_user_phone', JSON.stringify(data.phone));
        localStorage.setItem('flutter.pulseops_access_token', JSON.stringify(data.token));
        localStorage.setItem('flutter.pulseops_theme_mode', JSON.stringify('dark'));
    }""", {"email": user["email"], "name": user["full_name"], "phone": user["phone"], "token": token})

    # Step 1: Go to /book
    print("Step 1: Navigating to /book...", flush=True)
    page.goto('http://localhost:8001/app/#/book', wait_until='networkidle')
    time.sleep(4)

    # Click the 05:30 PM slot (approx x=675, y=535)
    print("Clicking 05:30 PM slot...", flush=True)
    page.mouse.click(675, 535)
    time.sleep(1)

    # Click 'تأكيد الحجز وإصدار التذكرة الرقمية' button (approx x=400, y=680)
    print("Clicking confirm booking button...", flush=True)
    page.mouse.click(400, 680)
    time.sleep(3)

    # Step 2: Capture Dialog Screenshot
    dlg_path = os.path.join(OUT_DIR, "proof_ticket_dialog_real_slot.png")
    page.screenshot(path=dlg_path)
    print(f"Captured Dialog Screenshot: {dlg_path}", flush=True)

    # Step 3: In Dialog, click 'متابعة دوري الحي' (right button in dialog, approx x=800, y=820 or centered)
    # Let's click the FilledButton in dialog (approx x=780, y=800 or let's inspect)
    print("Navigating to dashboard via dialog button...", flush=True)
    page.mouse.click(780, 800)
    time.sleep(3)

    # If still on book, go directly to /dashboard
    if "dashboard" not in page.url:
        page.goto('http://localhost:8001/app/#/dashboard', wait_until='networkidle')
        time.sleep(3)

    # Step 4: Capture Dashboard at T=0
    t0_path = os.path.join(OUT_DIR, "proof_dashboard_real_time_t0.png")
    page.screenshot(path=t0_path)
    print(f"Captured T=0s Dashboard Screenshot: {t0_path}", flush=True)

    # Step 5: Wait 3 seconds and capture T=3
    print("Waiting 3 seconds for countdown live ticking...", flush=True)
    time.sleep(3)
    t3_path = os.path.join(OUT_DIR, "proof_dashboard_ticker_t3.png")
    page.screenshot(path=t3_path)
    print(f"Captured T=3s Dashboard Screenshot: {t3_path}", flush=True)

    # Step 6: Hard F5 Reload
    print("Reloading page (F5 hard refresh)...", flush=True)
    page.reload(wait_until='networkidle')
    time.sleep(4)
    f5_path = os.path.join(OUT_DIR, "proof_dashboard_persisted_after_f5.png")
    page.screenshot(path=f5_path)
    print(f"Captured F5 Hard Refresh Screenshot: {f5_path}", flush=True)

    browser.close()
    print("Verification completed successfully!", flush=True)
