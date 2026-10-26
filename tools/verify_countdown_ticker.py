import os
import time
from playwright.sync_api import sync_playwright

out_dir = r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391\screenshots"
os.makedirs(out_dir, exist_ok=True)

def verify_countdown():
    base_url = "http://localhost:8001"
    print(f"Connecting to {base_url} to test live countdown...")
    with sync_playwright() as p:
        browser = p.chromium.launch()
        context = browser.new_context(viewport={"width": 1440, "height": 900})
        page = context.new_page()

        page.goto(f"{base_url}/login")
        page.wait_for_selector('input[type="email"]')
        page.fill('input[type="email"]', "patient.sara@pulseops.dev")
        page.fill('input[type="password"]', "Password@123!")
        page.click('button[type="submit"]')
        time.sleep(3)

        # First capture at T=0
        t0_path = os.path.join(out_dir, "web_patient_countdown_t0.png")
        page.screenshot(path=t0_path)
        print(f"Captured T=0 screenshot at {t0_path}")

        # Extract countdown text from DOM
        countdown_el = page.locator('text=متبقي حتى موعدك الحي').first
        print(f"Countdown element visible: {countdown_el.is_visible()}")

        # Wait 3 seconds
        time.sleep(3)
        t3_path = os.path.join(out_dir, "web_patient_countdown_t3.png")
        page.screenshot(path=t3_path)
        print(f"Captured T=3 screenshot at {t3_path}")

        browser.close()

if __name__ == "__main__":
    verify_countdown()
