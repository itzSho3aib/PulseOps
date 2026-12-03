from functools import lru_cache
from typing import List, Union

from pydantic import field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


from pathlib import Path

_BACKEND_DIR = Path(__file__).resolve().parent.parent.parent
_ENV_FILE = _BACKEND_DIR / ".env"


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=(_ENV_FILE, ".env"),
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_name: str = "PulseOps"
    version: str = "2.3.2"
    env: str = "development"
    debug: bool = True
    log_level: str = "INFO"

    database_url: str = "postgresql+psycopg://postgres@localhost:5433/pulseops"

    jwt_secret: str = "dev-secret-change-me"
    jwt_refresh_secret: str = "dev-refresh-secret-change-me"
    jwt_algorithm: str = "HS256"
    access_token_expire_minutes: int = 30
    refresh_token_expire_days: int = 7

    gemini_api_key: str = ""
    gemini_model: str = "gemini-3.5-flash-lite"
    # Tried in order when the primary model is rate-limited/unavailable — each
    # Gemini model has its own daily quota bucket, so this keeps the assistant
    # alive across quota resets.
    gemini_fallback_models: Union[str, List[str]] = "gemini-flash-lite-latest,gemini-3.1-flash-lite,gemini-3.5-flash,gemini-3-flash-preview,gemini-flash-latest,gemini-3.8-flash"
    gemini_embedding_model: str = "gemini-embedding-001"
    # Natural spoken voice for the assistant (Gemini TTS, key stays server-side).
    gemini_tts_model: str = "gemini-3.8-flash-lite-tts"
    gemini_tts_voice: str = "Puck"
    embedding_dim: int = 768
    # 0 disables "thinking" for 2.5-flash models (fast ops-assistant replies);
    # -1 lets the model decide.
    gemini_thinking_budget: int = 0
    gemini_base_url: str = "https://generativelanguage.googleapis.com"
    gemini_timeout_seconds: int = 60

    # Plain str so older pydantic-settings versions don't JSON-decode it; the
    # validator normalizes comma-separated values into a list. The Capacitor
    # Android webview calls the API from origin https://localhost — it must be
    # allowed or every request from the installed app is CORS-blocked.
    cors_origins: Union[str, List[str]] = (
        "http://localhost:5173,http://localhost:3000,http://127.0.0.1:7357,"
        "http://127.0.0.1:7358,http://localhost:7357,http://localhost:7358,"
        "https://localhost,http://localhost,capacitor://localhost,ionic://localhost"
    )

    rate_limit_auth_per_minute: int = 10
    rate_limit_ai_per_minute: int = 20

    upload_dir: str = "./data/uploads"
    max_pdf_mb: int = 15
    max_pdf_pages: int = 300

    n8n_base_url: str = ""
    n8n_webhook_url: str = ""
    n8n_webhook_secret: str = "dev-webhook-secret"

    # Web Push (VAPID). Both keys are raw base64url (32-byte private,
    # 65-byte uncompressed public point). Generate with:
    #   python -c "from cryptography.hazmat.primitives.asymmetric import ec;
    #   from cryptography.hazmat.primitives import serialization; import base64;
    #   k = ec.generate_private_key(ec.SECP256R1());
    #   print(base64.urlsafe_b64encode(k.private_numbers().private_value.to_bytes(32,'big')).decode().rstrip('='));
    #   print(base64.urlsafe_b64encode(k.public_key().public_bytes(serialization.Encoding.X962, serialization.PublicFormat.UncompressedPoint)).decode().rstrip('='))"
    push_vapid_private_key: str = ""
    push_vapid_public_key: str = ""
    push_vapid_subject: str = "mailto:ops@pulseops.local"

    # Built-in appointment reminder scheduler (works without n8n): reminders
    # go out for appointments starting within the window.
    reminder_window_hours: int = 24
    reminder_check_interval_minutes: int = 5

    smtp_host: str = ""
    smtp_port: int = 587
    smtp_user: str = ""
    smtp_password: str = ""
    smtp_from: str = "no-reply@pulseops.local"

    # Paymob Accept (Egypt) & Stripe Checkout for appointment and consultation payments.
    # Paymob Demo Mode is enabled by default so Egyptian cards (Meeza/Visa/MC),
    # Mobile Wallets (Vodafone Cash), InstaPay, and Fawry can be tested out-of-the-box.
    paymob_api_key: str = ""
    paymob_integration_id: str = ""
    paymob_iframe_id: str = ""
    paymob_hmac_secret: str = ""
    paymob_demo_mode: bool = True

    stripe_secret_key: str = ""
    stripe_webhook_secret: str = ""
    stripe_currency: str = "egp"
    stripe_timeout_seconds: int = 20
    # Public origin that serves the Flutter web build; used for payment
    # success/cancel redirect URLs. Example: https://pulseops.example.com
    public_app_url: str = "http://localhost:8001"

    # SMS Delivery Settings (Twilio or Custom SMS Gateway)
    twilio_account_sid: str = ""
    twilio_auth_token: str = ""
    twilio_from_number: str = ""
    sms_gateway_url: str = ""
    sms_gateway_api_key: str = ""

    @field_validator("cors_origins", mode="after")
    @classmethod
    def _split_origins(cls, v):
        if isinstance(v, str):
            return [o.strip() for o in v.split(",") if o.strip()]
        return v

    @field_validator("gemini_fallback_models", mode="after")
    @classmethod
    def _split_fallbacks(cls, v):
        if isinstance(v, str):
            return [o.strip() for o in v.split(",") if o.strip()]
        return v

    @property
    def gemini_model_chain(self) -> List[str]:
        return [self.gemini_model] + [m for m in (self.gemini_fallback_models or []) if m != self.gemini_model]

    @property
    def gemini_configured(self) -> bool:
        return bool(self.gemini_api_key) and not self.gemini_api_key.startswith("YOUR_")

    @property
    def smtp_configured(self) -> bool:
        return bool(self.smtp_host)

    @property
    def stripe_configured(self) -> bool:
        key = (self.stripe_secret_key or "").strip()
        return bool(key) and not key.startswith("YOUR_")

    @property
    def paymob_configured(self) -> bool:
        key = (self.paymob_api_key or "").strip()
        return bool(key) and not key.startswith("YOUR_") and bool(self.paymob_integration_id)

    @property
    def online_payment_enabled(self) -> bool:
        return bool(self.paymob_demo_mode or self.paymob_configured or self.stripe_configured)

    @property
    def n8n_configured(self) -> bool:
        return bool(self.n8n_webhook_url)

    @property
    def push_configured(self) -> bool:
        return bool(self.push_vapid_private_key and self.push_vapid_public_key)

    @property
    def sms_configured(self) -> bool:
        return bool(
            (self.twilio_account_sid and self.twilio_auth_token and self.twilio_from_number)
            or self.sms_gateway_url
        )


@lru_cache
def get_settings() -> Settings:
    return Settings()
