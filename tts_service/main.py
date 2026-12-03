"""PulseOps voice service: text in, natural Gemini speech (WAV) out.

Tiny on purpose: no database, no login. The Gemini key only lives in the
GEMINI_API_KEY environment variable on the server, never in the app.

Environment variables:
  GEMINI_API_KEY    required
  TTS_TOKEN         optional; when set, requests must send it as X-TTS-Token
  TTS_DAILY_LIMIT   optional, default 500 calls per day in total
  TTS_PER_MINUTE    optional, default 20 calls per minute per client IP
"""
import base64
import hmac
import io
import os
import time
import wave
from collections import defaultdict, deque

import httpx
from fastapi import FastAPI, Header, HTTPException, Request, Response
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

# Tried in order; when one model hits its daily free quota (429) the next one is used.
MODELS = os.getenv(
    "GEMINI_TTS_MODELS",
    "gemini-3.8-flash-lite-tts,gemini-3.8-flash-tts,gemini-3.1-flash-tts-preview",
).split(",")
VOICE = os.getenv("GEMINI_TTS_VOICE", "Puck")
STYLE = os.getenv(
    "GEMINI_TTS_STYLE",
    "Casual spoken Egyptian Arabic, Cairo dialect, not formal Modern Standard Arabic. "
    "Relaxed, warm, friendly, natural Egyptian pronunciation and rhythm, like talking to a friend.",
)
URL = "https://generativelanguage.googleapis.com/v1beta/interactions"
PER_MINUTE = int(os.getenv("TTS_PER_MINUTE", "20"))
DAILY_LIMIT = int(os.getenv("TTS_DAILY_LIMIT", "500"))

app = FastAPI(title="PulseOps voice")

# The web build runs on Firebase Hosting, a different origin from this service,
# so the browser refuses the response unless it is told it may have it.
APP_ORIGINS = [
    o.strip()
    for o in os.getenv(
        "TTS_ALLOWED_ORIGINS",
        "https://pulseops-4ed60.web.app,https://pulseops-4ed60.firebaseapp.com",
    ).split(",")
    if o.strip()
]
app.add_middleware(
    CORSMiddleware,
    allow_origins=APP_ORIGINS,
    # localhost on any port, for flutter run -d chrome during development
    allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_methods=["POST", "OPTIONS"],
    allow_headers=["Content-Type", "X-TTS-Token"],
    max_age=600,
)
_recent = defaultdict(deque)  # client ip -> timestamps of the last minute
_day = {"date": "", "count": 0}
_cache = {}  # text -> wav, so a repeated sentence never costs a Gemini call


CHAT_MODELS = os.getenv(
    "GEMINI_CHAT_MODELS", "gemini-3.5-flash-lite,gemini-flash-lite-latest,gemini-3.5-flash"
).split(",")
CHAT_RULES = (
    "You are the PulseOps medical assistant inside a hospital app. "
    "LANGUAGE RULE: look only at the language of the User message. If it is Arabic, answer in "
    "casual Egyptian Arabic (Cairo dialect, not formal Modern Standard Arabic). If it is English, "
    "answer in English, even though the app draft is written in Arabic: translate what you need. "
    "The app draft is background information only. Use it when it is relevant to the user's "
    "message, ignore it for greetings or small talk. Be short, warm and clear, plain text only "
    "(no markdown, no asterisks). Give general guidance only, never a diagnosis, and suggest "
    "seeing a doctor when it matters. Never invent hospitals, doctors, departments, "
    "appointments or queue numbers: use only those in the draft."
)


class ChatRequest(BaseModel):
    message: str = Field(min_length=1, max_length=2000)
    draft: str = Field(default="", max_length=4000)


class TtsRequest(BaseModel):
    text: str = Field(min_length=1, max_length=1500)


def _check_limits(ip: str) -> None:
    now = time.time()
    calls = _recent[ip]
    while calls and now - calls[0] > 60:
        calls.popleft()
    if len(calls) >= PER_MINUTE:
        raise HTTPException(429, "Too many requests")
    today = time.strftime("%Y-%m-%d", time.gmtime())
    if _day["date"] != today:
        _day.update(date=today, count=0)
    if _day["count"] >= DAILY_LIMIT:
        raise HTTPException(429, "Daily limit reached")
    calls.append(now)
    _day["count"] += 1


def _to_wav(data: dict) -> bytes:
    parts = [
        c for step in data.get("steps", []) if step.get("type") == "model_output"
        for c in step.get("content", []) if c.get("type") == "audio"
    ]
    if not parts:
        raise ValueError("no audio in response")
    audio = base64.b64decode(parts[-1]["data"])
    if audio[:4] == b"RIFF":
        return audio
    buf = io.BytesIO()  # raw 16-bit PCM at 24 kHz: add the WAV header
    with wave.open(buf, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(24000)
        w.writeframes(audio)
    return buf.getvalue()


@app.get("/health")
def health():
    return {"ok": True}


@app.post("/tts")
def tts(body: TtsRequest, request: Request, x_tts_token: str = Header(default="")):
    expected = os.getenv("TTS_TOKEN", "")
    if expected and not hmac.compare_digest(x_tts_token, expected):
        raise HTTPException(401, "Unauthorized")
    key = os.getenv("GEMINI_API_KEY", "")
    if not key:
        raise HTTPException(503, "Voice is not configured")
    if body.text in _cache:
        return Response(content=_cache[body.text], media_type="audio/wav")
    _check_limits(request.client.host if request.client else "unknown")
    def build(model: str, with_style: bool) -> dict:
        part = {"type": "text", "text": body.text}
        if with_style:
            part["annotations"] = [{"type": "speech_metadata", "style": STYLE}]
        return {
            "model": model,
            "input": [{"type": "user_input", "content": [part]}],
            "response_format": {"type": "audio"},
            "generation_config": {"speech_config": [{"voice": VOICE}]},
        }

    wav, last = None, "unknown"
    for model in MODELS:
        for with_style in (True, False):
            try:
                r = httpx.post(URL, json=build(model, with_style), headers={"x-goog-api-key": key}, timeout=25)
                r.raise_for_status()
                wav = _to_wav(r.json())
                break
            except httpx.HTTPStatusError as e:
                last = f"{model}: upstream {e.response.status_code}"
                if e.response.status_code == 429:
                    break  # quota used up on this model: go to the next model
            except (httpx.HTTPError, ValueError, KeyError) as e:
                last = f"{model}: {type(e).__name__}"
        if wav is not None:
            break
    if wav is None:
        raise HTTPException(502, f"Voice service is unavailable ({last})")
    if len(_cache) < 50:
        _cache[body.text] = wav
    return Response(content=wav, media_type="audio/wav")


@app.post("/chat")
def chat(body: ChatRequest, request: Request, x_tts_token: str = Header(default="")):
    expected = os.getenv("TTS_TOKEN", "")
    if expected and not hmac.compare_digest(x_tts_token, expected):
        raise HTTPException(401, "Unauthorized")
    key = os.getenv("GEMINI_API_KEY", "")
    if not key:
        raise HTTPException(503, "Chat is not configured")
    _check_limits(request.client.host if request.client else "unknown")
    prompt = f"User message:\n{body.message}\n\nApp draft (facts to rely on):\n{body.draft}"
    payload = {
        "systemInstruction": {"parts": [{"text": CHAT_RULES}]},
        "contents": [{"role": "user", "parts": [{"text": prompt}]}],
        "generationConfig": {"temperature": 0.4, "maxOutputTokens": 700},
    }
    for model in CHAT_MODELS:
        try:
            r = httpx.post(
                f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent",
                json=payload, headers={"x-goog-api-key": key}, timeout=20,
            )
            r.raise_for_status()
            parts = r.json()["candidates"][0]["content"]["parts"]
            text = "".join(p.get("text", "") for p in parts).strip()
            if text:
                return {"reply": text}
        except (httpx.HTTPError, KeyError, IndexError, ValueError):
            continue
    raise HTTPException(502, "Chat service is unavailable")
