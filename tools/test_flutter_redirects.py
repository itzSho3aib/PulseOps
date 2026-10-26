import time
from playwright.sync_api import sync_playwright

def test_redirects():
    with sync_playwright() as p:
        browser = p.chromium.launch()
        page = browser.new_page(viewport={"width": 1280, "height": 800})
        print("Opening website homepage: http://localhost:5173/ ...")
        page.goto("http://localhost:5173/")
        time.sleep(2)

        # 1. Test clicking Sign In button
        print("1. Clicking Sign In button in header...")
        sign_in_link = page.locator('header a[href*="/app/"]').filter(has_text="دخول").first
        sign_in_link.click()
        print("Current URL:", page.url)
        assert "/app/" in page.url and "login" in page.url, f"Unexpected URL: {page.url}"
        page.wait_for_selector("flutter-view, flt-glass-pane", timeout=20000)
        print("PASS: Flutter Login rendered successfully!")

        # 2. Test clicking Get Started (Register)
        print("2. Navigating back to homepage...")
        page.goto("http://localhost:5173/")
        time.sleep(1)
        register_link = page.locator('header a[href*="/app/"]').filter(has_text="ابدأ الآن").first
        register_link.click()
        print("Current URL:", page.url)
        assert "/app/" in page.url and "register" in page.url, f"Unexpected URL: {page.url}"
        page.wait_for_selector("flutter-view, flt-glass-pane", timeout=20000)
        print("PASS: Flutter Register rendered successfully!")

        # 3. Test clicking 'دخول فوري للبوابة السحابية'
        print("3. Navigating back to homepage download section...")
        page.goto("http://localhost:5173/#download-app")
        time.sleep(1)
        portal_link = page.locator('a[href*="/app/"]').filter(has_text="دخول فوري").first
        portal_link.click()
        print("Current URL:", page.url)
        assert "/app/" in page.url, f"Unexpected URL: {page.url}"
        page.wait_for_selector("flutter-view, flt-glass-pane", timeout=20000)
        print("PASS: Flutter Portal rendered successfully!")

        print("\n=== ALL E2E FLUTTER REDIRECTIONS VERIFIED AND WORKING 100%! ===")
        browser.close()

if __name__ == "__main__":
    test_redirects()
