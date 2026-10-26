import os
import time
from playwright.sync_api import sync_playwright

out_dir = r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391\screenshots"
os.makedirs(out_dir, exist_ok=True)

def verify_mobile():
    base_url = "http://localhost:8001"
    print(f"Connecting to {base_url} on mobile viewport...")
    with sync_playwright() as p:
        browser = p.chromium.launch()
        # iPhone 14 Pro viewport
        context = browser.new_context(viewport={"width": 393, "height": 852}, is_mobile=True)
        page = context.new_page()

        page.goto(f"{base_url}/login")
        page.wait_for_selector('input[type="email"]')
        page.fill('input[type="email"]', "patient.sara@pulseops.dev")
        page.fill('input[type="password"]', "Password@123!")
        page.click('button[type="submit"]')
        time.sleep(3)

        mobile_dash_path = os.path.join(out_dir, "web_mobile_patient_no_hamburger.png")
        page.screenshot(path=mobile_dash_path)
        print(f"Captured mobile dashboard at {mobile_dash_path}")

        # Now click "المزيد" (More) in the bottom dock to verify all destinations exist
        more_btn = page.locator('button[aria-label="المزيد"], button[aria-label="More"]').first
        if more_btn.is_visible():
            more_btn.click()
            time.sleep(1)
            more_sheet_path = os.path.join(out_dir, "web_mobile_more_sheet_open.png")
            page.screenshot(path=more_sheet_path)
            print(f"Captured mobile More sheet at {more_sheet_path}")

        browser.close()

if __name__ == "__main__":
    verify_mobile()
