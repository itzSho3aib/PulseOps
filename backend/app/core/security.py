import hashlib
import hmac
import secrets
from datetime import datetime, timedelta, timezone
from typing import Any, Dict, List, Optional

import bcrypt
import jwt

from app.core.config import get_settings
from app.core.exceptions import TokenExpiredError, TokenInvalidError

_settings = get_settings()


# ---------- Passwords ----------

def hash_password(password: str) -> str:
    return bcrypt.hashpw(password.encode("utf-8"), bcrypt.gensalt(rounds=12)).decode("utf-8")


def verify_password(password: str, password_hash: str) -> bool:
    try:
        return bcrypt.checkpw(password.encode("utf-8"), password_hash.encode("utf-8"))
    except ValueError:
        return False


def password_meets_policy(password: str) -> bool:
    return (
        len(password) >= 8
        and any(c.islower() for c in password)
        and any(c.isupper() for c in password)
        and any(c.isdigit() for c in password)
    )


# ---------- Tokens ----------

def _hash_token(token: str) -> str:
    return hashlib.sha256(token.encode("utf-8")).hexdigest()


def hash_refresh_token(token: str) -> str:
    return _hash_token(token)


def create_access_token(user_id: str, email: str, hospital_id: Optional[str], roles: List[str], jti: Optional[str] = None) -> str:
    s = get_settings()
    now = datetime.now(timezone.utc)
    payload = {
        "sub": str(user_id),
        "email": email,
        "hospital_id": str(hospital_id) if hospital_id else None,
        "roles": roles,
        "typ": "access",
        "iat": now,
        "exp": now + timedelta(minutes=s.access_token_expire_minutes),
        "jti": jti or secrets.token_hex(8),
    }
    return jwt.encode(payload, s.jwt_secret, algorithm=s.jwt_algorithm)


def create_refresh_token(user_id: str) -> tuple[str, datetime]:
    """Returns (token, expires_at). Token itself is stored only as a hash."""
    s = get_settings()
    now = datetime.now(timezone.utc)
    expires_at = now + timedelta(days=s.refresh_token_expire_days)
    payload = {
        "sub": str(user_id),
        "typ": "refresh",
        "iat": now,
        "exp": expires_at,
        "jti": secrets.token_hex(12),
    }
    token = jwt.encode(payload, s.jwt_refresh_secret, algorithm=s.jwt_algorithm)
    return token, expires_at


def decode_token(token: str, expected_type: str = "access") -> Dict[str, Any]:
    s = get_settings()
    secret = s.jwt_secret if expected_type == "access" else s.jwt_refresh_secret
    try:
        payload = jwt.decode(token, secret, algorithms=[s.jwt_algorithm])
    except jwt.ExpiredSignatureError as e:
        raise TokenExpiredError("Token has expired") from e
    except jwt.InvalidTokenError as e:
        raise TokenInvalidError("Token is invalid") from e
    if payload.get("typ") != expected_type:
        raise TokenInvalidError("Wrong token type")
    return payload


def webhook_signature(body: bytes, secret: str) -> str:
    return hmac.new(secret.encode("utf-8"), body, hashlib.sha256).hexdigest()
