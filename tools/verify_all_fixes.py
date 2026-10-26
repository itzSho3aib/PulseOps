import os
import json
import time
import requests
from playwright.sync_api import sync_playwright

OUT_DIR = r"C:\Users\Mohammed\.gemini\antigravity\brain\e38dec09-81a4-48b8-a168-071f9e7e6391"

# 1. Login to get token
r = requests.post('http://127.0.0.1:8001/api/v1/auth/login', json={'email': 'patient.sara@pulseops.dev', 'password': 'Password@123!'})
res_json = r.json()
token = res_json['data']['tokens']['access_token']
user = res_json['data']['user']

with sync_playwright() as p:
    browser = p.chromium.launch(headless=True)
    context = browser.new_context(viewport={"width": 1440, "height": 900})
    page = context.new_page()

    # Pre-seed localStorage
    page.goto('http://127.0.0.1:8001/favicon.ico')
    page.evaluate("""(data) => {
        localStorage.setItem('flutter.pulseops_user_email', JSON.stringify(data.email));
        localStorage.setItem('flutter.pulseops_user_role', JSON.stringify('patient'));
        localStorage.setItem('flutter.pulseops_user_name', JSON.stringify(data.name));
        localStorage.setItem('flutter.pulseops_user_phone', JSON.stringify(data.phone));
        localStorage.setItem('flutter.pulseops_access_token', JSON.stringify(data.token));
        localStorage.setItem('flutter.pulseops_theme_mode', JSON.stringify('dark'));
        localStorage.removeItem('flutter.pulseops_patient_saved_appointments');
    }""", {"email": user["email"], "name": user["full_name"], "phone": user["phone"], "token": token})

    # ==========================================================
    # TEST 1: AI Assistant Screen UI & Interactive Slot Choice
    # ==========================================================
    print("Navigating to AI Assistant...")
    page.goto('http://127.0.0.1:8001/app/#/ai-assistant', wait_until='networkidle')
    time.sleep(4)

    # 1. Initial screen
    page.screenshot(path=os.path.join(OUT_DIR, "proof_ai_assistant_initial_capsules.png"))

    # 2. Ask "عايز احجز قلب" -> Assistant asks whether user wants earliest or specific time
    page.mouse.click(600, 860)
    time.sleep(0.5)
    page.keyboard.type("عايز احجز قلب")
    time.sleep(0.5)
    page.keyboard.press("Enter")
    time.sleep(4)
    page.screenshot(path=os.path.join(OUT_DIR, "proof_ai_assistant_asks_slot_preference.png"))

    # 3. Specify time: "احجزلي قلب الساعة 5 مع دكتور احمد حسن"
    page.mouse.click(600, 860)
    time.sleep(0.5)
    page.keyboard.type("احجزلي قلب الساعة 5 مع دكتور احمد حسن")
    time.sleep(0.5)
    page.keyboard.press("Enter")
    time.sleep(5)

    # Scroll down in message list to see full confirmation bubble
    page.mouse.move(600, 500)
    for _ in range(5):
        page.mouse.wheel(0, 300)
        time.sleep(0.2)
    time.sleep(1)
    page.screenshot(path=os.path.join(OUT_DIR, "proof_ai_assistant_confirmed_dr_ahmed_5pm_scrolled.png"))

    # ==========================================================
    # TEST 2: Book Appointment Screen (/book)
    # ==========================================================
    print("Navigating to /book...")
    page.goto('http://127.0.0.1:8001/app/#/book', wait_until='networkidle')
    time.sleep(4)
    page.screenshot(path=os.path.join(OUT_DIR, "proof_book_screen_real_doctors.png"))

    # Scroll down to see slots and submit button
    page.mouse.move(600, 500)
    for _ in range(5):
        page.mouse.wheel(0, 400)
        time.sleep(0.3)
    time.sleep(1)
    page.screenshot(path=os.path.join(OUT_DIR, "proof_book_screen_slots_and_confirm.png"))

    # Click Submit button (center bottom)
    page.mouse.click(720, 820)
    time.sleep(3)
    page.screenshot(path=os.path.join(OUT_DIR, "proof_book_dialog_confirmed.png"))

    # ==========================================================
    # TEST 3: Doctors Directory Screen (/doctors)
    # ==========================================================
    print("Navigating to /doctors...")
    page.goto('http://127.0.0.1:8001/app/#/doctors', wait_until='networkidle')
    time.sleep(4)
    page.screenshot(path=os.path.join(OUT_DIR, "proof_doctors_directory_real_db.png"))

    # ==========================================================
    # TEST 4: Patient Dashboard / Active Ticket
    # ==========================================================
    print("Navigating to Patient Dashboard...")
    page.goto('http://127.0.0.1:8001/app/#/patient-dashboard', wait_until='networkidle')
    time.sleep(4)
    page.screenshot(path=os.path.join(OUT_DIR, "proof_dashboard_real_doctor_ticket.png"))

    browser.close()
    print("ALL TESTS AND SCREENSHOTS COMPLETED!")
