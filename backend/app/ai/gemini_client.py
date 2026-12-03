"""Centralized Gemini access. Every Gemini call in the platform goes through
this module — no other file may import the google SDK or call the HTTP API."""
import base64
import io
import json
import logging
import re
import time
import wave
from typing import Any, Dict, List, Optional
import httpx

from app.core.config import get_settings
from app.core.exceptions import AiUnavailableError

logger = logging.getLogger("pulseops.ai")


class GeminiClient:
    """Thin REST client for the Gemini generateContent + embedding APIs."""

    def __init__(self) -> None:
        self._settings = get_settings()

    @property
    def configured(self) -> bool:
        return self._settings.gemini_configured

    def _headers(self) -> dict:
        return {"Content-Type": "application/json", "x-goog-api-key": self._settings.gemini_api_key}

    def _url(self, model: str, method: str) -> str:
        return (
            f"{self._settings.gemini_base_url}/v1beta/models/{model}:{method}"
        )

    def generate(
        self,
        contents: List[dict],
        system_instruction: Optional[str] = None,
        tools: Optional[List[dict]] = None,
        temperature: float = 0.2,
        max_output_tokens: int = 2048,
    ) -> dict:
        """Returns the raw candidate dict from the Gemini API. Walks the model
        fallback chain when a model is rate-limited or unavailable."""
        s = self._settings
        if not s.gemini_configured:
            raise AiUnavailableError("AI service is not configured.")
        body: Dict[str, Any] = {
            "contents": contents,
            "generationConfig": {
                "temperature": temperature,
                "maxOutputTokens": max_output_tokens,
            },
        }
        if self._settings.gemini_thinking_budget >= 0 and "2.5" in self._settings.gemini_model:
            body["generationConfig"]["thinkingConfig"] = {
                "thinkingBudget": self._settings.gemini_thinking_budget,
            }
        if system_instruction:
            body["systemInstruction"] = {"parts": [{"text": system_instruction}]}
        if tools:
            body["tools"] = tools

        response = None
        last_status = 0
        last_text = ""
        import time as _time
        now = _time.monotonic()
        http = _get_http_pool()

        # If all models in the chain are in cooldown, clear expired/transient ones so we always try
        if all(_MODEL_COOLDOWN.get(m, 0) > now for m in s.gemini_model_chain):
            _MODEL_COOLDOWN.clear()

        for model in s.gemini_model_chain:
            if _MODEL_COOLDOWN.get(model, 0) > now:
                continue  # known rate-limited right now — skip to the next bucket

            try:
                response = http.post(
                    self._url(model, "generateContent"),
                    headers=self._headers(),
                    json=body,
                    timeout=httpx.Timeout(12.0, connect=4.0),
                )
            except httpx.HTTPError as e:
                logger.warning("Gemini network error on %s: %s — trying next model", model, e)
                response = None
                continue

            if response.status_code < 400:
                _MODEL_COOLDOWN.pop(model, None)
                return self._candidate_from(response)

            last_status = response.status_code
            last_text = response.text[:300]
            # 429 = quota exhausted (30s cooldown)
            # 503 = overloaded transient spike (10s cooldown)
            # 404 = model retired (300s cooldown)
            if response.status_code in (429, 503, 404):
                cooldown_sec = 10.0 if response.status_code == 503 else (30.0 if response.status_code == 429 else 300.0)
                _MODEL_COOLDOWN[model] = _time.monotonic() + cooldown_sec
                logger.warning("Gemini model %s unavailable (%s) — fast fallback (cooldown %ss)", model, response.status_code, cooldown_sec)
                continue

            logger.warning("Gemini error %s: %s", response.status_code, response.text[:300])
            raise AiUnavailableError("AI service returned an error.")

        if response is None:
            logger.warning("Gemini unreachable across the whole model chain (network errors)")
            raise AiUnavailableError("AI service is temporarily unavailable.")
        if last_status == 429:
            raise AiUnavailableError("AI service is rate limited. Try again shortly.")
        logger.warning("Gemini error %s: %s", last_status, last_text)
        raise AiUnavailableError("AI service returned an error.")

    def generate_stream(
        self,
        contents: List[dict],
        system_instruction: Optional[str] = None,
        tools: Optional[List[dict]] = None,
        temperature: float = 0.2,
        max_output_tokens: int = 2048,
        on_text=None,
    ) -> dict:
        """Streaming variant of generate(). Calls ``on_text(delta)`` with text
        chunks as they arrive (only when the round produces plain text) and
        returns the assembled final candidate dict, the same shape as
        generate(). Falls back to the non-streaming path when the upstream
        stream cannot be established. Tool rounds emit no text deltas because
        their payload is a functionCall, not narration."""
        s = self._settings
        if not s.gemini_configured:
            raise AiUnavailableError("AI service is not configured.")
        body: Dict[str, Any] = {
            "contents": contents,
            "generationConfig": {
                "temperature": temperature,
                "maxOutputTokens": max_output_tokens,
            },
        }
        if s.gemini_thinking_budget >= 0 and "2.5" in s.gemini_model:
            body["generationConfig"]["thinkingConfig"] = {
                "thinkingBudget": s.gemini_thinking_budget,
            }
        if system_instruction:
            body["systemInstruction"] = {"parts": [{"text": system_instruction}]}
        if tools:
            body["tools"] = tools

        import time as _time
        now = _time.monotonic()
        http = _get_http_pool()

        if all(_MODEL_COOLDOWN.get(m, 0) > now for m in s.gemini_model_chain):
            _MODEL_COOLDOWN.clear()

        last_status = 0
        last_text = ""
        for model in s.gemini_model_chain:
            if _MODEL_COOLDOWN.get(model, 0) > now:
                continue
            try:
                with http.stream(
                    "POST",
                    self._url(model, "streamGenerateContent") + "?alt=sse",
                    headers=self._headers(),
                    json=body,
                    timeout=httpx.Timeout(30.0, connect=4.0),
                ) as response:
                    if response.status_code >= 400:
                        response.read()
                        last_status = response.status_code
                        last_text = response.text[:300]
                        if response.status_code in (429, 503, 404):
                            cooldown_sec = 10.0 if response.status_code == 503 else (30.0 if response.status_code == 429 else 300.0)
                            _MODEL_COOLDOWN[model] = _time.monotonic() + cooldown_sec
                            logger.warning("Gemini stream %s unavailable (%s) — fallback", model, response.status_code)
                            continue
                        logger.warning("Gemini stream error %s: %s", response.status_code, response.text[:300])
                        raise AiUnavailableError("AI service returned an error.")

                    text_parts: List[str] = []
                    call_parts: List[dict] = []
                    saw_call = False
                    thought_signature = None
                    finish_reason = "STOP"
                    for line in response.iter_lines():
                        line = (line or "").strip()
                        if not line.startswith("data:"):
                            continue
                        payload = line[5:].strip()
                        if not payload or payload == "[DONE]":
                            continue
                        try:
                            chunk = json.loads(payload)
                        except json.JSONDecodeError:
                            continue
                        candidates = chunk.get("candidates") or []
                        if not candidates:
                            continue
                        cand = candidates[0]
                        if cand.get("finishReason"):
                            finish_reason = cand["finishReason"]
                        if cand.get("thoughtSignature"):
                            thought_signature = cand["thoughtSignature"]
                        for part in cand.get("content", {}).get("parts", []):
                            if "text" in part:
                                if on_text and not saw_call and part["text"]:
                                    on_text(part["text"])
                                text_parts.append(part["text"])
                            elif "functionCall" in part:
                                saw_call = True
                                call_parts.append(part)

                    parts: List[dict] = []
                    if text_parts:
                        parts.append({"text": "".join(text_parts)})
                    parts.extend(call_parts)
                    if not parts:
                        # Empty stream — treat as unavailable for this model.
                        logger.warning("Gemini stream on %s returned no parts", model)
                        continue
                    candidate: Dict[str, Any] = {"content": {"role": "model", "parts": parts}, "finishReason": finish_reason}
                    if thought_signature:
                        candidate["thoughtSignature"] = thought_signature
                    _MODEL_COOLDOWN.pop(model, None)
                    return candidate
            except httpx.HTTPError as e:
                logger.warning("Gemini stream network error on %s: %s — trying next model", model, e)
                continue

        # Whole chain failed for streaming — fall back to the non-streaming path
        # (which enforces its own cooldowns) so behavior degrades gracefully.
        logger.warning("Gemini streaming unavailable across the chain (last status %s: %s) — falling back", last_status, last_text)
        return self.generate(contents, system_instruction=system_instruction, tools=tools,
                             temperature=temperature, max_output_tokens=max_output_tokens)

    def _candidate_from(self, response: httpx.Response) -> dict:
        data = response.json()
        candidates = data.get("candidates") or []
        if not candidates:
            block = data.get("promptFeedback", {}).get("blockReason")
            raise AiUnavailableError(
                f"AI did not return a response{f' (blocked: {block})' if block else ''}."
            )
        return candidates[0]

    def generate_text(self, prompt: str, system_instruction: Optional[str] = None,
                      temperature: float = 0.2) -> str:
        candidate = self.generate(
            contents=[{"role": "user", "parts": [{"text": prompt}]}],
            system_instruction=system_instruction,
            temperature=temperature,
        )
        parts = candidate.get("content", {}).get("parts", [])
        return "".join(p.get("text", "") for p in parts).strip()

    def generate_json(self, prompt: str, system_instruction: Optional[str] = None,
                      temperature: float = 0.1) -> dict:
        """Ask Gemini for JSON and parse defensively. Raises AiUnavailableError on
        malformed output — callers must never trust raw LLM text."""
        raw = self.generate_text(
            prompt + "\n\nRespond with ONLY a valid JSON object. No markdown, no commentary.",
            system_instruction=system_instruction,
            temperature=temperature,
        )
        return parse_json_object(raw)

    def embed(self, text: str) -> List[float]:
        s = self._settings
        if not s.gemini_configured:
            raise AiUnavailableError("AI service is not configured.")
        payload: Dict[str, Any] = {
            "model": f"models/{s.gemini_embedding_model}",
            "content": {"parts": [{"text": text}]},
        }
        if s.embedding_dim:
            # gemini-embedding-001 supports MRL truncation to a fixed size
            payload["outputDimensionality"] = s.embedding_dim
        try:
            response = httpx.post(
                self._url(s.gemini_embedding_model, "embedContent"),
                headers=self._headers(),
                json=payload,
                timeout=30,
            )
            response.raise_for_status()
            data = response.json()
            return data["embedding"]["values"]
        except (httpx.HTTPError, KeyError) as e:
            logger.warning("Embedding failed: %s", e)
            raise AiUnavailableError("Embedding service is unavailable.") from e

    def synthesize_speech(self, text: str) -> bytes:
        """Text to natural speech via Gemini TTS. Returns WAV bytes (24 kHz mono)."""
        s = self._settings
        if not s.gemini_configured:
            raise AiUnavailableError("AI service is not configured.")
        payload = {
            "model": s.gemini_tts_model,
            "input": [{"type": "user_input", "content": [{"type": "text", "text": text}]}],
            "response_format": {"type": "audio"},
            "generation_config": {"speech_config": [{"voice": s.gemini_tts_voice}]},
        }
        try:
            response = _get_http_pool().post(
                f"{s.gemini_base_url}/v1beta/interactions",
                headers=self._headers(),
                json=payload,
                timeout=s.gemini_timeout_seconds,
            )
            response.raise_for_status()
            return _audio_to_wav(response.json())
        except (httpx.HTTPError, ValueError, KeyError) as e:
            logger.warning("TTS failed: %s", e)
            raise AiUnavailableError("Voice service is unavailable.") from e


def _audio_to_wav(data: dict) -> bytes:
    """Pull the last audio part out of an interaction and make sure it is WAV."""
    parts = [
        c for step in data.get("steps", []) if step.get("type") == "model_output"
        for c in step.get("content", []) if c.get("type") == "audio"
    ]
    if not parts:
        raise ValueError("no audio in response")
    audio = base64.b64decode(parts[-1]["data"])
    if audio[:4] == b"RIFF":
        return audio
    buf = io.BytesIO()  # raw 16-bit PCM: add the WAV header
    with wave.open(buf, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(24000)
        w.writeframes(audio)
    return buf.getvalue()


def parse_json_object(raw: str) -> dict:
    """Extract the first JSON object from model output (handles ```json fences)."""
    text = raw.strip()
    fence = re.search(r"```(?:json)?\s*(\{.*?\})\s*```", text, re.DOTALL)
    if fence:
        text = fence.group(1)
    else:
        start = text.find("{")
        end = text.rfind("}")
        if start >= 0 and end > start:
            text = text[start:end + 1]
    try:
        parsed = json.loads(text)
    except json.JSONDecodeError as e:
        raise AiUnavailableError("AI returned malformed output.") from e
    if not isinstance(parsed, dict):
        raise AiUnavailableError("AI returned unexpected output shape.")
    return parsed


_gemini_client: Optional[GeminiClient] = None
_http_pool: Optional[httpx.Client] = None

# Per-model cooldown after a quota rejection so one exhausted model's daily
# bucket doesn't slow every request in the chain for the next 5 minutes.
_MODEL_COOLDOWN: Dict[str, float] = {}
_MODEL_COOLDOWN_SECONDS = 300.0


def _get_http_pool() -> httpx.Client:
    global _http_pool
    if _http_pool is None or _http_pool.is_closed:
        _http_pool = httpx.Client(
            limits=httpx.Limits(max_keepalive_connections=20, max_connections=40),
            timeout=httpx.Timeout(20.0, connect=5.0),
        )
    return _http_pool


def get_gemini_client() -> GeminiClient:
    global _gemini_client
    if _gemini_client is None:
        _gemini_client = GeminiClient()
    return _gemini_client
