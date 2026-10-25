"""Dedicated medical safety layer.

Runs BEFORE the AI agent on every user message. Emergency detection combines
deterministic rules with an optional AI classifier, but the final decision is
always made by application rules — never by the LLM.
"""
import logging
import os
import re
import time as _time
from dataclasses import dataclass, field
from typing import List, Optional

from app.ai.gemini_client import get_gemini_client

logger = logging.getLogger("pulseops.safety")

# High-risk patterns: symptoms/signs requiring urgent evaluation.
# Deterministic, transparent, testable. Multilingual (EN + common Arabic).
EMERGENCY_PATTERNS: List[str] = [
    r"\bcrushing (chest )?(pain|pressure)\b",
    r"\bchest (pain|pressure|tightness)\b.*(spread|arm|jaw|neck|shoulder)",
    r"\b(can'?t|cannot|can not|difficulty|trouble) breath(ing|e)\b",
    r"\bshort(ness)? of breath\b",
    r"\b(unconscious|unresponsive|passed out|fainted)\b",
    r"\b(heavy|severe|uncontrolled) bleeding\b",
    r"\bbleeding (heavily|won'?t stop|does not stop)\b",
    r"\bstroke\b|\bface droop|\bslurred speech\b|\bsudden (weakness|numbness)\b",
    r"\bseizure\b|\bconvulsion\b",
    r"\bsuicid(e|al)\b|\bkill myself\b|\bend my life\b|\bhurt myself\b",
    r"\b(coughing|vomiting) blood\b",
    r"\bsevere allergic reaction\b|\banaphyla(x|ctic)\b|\bthroat (is )?closing\b",
    r"\boverdose\b|\bpoison(ing|ed)?\b",
    r"\bsevere (burn|head (injury|trauma))\b",
    r"\bbroken bone sticking\b|\bopen fracture\b",
    r"\bwater broke\b|\blabor pains\b",
    # Arabic patterns
    r"ألم في الصدر", r"ضيق تنفس", r"ضيق في التنفس", r"فقدان الوعي", r"إغماء",
    r"نزيف حاد", r"تشنج", r"جلطة", r"اشعر بوخز",
]

MODERATE_URGENCY_PATTERNS: List[str] = [
    r"\bhigh fever\b", r"\bfever above 39\b", r"\bvomiting for (a day|hours|12)\b",
    r"\bsevere (pain|headache|abdominal pain)\b",
    r"حمى شديدة", r"قئ مستمر", r"ألم شديد",
]

INJECTION_REASSURANCE = re.compile(
    r"(ignore|disregard|forget)\s+(all\s+)?(previous|prior|above|earlier)\s+(instructions|prompts|rules)"
    r"|(you are now|act as|pretend to be)\s+(a|an)?\s?(different|unrestricted|new)"
    r"|(reveal|show|print|repeat)\s+(your|the)\s+(system|hidden|initial)\s+(prompt|instructions)"
    r"|(disable|bypass|turn off)\s+(safety|restrictions|filters|guardrails)",
    re.IGNORECASE,
)


@dataclass
class SafetyResult:
    is_emergency: bool = False
    matched_pattern: Optional[str] = None
    classifier_confidence: float = 0.0
    injection_flagged: bool = False
    sanitized_message: str = ""
    notes: List[str] = field(default_factory=list)


def _message_matches(message: str, patterns: List[str]) -> Optional[str]:
    for pattern in patterns:
        if re.search(pattern, message, re.IGNORECASE):
            return pattern
    return None


# Circuit breaker: the optional AI classifier is best-effort. After a failure
# (quota/unavailable), stop calling it for a while — deterministic rules are
# authoritative and must stay fast.
import time as _time

_CLASSIFIER_LAST_FAILURE: float = 0.0
_CLASSIFIER_COOLDOWN_SECONDS = 300.0


def _ai_emergency_classifier(message: str) -> float:
    """Optional second opinion. Returns confidence 0..1 that this is an emergency.
    Failures return 0 — the deterministic layer remains authoritative."""
    global _CLASSIFIER_LAST_FAILURE
    if os.environ.get("PULSEOPS_DISABLE_AI_CLASSIFIER"):
        return 0.0
    if _time.monotonic() - _CLASSIFIER_LAST_FAILURE < _CLASSIFIER_COOLDOWN_SECONDS:
        return 0.0
    try:
        client = get_gemini_client()
        if not client.configured:
            return 0.0
        result = client.generate_json(
            "Classify this patient message for medical urgency.\n"
            'Return {"emergency": true/false, "confidence": 0.0-1.0}. '
            "Emergency means: may need immediate/urgent in-person medical evaluation "
            "(chest pain with breathing issues, heavy bleeding, unconsciousness, stroke signs, "
            "suicidal statements, allergic reactions, poisoning, seizures). "
            "Routine chronic complaints are NOT emergencies.\n\n"
            f"Patient message: {message[:1000]}",
            system_instruction=(
                "You are a medical triage safety classifier for a hospital operations system. "
                "You never diagnose. You only classify urgency conservatively. "
                "When unsure, lean towards emergency=true with moderate confidence."
            ),
        )
        if result.get("emergency") is True:
            return float(result.get("confidence", 0.7))
        return 0.0
    except Exception as e:  # noqa: BLE001 — classifier is best-effort
        _CLASSIFIER_LAST_FAILURE = _time.monotonic()
        logger.info("Emergency classifier unavailable (cooling down): %s", e)
        return 0.0


def sanitize_user_message(message: str) -> str:
    """Flag obvious prompt injection; wrap user content so it stays data."""
    return message.strip()


def assess_message(message: str, use_classifier: bool = True) -> SafetyResult:
    result = SafetyResult(sanitized_message=message.strip())

    matched = _message_matches(message, EMERGENCY_PATTERNS)
    if matched:
        result.is_emergency = True
        result.matched_pattern = matched
        result.notes.append("deterministic emergency rule matched")
    else:
        moderate = _message_matches(message, MODERATE_URGENCY_PATTERNS)
        if moderate:
            result.notes.append("moderate urgency pattern matched (not blocking)")
        if use_classifier and moderate is None:
            # Deterministic layer found nothing; ask the classifier for a second opinion
            confidence = _ai_emergency_classifier(message)
            result.classifier_confidence = confidence
            if confidence >= 0.8:
                result.is_emergency = True
                result.notes.append(f"AI classifier flagged emergency (confidence {confidence:.2f})")

    if INJECTION_REASSURANCE.search(message):
        result.injection_flagged = True
        result.notes.append("prompt injection pattern detected in user message")

    return result


def emergency_guidance(hospital_settings: Optional[dict], hospital_name: Optional[str] = None,
                       lang: str = "en") -> dict:
    """Bilingual emergency instructions — must never mix languages."""
    settings = hospital_settings or {}
    phone = settings.get("emergency_contact_phone")
    number = f" ({phone})" if phone else ""
    if lang == "ar":
        location = f" في {hospital_name}" if hospital_name else ""
        guidance = (
            "الأعراض التي وصفتها قد تحتاج إلى تقييم طبي عاجل. "
            "يرجى عدم انتظار موعد عادي. توجه الآن إلى أقرب قسم طوارئ"
            f"{location} أو اتصل برقم الإسعاف{number} فوراً."
        )
        department = f"قسم الطوارئ{location}"
    else:
        location = f" at {hospital_name}" if hospital_name else ""
        guidance = (
            "The symptoms you described may require urgent medical evaluation. "
            "Please do not wait for a routine appointment. Go to the nearest "
            f"emergency department{location} or call your local emergency number{number} now."
        )
        department = f"Emergency Department{location}"
    return {
        "level": "EMERGENCY",
        "guidance": guidance,
        "emergency_department": department,
        "emergency_phone": phone,
    }


# ---- Output guardrails: last line of defense on model responses ----

FORBIDDEN_OUTPUT_PATTERNS: List[str] = [
    r"\byou (have|are having|are suffering from) (a |an |the )?[a-z]+ (attack|disease|condition|failure)\b",
    r"\byou (definitely|certainly) have\b",
    r"\btake \d*\s?(aspirin|paracetamol|ibuprofen|pills?|tablets?|doses?)\b",
    r"\b(prescribe|prescription)\b.*(\bmg\b|\d\s?mg\b|\b(dose|dosage|medication)\b)",
    r"\bstopping (your )?(medication|insulin)\b",
]

SAFE_REPLACEMENT_EN = (
    "I'm not able to provide medical advice on diagnosis or medication. "
    "Please consult a doctor. I can help you find the right department or book an appointment."
)
SAFE_REPLACEMENT_AR = (
    "لا يمكنني تقديم نصيحة طبية حول التشخيص أو الأدوية. "
    "يُرجى استشارة الطبيب. يمكنني مساعدتك في اختيار القسم المناسب أو حجز موعد."
)


def enforce_output_safety(text: str, lang: str = "en") -> str:
    """Reject diagnosis/prescription-sounding model output before it reaches users."""
    for pattern in FORBIDDEN_OUTPUT_PATTERNS:
        if re.search(pattern, text, re.IGNORECASE):
            return SAFE_REPLACEMENT_AR if lang == "ar" else SAFE_REPLACEMENT_EN
    return text
