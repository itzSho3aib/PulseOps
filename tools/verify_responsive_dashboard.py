import http.server
import socketserver
import threading
import time
import os
from playwright.sync_api import sync_playwright

WEB_DIR = r"D:\pulseops\web\public"
PORT = 8089
out_dir = r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391\screenshots"
os.makedirs(out_dir, exist_ok=True)

class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=WEB_DIR, **kwargs)
    def log_message(self, format, *args):
        pass

def run_server():
    socketserver.TCPServer.allow_reuse_address = True
    try:
        with socketserver.TCPServer(("", PORT), Handler) as httpd:
            httpd.serve_forever()
    except Exception as e:
        print("Server error:", e)

def capture():
    t = threading.Thread(target=run_server, daemon=True)
    t.start()
    time.sleep(1)

    with sync_playwright() as p:
        browser = p.chromium.launch(headless=True)
        
        # 1. Desktop Test (1440x900)
        desk_context = browser.new_context(
            viewport={"width": 1440, "height": 900},
            device_scale_factor=1,
        )
        page = desk_context.new_page()
        page.on("console", lambda msg: print(f"[Browser Console] {msg.type}: {msg.text}"))
        
        print("Navigating to desktop Flutter app at /app/#/login ...")
        page.goto(f"http://localhost:{PORT}/app/#/login", wait_until="networkidle")
        time.sleep(6)
        
        # Capture login screen to confirm Flutter loaded
        desk_login_path = os.path.join(out_dir, "desktop_flutter_login.png")
        page.screenshot(path=desk_login_path)
        print(f"Captured login screenshot: {desk_login_path}")
        
        # Click on Patient preset pill
        try:
            # Click by text
            patient_pill = page.locator("text=مريض").first
            if patient_pill.is_visible():
                print("Clicking patient preset...")
                patient_pill.click()
                time.sleep(1)
            
            login_btn = page.locator("text=تسجيل الدخول").first
            if login_btn.is_visible():
                print("Clicking login button...")
                login_btn.click()
                time.sleep(5)
        except Exception as e:
            print("Login interaction:", e)
            
        page.goto(f"http://localhost:{PORT}/app/#/dashboard", wait_until="networkidle")
        time.sleep(5)
        
        desk_path = os.path.join(out_dir, "desktop_patient_responsive_clean.png")
        page.screenshot(path=desk_path)
        print(f"Captured desktop dashboard screenshot: {desk_path}")
        
        # 2. Mobile Test (412x915)
        mob_context = browser.new_context(
            viewport={"width": 412, "height": 915},
            is_mobile=True,
            has_touch=True,
        )
        mob_page = mob_context.new_page()
        print("Navigating to mobile Flutter app...")
        mob_page.goto(f"http://localhost:{PORT}/app/#/dashboard", wait_until="networkidle")
        time.sleep(5)
        
        mob_path = os.path.join(out_dir, "mobile_patient_responsive_clean.png")
        mob_page.screenshot(path=mob_path)
        print(f"Captured mobile dashboard screenshot: {mob_path}")
        
        browser.close()

if __name__ == "__main__":
    capture()
