"""End-to-end smoke test against the running backend (http://127.0.0.1:8001)."""
import json
import sys
import urllib.request

BASE = "http://127.0.0.1:8001/api/v1"
PASS = "Password@123!"


def call(method, path, token=None, body=None):
    req = urllib.request.Request(BASE + path, method=method)
    req.add_header("Content-Type", "application/json")
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    data = json.dumps(body).encode() if body is not None else None
    try:
        with urllib.request.urlopen(req, data) as r:
            return r.status, json.loads(r.read())
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read())


def login(email):
    status, body = call("POST", "/auth/login", body={"email": email, "password": PASS})
    assert status == 200, f"login {email} failed: {body}"
    return body["data"]["tokens"]["access_token"], body["data"]


results = []


def check(name, ok, detail=""):
    results.append((name, ok, detail))
    print(("PASS" if ok else "FAIL"), "-", name, ("| " + detail if detail else ""))


# ---------- patient login + discovery ----------
sara_token, sara = login("patient.sara@pulseops.dev")
check("patient login", True, sara["user"]["email"])

status, body = call("GET", "/hospitals")
hospitals = body["data"]["items"]
check("hospital search (public)", status == 200 and len(hospitals) >= 3, f"{len(hospitals)} hospitals")

shifa = next(h for h in hospitals if h["code"] == "SHIFA")
status, body = call("GET", f"/departments?hospital_id={shifa['id']}")
departments = body["data"]
check("departments list", status == 200 and len(departments) >= 5, f"{len(departments)} departments")

derm = next(d for d in departments if d["code"] == "DERM")
status, body = call("GET", f"/doctors?hospital_id={shifa['id']}&department_id={derm['id']}")
doctors = body["data"]["items"]
check("doctors list (dermatology)", status == 200 and len(doctors) >= 1, doctors[0]["name"] if doctors else "none")

doctor, slot, day_iso, alt_slot = None, None, None, None
from datetime import date as _date, timedelta as _td
for d in doctors + call("GET", f"/doctors?hospital_id={shifa['id']}")[1]["data"]["items"]:
    if doctor:
        break
    for offset in range(1, 8):
        day = _date.today() + _td(days=offset)
        status, body = call("GET",
                            f"/doctors/{d['id']}/available-slots?date={day.isoformat()}",
                            sara_token)
        if status == 200:
            available = [s for s in body["data"]["slots"] if s["available"]]
            if len(available) >= 2:
                doctor, slot, day_iso, alt_slot = d, available[0], day.isoformat(), available[1]
                break
slots = [slot] if slot else []
check("real available slots from schedules", doctor is not None,
      f"{day_iso} {slot['start'] if slot else ''} with {doctor['name'] if doctor else '-'}")

# ---------- booking + double booking ----------
status, body = call("POST", "/appointments", sara_token, {
    "doctor_id": doctor["id"], "date": day_iso, "start_time": slot["start"]})
check("patient books real slot", status == 201, f"{day_iso} at {slot['start']}")
appointment = body["data"]

mohammed_token, _ = login("patient.mohammed@pulseops.dev")
status, body = call("POST", "/appointments", mohammed_token, {
    "doctor_id": doctor["id"], "date": day_iso, "start_time": slot["start"]})
check("double booking prevented", status == 409 and body["error"]["code"] == "SLOT_TAKEN")

# ---------- AI assistant: emergency ----------
status, body = call("POST", "/ai/conversations", sara_token, {"hospital_id": shifa["id"]})
conv = body["data"]["id"]
status, body = call("POST", "/ai/chat", sara_token, {
    "conversation_id": conv,
    "message": "I have severe chest pain and I cannot breathe"})
emergency = body["data"].get("emergency")
check("emergency safety layer interrupts", status == 200 and emergency and emergency["level"] == "EMERGENCY",
      (emergency or {}).get("guidance", "")[:60] + "…")

# ---------- AI assistant: booking with confirmation ----------
# Deterministic flow: the agent first checks real availability, then the user
# picks a concrete slot. We ask for a specific existing slot (second one, since
# the first was booked through the normal UI above).
pending = None
for attempt in range(2):  # LLM output is non-deterministic; retry once if needed
    status, body = call("POST", "/ai/chat", sara_token, {
        "conversation_id": conv,
        "message": f"Please book {doctor['name']} on {day_iso} at {alt_slot['start']} for me."})
    pending = body["data"].get("pending_action")
    if pending:
        break
check("AI prepares booking (never auto-books)", pending is not None and pending["action"] == "BOOK",
      str(pending.get("summary", {}))[:80] if pending else "no pending action after retries")

if pending:
    status, body = call("POST", f"/ai/actions/{pending['action_id']}/confirm", sara_token)
    confirmed = body["data"]
    check("explicit confirmation books the appointment",
          status == 200 and confirmed.get("appointment", {}).get("status") == "BOOKED",
          f"new appointment {confirmed.get('appointment', {}).get('date')} "
          f"{confirmed.get('appointment', {}).get('start_time')}")

# ---------- AI assistant: RAG ----------
status, body = call("POST", "/ai/chat", sara_token, {
    "conversation_id": conv,
    "message": "What documents do I need to bring for my appointment?"})
citations = body["data"].get("citations")
answer = body["data"]["message"]["content"]
check("RAG answers from hospital PDFs with citations",
      status == 200 and citations and len(citations) > 0,
      f"sources: {[(c['filename'], c['page_number']) for c in (citations or [])][:2]}")

# ---------- ML (manager has ml:use; receptionist correctly does not) ----------
manager_token, _ = login("manager.cardio.alshifa@pulseops.dev")
status, body = call("GET", "/appointments?status=BOOKED&page_size=1", manager_token)
items = body["data"]["items"]
if items:
    status, body = call("POST", f"/ml/no-show/{items[0]['id']}", manager_token)
    prob = body["data"].get("probability")
    check("no-show prediction", status == 200 and prob is not None and 0 <= prob <= 1,
          f"probability {prob}")

status, body = call("GET", "/ml/demand?days=7", manager_token)
check("demand forecast (7 days)", status == 200 and len(body["data"]["forecast"]) == 7,
      f"first day hours: {len(body['data']['forecast'][0]['hours'])}")

status, body = call("GET", "/analytics/bottlenecks", manager_token)
bn = body["data"]["bottlenecks"]
check("bottleneck detection", status == 200 and isinstance(bn, list),
      f"{len(bn)} bottlenecks: " + "; ".join(b["department_name"] for b in bn[:3]))

# ---------- admin analytics + recommendations ----------
admin_token, _ = login("admin.alshifa@pulseops.dev")
status, body = call("GET", "/analytics/overview", admin_token)
ov = body["data"]
check("hospital overview KPIs", status == 200 and "by_status" in ov,
      f"today total {ov['total_appointments']}, no-show rate 30d {ov['no_show_rate_30d']}")

status, body = call("POST", "/recommendations/generate", admin_token)
status, body = call("GET", "/recommendations?status=PENDING", admin_token)
recs = body["data"]
check("recommendations generated + pending approval", status == 200 and len(recs) > 0,
      f"{len(recs)} pending — e.g. " + (recs[0]["title"] if recs else "-"))

# tenant isolation: Al-Shifa admin cannot manage Northgate
status, body = call("GET", "/hospitals")
north = next(h for h in body["data"]["items"] if h["code"] != "SHIFA")
status, body = call("GET", f"/departments?hospital_id={north['id']}")
north_dept = body["data"][0]["id"]
status, body = call("POST", "/clinics", admin_token, {
    "hospital_id": north["id"], "department_id": north_dept, "name": "Hostile"})
check("tenant isolation blocks cross-hospital write", status == 403)

# ---------- AI audit ----------
status, body = call("GET", "/audit/ai?page_size=5", admin_token)
logs = body["data"]["items"]
check("AI audit log populated", status == 200 and len(logs) > 0,
      f"{body['data']['total']} entries; latest intent: {logs[0]['intent'] if logs else '-'}")

print()
failed = [r for r in results if not r[1]]
print(f"=== {len(results) - len(failed)}/{len(results)} passed ===")
sys.exit(1 if failed else 0)
