import os
import time
from playwright.sync_api import sync_playwright

out_dir = r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391\screenshots"
os.makedirs(out_dir, exist_ok=True)

def test_web_features():
    print("Testing Web mobile & desktop features...")
    with sync_playwright() as p:
        browser = p.chromium.launch()
        
        # 1. Test Mobile (iPhone 13 viewport: 390x844)
        context = browser.new_context(viewport={"width": 390, "height": 844}, is_mobile=True)
        page = context.new_page()

        # Login as patient
        page.goto("http://localhost:8001/login")
        page.wait_for_selector('input[type="email"]')
        page.fill('input[type="email"]', "patient.sara@pulseops.dev")
        page.fill('input[type="password"]', "Password@123!")
        page.click('button[type="submit"]')
        time.sleep(3)

        # 1A. Mobile Header: Verify NO hamburger, NO search button
        page.screenshot(path=os.path.join(out_dir, "web_mobile_clean_header.png"))
        print("Captured web_mobile_clean_header.png")

        # 1B. Open "المزيد" (More) sheet
        more_btn = page.locator('button:has-text("المزيد"), button[aria-label="المزيد"]').first
        if more_btn.is_visible():
            more_btn.click()
            time.sleep(1.5)
            page.screenshot(path=os.path.join(out_dir, "web_mobile_more_sheet_updated.png"))
            print("Captured web_mobile_more_sheet_updated.png")

            # Click AI assistant inside More sheet
            ai_card = page.locator('button:has-text("المساعد الطبي الذكي"), button:has-text("فتح المحادثة")').first
            if ai_card.is_visible():
                ai_card.click()
                time.sleep(2)
                page.screenshot(path=os.path.join(out_dir, "web_mobile_ai_popup_opened.png"))
                print("Captured web_mobile_ai_popup_opened.png")

        # 2. Test Department Filtering in Booking Screen
        print("Testing Department Filtering...")
        page.goto("http://localhost:8001/book?department=cardiology")
        time.sleep(3)
        page.screenshot(path=os.path.join(out_dir, "web_booking_cardiology_filter.png"))
        print("Captured web_booking_cardiology_filter.png")

        # Click on Pediatrics chip if available
        ped_chip = page.locator('button:has-text("طب الأطفال"), button:has-text("Pediatrics")').first
        if ped_chip.is_visible():
            ped_chip.click()
            time.sleep(2)
            page.screenshot(path=os.path.join(out_dir, "web_booking_pediatrics_filter.png"))
            print("Captured web_booking_pediatrics_filter.png")

        browser.close()

if __name__ == "__main__":
    test_web_features()
