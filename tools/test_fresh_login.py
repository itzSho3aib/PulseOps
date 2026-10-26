import os
import time
from playwright.sync_api import sync_playwright

OUT_DIR = r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391"

with sync_playwright() as p:
    browser = p.chromium.launch(headless=True)
    page = browser.new_page(viewport={"width": 1440, "height": 900})
    page.on('console', lambda msg: print('BROWSER CONSOLE:', msg.text))
    page.on('request', lambda req: print('REQ:', req.method, req.url))
    page.on('response', lambda res: print('RES:', res.status, res.url))

    print("Navigating to /login...", flush=True)
    page.goto("http://localhost:8001/app/#/login", wait_until="networkidle")
    time.sleep(3)
    page.screenshot(path=os.path.join(OUT_DIR, "debug_login_page_fresh.png"))

    # Check localStorage keys
    keys = page.evaluate("() => Object.keys(localStorage)")
    print("Keys on login page:", keys, flush=True)

    # Let's inspect the page content or find how the user logs in
    browser.close()
