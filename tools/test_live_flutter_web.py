import os
import sys
import time
from playwright.sync_api import sync_playwright

OUT_DIR = r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391"
os.makedirs(OUT_DIR, exist_ok=True)

def run():
    print("Starting Playwright E2E verification on Flutter Web...", flush=True)
    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True)
        context = browser.new_context(viewport={"width": 1440, "height": 900})
        page = context.new_page()

        # 1. Open Web App
        print("Navigating to http://localhost:8001/app/ ...", flush=True)
        page.goto("http://localhost:8001/app/", wait_until="networkidle")
        time.sleep(3)

        # If landed on landing page or splash, go to login
        if "#/login" not in page.url and "#/dashboard" not in page.url:
            page.goto("http://localhost:8001/app/#/login", wait_until="networkidle")
            time.sleep(3)

        # We are on Login page
        print("On login screen, clicking instant login button...", flush=True)
        # Click the blue 'تسجيل الدخول' button or 'دخول فوري'
        page.mouse.click(320, 780)
        time.sleep(1)
        page.mouse.click(220, 460) # Also click 'دخول فوري'
        time.sleep(4)

        print(f"Current URL after login: {page.url}", flush=True)
        dash1_path = os.path.join(OUT_DIR, "proof_dashboard_tick1.png")
        page.screenshot(path=dash1_path)
        print(f"Captured initial dashboard screenshot at {dash1_path}", flush=True)

        # Wait 3 seconds and capture second tick screenshot
        print("Waiting 3 seconds to verify live ticking seconds...", flush=True)
        time.sleep(3)
        dash2_path = os.path.join(OUT_DIR, "proof_dashboard_tick2.png")
        page.screenshot(path=dash2_path)
        print(f"Captured 3s ticking dashboard screenshot at {dash2_path}", flush=True)

        # Test reload (F5)
        print("Testing F5 reload persistence...", flush=True)
        page.reload(wait_until="networkidle")
        time.sleep(4)
        print(f"URL after F5: {page.url}", flush=True)
        f5_path = os.path.join(OUT_DIR, "proof_dashboard_survives_f5.png")
        page.screenshot(path=f5_path)
        print(f"Captured F5 reload screenshot at {f5_path}", flush=True)

        # Test Appointments Tab
        print("Testing Appointments Tab (/app/#/appointments)...", flush=True)
        page.goto("http://localhost:8001/app/#/appointments", wait_until="networkidle")
        time.sleep(3)
        appts_path = os.path.join(OUT_DIR, "proof_appointments_screen.png")
        page.screenshot(path=appts_path)
        print(f"Captured appointments screen screenshot at {appts_path}", flush=True)

        # Test AI Assistant
        print("Testing AI Assistant (/app/#/ai-assistant)...", flush=True)
        page.goto("http://localhost:8001/app/#/ai-assistant", wait_until="networkidle")
        time.sleep(3)
        ai_path = os.path.join(OUT_DIR, "proof_ai_assistant_screen.png")
        page.screenshot(path=ai_path)
        print(f"Captured AI assistant screenshot at {ai_path}", flush=True)

        browser.close()
        print("Verification finished successfully!", flush=True)

if __name__ == "__main__":
    run()
