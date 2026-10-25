"""Deterministic per-message language detection (Arabic / English).

The user's latest message is the PRIMARY signal for which language the
assistant replies in — never the interface language, never the previous
turn. Detection is script-based and therefore deterministic: the dominant
Unicode script wins; ties default to English.
"""
import re
from typing import Literal

Language = Literal["ar", "en"]

# Arabic script blocks: base + supplement + presentation forms
_ARABIC_RE = re.compile(
    "[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]"
)
# Latin letters (excludes digits/punctuation so "5:00 PM" is not "English")
_LATIN_RE = re.compile("[A-Za-z\u00C0-\u024F]")


def detect_language(text: str, default: Language = "en") -> Language:
    """Return 'ar' when Arabic script dominates, else 'en' (or the default for
    an empty/neutral message).

    Arabic letters are weighted double: speakers of Arabic routinely code-switch
    to English for technical nouns ("عايز احجز appointment مع dermatologist بكرة")
    while the sentence structure stays Arabic — pure character counting would
    misclassify those as English."""
    if not text:
        return default
    arabic_count = len(_ARABIC_RE.findall(text))
    if arabic_count == 0:
        return "en" if _LATIN_RE.search(text) else default
    latin_count = len(_LATIN_RE.findall(text))
    # Mixed "عايز احجز appointment مع dermatologist بكرة": weighted script wins.
    return "ar" if arabic_count * 2 >= latin_count else "en"
