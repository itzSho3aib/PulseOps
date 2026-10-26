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
    context = browser.new_context(viewport={"width": 1440, "height": 1600})
    page = context.new_page()

    page.on('console', lambda msg: print('CONSOLE:', msg.text))
    page.on('response', lambda res: print(f"HTTP {res.status} {res.url}") if 'api/v1' in res.url else None)

    page.goto('http://localhost:8001/favicon.ico')
    page.evaluate("""(data) => {
        localStorage.setItem('flutter.pulseops_user_email', JSON.stringify(data.email));
        localStorage.setItem('flutter.pulseops_user_role', JSON.stringify('patient'));
        localStorage.setItem('flutter.pulseops_user_name', JSON.stringify(data.name));
        localStorage.setItem('flutter.pulseops_user_phone', JSON.stringify(data.phone));
        localStorage.setItem('flutter.pulseops_access_token', JSON.stringify(data.token));
        localStorage.setItem('flutter.pulseops_theme_mode', JSON.stringify('dark'));
    }""", {"email": user["email"], "name": user["full_name"], "phone": user["phone"], "token": token})

    print("Navigating to /book with height 1600...", flush=True)
    page.goto('http://localhost:8001/app/#/book', wait_until='networkidle')
    time.sleep(4)

    page.screenshot(path=os.path.join(OUT_DIR, "step_booking_full_height.png"))
    browser.close()
