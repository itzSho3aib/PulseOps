import os
import time
from playwright.sync_api import sync_playwright

out_dir = r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391\screenshots"
os.makedirs(out_dir, exist_ok=True)

def capture_role(base_url, email, name, check_dropdown=False):
    print(f"Capturing {name} on {base_url}...")
    with sync_playwright() as p:
        browser = p.chromium.launch()
        context = browser.new_context(viewport={"width": 1440, "height": 900})
        page = context.new_page()

        page.goto(f"{base_url}/login")
        page.wait_for_selector('input[type="email"]')
        page.fill('input[type="email"]', email)
        page.fill('input[type="password"]', "Password@123!")
        page.click('button[type="submit"]')
        time.sleep(3)
        page.screenshot(path=os.path.join(out_dir, f"port8001_{name}_dashboard.png"))

        if check_dropdown:
            avatar_btn = page.locator('button[aria-label="الملف الشخصي"], button[aria-label="Profile"]').first
            if avatar_btn.is_visible():
                avatar_btn.click()
                time.sleep(1)
                page.screenshot(path=os.path.join(out_dir, f"port8001_{name}_user_dropdown_open.png"))

        browser.close()

if __name__ == "__main__":
    base = "http://localhost:8001"
    capture_role(base, "patient.sara@pulseops.dev", "patient", check_dropdown=True)
    capture_role(base, "doctor.ahmed@pulseops.dev", "doctor")
    capture_role(base, "reception.karim@pulseops.dev", "receptionist")
    capture_role(base, "nurse.huda@pulseops.dev", "nurse")
    capture_role(base, "manager.cardio.alshifa@pulseops.dev", "manager")
    capture_role(base, "admin.alshifa@pulseops.dev", "admin")
    capture_role(base, "sysadmin@pulseops.dev", "system_admin")
    print("All captures completed successfully.")
