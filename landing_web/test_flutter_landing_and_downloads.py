import asyncio
import urllib.request
from playwright.async_api import async_playwright

async def verify():
    # 1. Verify direct binary download endpoints
    print("Testing direct downloads...")
    req_exe = urllib.request.Request("http://localhost:5173/PulseOps.exe", method="HEAD")
    with urllib.request.urlopen(req_exe) as resp:
        print(f"PulseOps.exe status: {resp.status}, size: {resp.headers.get('Content-Length')}")
        assert resp.status == 200

    req_apk = urllib.request.Request("http://localhost:5173/PulseOps.apk", method="HEAD")
    with urllib.request.urlopen(req_apk) as resp:
        print(f"PulseOps.apk status: {resp.status}, size: {resp.headers.get('Content-Length')}")
        assert resp.status == 200

    # 2. Verify Playwright Navigation
    async with async_playwright() as p:
        browser = await p.chromium.launch(headless=True)
        context = await browser.new_context(viewport={'width': 1280, 'height': 800})
        page = await context.new_page()

        print("Navigating to landing page...")
        await page.goto("http://localhost:5173/", wait_until="networkidle")
        await page.screenshot(path=r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391\landing_page_updated.png")

        # Check download buttons on landing page
        exe_link = await page.get_attribute("a:has-text('ويندوز المكتبي')", "href")
        apk_link = await page.get_attribute("a:has-text('أندرويد للهواتف')", "href")
        print(f"Windows download link on page: {exe_link}")
        print(f"Android download link on page: {apk_link}")
        assert exe_link == "/PulseOps.exe"
        assert apk_link == "/PulseOps.apk"

        # Check login click transitions to Flutter Web Login
        print("Clicking Sign In on landing page...")
        login_btn = page.locator("a:has-text('دخول')").first
        await login_btn.click()
        await page.wait_for_timeout(3000)
        print(f"Current URL after clicking login: {page.url}")
        assert "/app/" in page.url or "/login" in page.url

        # Wait for Flutter elements
        await page.wait_for_selector("flt-glass-pane, flutter-view, canvas", timeout=10000)
        await page.screenshot(path=r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391\flutter_login_transitioned.png")
        print("Flutter Web Login rendered successfully!")

        # Visit Flutter Landing Screen directly
        print("Navigating to Flutter Native Landing Screen (/app/#/landing)...")
        await page.goto("http://localhost:5173/app/index.html#/landing", wait_until="networkidle")
        await page.wait_for_timeout(3500)
        await page.wait_for_selector("flt-glass-pane, flutter-view, canvas", timeout=10000)
        await page.screenshot(path=r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391\flutter_native_landing.png")
        print("Flutter Native Landing rendered successfully!")

        await browser.close()
        print("ALL VERIFICATIONS PASSED 100%!")

if __name__ == "__main__":
    asyncio.run(verify())
