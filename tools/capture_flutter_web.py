import http.server
import socketserver
import threading
import time
import os
from playwright.sync_api import sync_playwright

WEB_DIR = r"D:\pulseops-flutter\build\web"
PORT = 8088
out_dir = r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391\screenshots"
os.makedirs(out_dir, exist_ok=True)

class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=WEB_DIR, **kwargs)
    def log_message(self, format, *args):
        pass

def run_server():
    with socketserver.TCPServer(("", PORT), Handler) as httpd:
        httpd.serve_forever()

def capture():
    # Start server in daemon thread
    t = threading.Thread(target=run_server, daemon=True)
    t.start()
    time.sleep(1)

    with sync_playwright() as p:
        # Launch Chromium with mobile emulation
        browser = p.chromium.launch()
        context = browser.new_context(
            viewport={"width": 412, "height": 915},
            is_mobile=True,
            has_touch=True,
        )
        page = context.new_page()

        print("Loading Flutter app...")
        page.goto(f"http://localhost:{PORT}")
        # Give CanvasKit/Flutter engine time to render first frame
        time.sleep(6)

        page.screenshot(path=os.path.join(out_dir, "flutter_mobile_login.png"))
        print("Captured Flutter login.")

        browser.close()

if __name__ == "__main__":
    capture()
