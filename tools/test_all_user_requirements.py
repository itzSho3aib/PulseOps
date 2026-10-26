import asyncio
import os
import sys
from playwright.async_api import async_playwright

SCREENSHOTS_DIR = r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391"

async def run_test():
    async with async_playwright() as p:
        browser = await p.chromium.launch(headless=True)
        context = await browser.new_context(
            viewport={"width": 1366, "height": 840},
            locale="ar-EG",
        )
        page = await context.new_page()

        print("[1] Navigating to PulseOps Web App...")
        await page.goto("http://localhost:8001/app/", wait_until="networkidle")
        await page.wait_for_timeout(3000)

        # Check if login is needed
        content = await page.content()
        if "تسجيل الدخول" in content or "login" in page.url.lower():
            print("[2] Logging in as test patient...")
            # Fill email & password
            inputs = await page.query_selector_all("input")
            if len(inputs) >= 2:
                await inputs[0].fill("test.patient@pulseops.dev")
                await inputs[1].fill("Test@123456")
                await page.keyboard.press("Enter")
                await page.wait_for_timeout(4000)

        # Ensure we are on /dashboard or navigate to /ai-assistant
        print("[3] Navigating to AI Assistant (/ai-assistant)...")
        await page.goto("http://localhost:8001/app/#/ai-assistant", wait_until="networkidle")
        await page.wait_for_timeout(3500)

        # Test booking with Dr. Nelly Karim
        print("[4] Testing booking with Dr. Nelly Karim...")
        inputs = await page.query_selector_all("input")
        if inputs:
            chat_input = inputs[-1]
            await chat_input.fill("احجز مع د. نيللي كريم")
            await page.keyboard.press("Enter")
            await page.wait_for_timeout(2500)

            # Screenshot: Assistant asks preference with Dr. Nelly Karim
            path1 = os.path.join(SCREENSHOTS_DIR, "proof_ai_assistant_dr_nelly_slot_preference.png")
            await page.screenshot(path=path1, full_page=False)
            print(f"Captured: {path1}")

            # Look for slot button or send concrete slot
            await chat_input.fill("تأكيد أقرب موعد مع د. نيللي كريم")
            await page.keyboard.press("Enter")
            await page.wait_for_timeout(4000)

            # Screenshot: Assistant confirmation showing Dr. Nelly Karim (Pediatrics)
            path2 = os.path.join(SCREENSHOTS_DIR, "proof_ai_assistant_dr_nelly_booking_confirmed.png")
            await page.screenshot(path=path2, full_page=False)
            print(f"Captured: {path2}")

        # Navigate to Dashboard to verify ticket & Accessibility Audio button
        print("[5] Navigating to Dashboard (/dashboard)...")
        await page.goto("http://localhost:8001/app/#/dashboard", wait_until="networkidle")
        await page.wait_for_timeout(3500)

        path3 = os.path.join(SCREENSHOTS_DIR, "proof_dashboard_active_ticket_dr_nelly.png")
        await page.screenshot(path=path3, full_page=False)
        print(f"Captured: {path3}")

        # Test Notification Bell in Header
        print("[6] Opening Notification Center...")
        # Find notification bell button
        buttons = await page.query_selector_all("button, [role='button']")
        for btn in buttons:
            label = (await btn.get_attribute("aria-label") or "") + " " + (await btn.inner_text() or "")
            tooltip = await btn.get_attribute("title") or ""
            if "إشعار" in label or "إشعار" in tooltip or "notif" in label.lower() or "notif" in tooltip.lower():
                await btn.click()
                await page.wait_for_timeout(1500)
                break

        path4 = os.path.join(SCREENSHOTS_DIR, "proof_live_notifications_center.png")
        await page.screenshot(path=path4, full_page=False)
        print(f"Captured: {path4}")

        # Close modal if open
        await page.keyboard.press("Escape")
        await page.wait_for_timeout(1000)

        # Test Light Mode in Book Appointment Screen (/book)
        print("[7] Navigating to Book Appointment (/book)...")
        await page.goto("http://localhost:8001/app/#/book", wait_until="networkidle")
        await page.wait_for_timeout(3500)

        # Toggle to Light Mode if currently in dark mode
        for btn in buttons:
            tooltip = await btn.get_attribute("title") or ""
            if "تبديل المظهر" in tooltip or "المظهر" in tooltip or "theme" in tooltip.lower():
                await btn.click()
                await page.wait_for_timeout(1500)
                break

        path5 = os.path.join(SCREENSHOTS_DIR, "proof_book_screen_light_mode_contrast.png")
        await page.screenshot(path=path5, full_page=False)
        print(f"Captured: {path5}")

        await browser.close()
        print("All visual proofs captured successfully!")

if __name__ == "__main__":
    asyncio.run(run_test())
