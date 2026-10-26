import os
import time
from playwright.sync_api import sync_playwright

out_dir = r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391\screenshots"
os.makedirs(out_dir, exist_ok=True)

def capture_role(email, name):
    print(f"Capturing {name}...")
    with sync_playwright() as p:
        browser = p.chromium.launch()
        context = browser.new_context(viewport={"width": 1440, "height": 900})
        page = context.new_page()
        page.goto("http://localhost:5173/login")
        page.wait_for_selector('input[type="email"]')
        page.fill('input[type="email"]', email)
        page.fill('input[type="password"]', "Password@123!")
        page.click('button[type="submit"]')
        time.sleep(3)
        page.screenshot(path=os.path.join(out_dir, f"current_{name}_dashboard.png"))
        browser.close()

if __name__ == "__main__":
    capture_role("patient.sara@pulseops.dev", "patient")
    capture_role("doctor.ahmed@pulseops.dev", "doctor")
    capture_role("admin.alshifa@pulseops.dev", "admin")
    print("Done capturing.")
