import os
import sys
import time
from playwright.sync_api import sync_playwright

OUT_DIR = r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391"
os.makedirs(OUT_DIR, exist_ok=True)

def main():
    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True)
        context = browser.new_context(viewport={"width": 1440, "height": 900})
        page = context.new_page()

        page.on("console", lambda msg: print(f"[BROWSER {msg.type}] {msg.text}"))
        page.on("requestfailed", lambda req: print(f"[NET FAIL] {req.method} {req.url} {req.failure}"))

        print("1. Loading login page...", flush=True)
        page.goto("http://localhost:8001/app/#/login", wait_until="networkidle")
        time.sleep(3)

        # Login as demo patient
        print("2. Clicking demo patient login...", flush=True)
        # Look for text or button for patient login
        demo_btn = page.locator("text=دخول تجريبي - مريض معتمد").first
        if demo_btn.is_visible():
            demo_btn.click()
        else:
            # Fallback to finding input fields or clicking demo buttons
            page.screenshot(path=os.path.join(OUT_DIR, "debug_login_step.png"))
            print("Demo button not directly visible, trying role chips or direct login...", flush=True)
        
        time.sleep(4)
        print(f"Current URL after login: {page.url}", flush=True)
        page.screenshot(path=os.path.join(OUT_DIR, "debug_after_login.png"))

        # Navigate to book page
        print("3. Navigating to /book...", flush=True)
        page.goto("http://localhost:8001/app/#/book", wait_until="networkidle")
        time.sleep(3)
        page.screenshot(path=os.path.join(OUT_DIR, "debug_book_screen.png"))

        browser.close()

if __name__ == "__main__":
    main()
