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
from pydantic import BaseModel, Field

MODEL = os.getenv("GEMINI_TTS_MODEL", "gemini-3.8-flash-lite-tts")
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
_recent = defaultdict(deque)  # client ip -> timestamps of the last minute
_day = {"date": "", "count": 0}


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
    _check_limits(request.client.host if request.client else "unknown")
    payload = {
        "model": MODEL,
        "input": [{"type": "user_input", "content": [{
            "type": "text",
            "text": body.text,
            "annotations": [{"type": "speech_metadata", "style": STYLE}],
        }]}],
        "response_format": {"type": "audio"},
        "generation_config": {"speech_config": [{"voice": VOICE}]},
    }
    try:
        r = httpx.post(URL, json=payload, headers={"x-goog-api-key": key}, timeout=60)
        r.raise_for_status()
        wav = _to_wav(r.json())
    except (httpx.HTTPError, ValueError, KeyError):
        raise HTTPException(502, "Voice service is unavailable")
    return Response(content=wav, media_type="audio/wav")
