import pytest

from app.core.exceptions import TokenExpiredError, TokenInvalidError
from app.core.security import (
    create_access_token, create_refresh_token, decode_token,
    hash_password, password_meets_policy, verify_password,
)


class TestPasswords:
    def test_hash_and_verify(self):
        hashed = hash_password("Password@123!")
        assert hashed != "Password@123!"
        assert verify_password("Password@123!", hashed)
        assert not verify_password("wrong", hashed)

    def test_hash_is_salted(self):
        assert hash_password("Password@123!") != hash_password("Password@123!")

    @pytest.mark.parametrize("password,ok", [
        ("Password@123!", True),
        ("password1A", True),
        ("alllowercase1", False),
        ("ALLUPPERCASE1", False),
        ("NoDigitsHere!", False),
        ("Sh1rt", False),
    ])
    def test_password_policy(self, password, ok):
        assert password_meets_policy(password) == ok


class TestTokens:
    def test_access_token_roundtrip(self):
        token = create_access_token("user-1", "a@b.c", "h-1", ["PATIENT"])
        payload = decode_token(token, expected_type="access")
        assert payload["sub"] == "user-1"
        assert payload["roles"] == ["PATIENT"]
        assert payload["typ"] == "access"

    def test_refresh_token_is_different_type(self):
        token, expires = create_refresh_token("user-1")
        payload = decode_token(token, expected_type="refresh")
        assert payload["typ"] == "refresh"
        with pytest.raises(TokenInvalidError):
            decode_token(token, expected_type="access")  # cannot use refresh as access

    def test_access_token_rejected_as_refresh(self):
        token = create_access_token("u", "e", None, [])
        with pytest.raises(TokenInvalidError):
            decode_token(token, expected_type="refresh")

    def test_garbage_token_rejected(self):
        with pytest.raises(TokenInvalidError):
            decode_token("garbage.token.here")

    def test_expired_token(self, monkeypatch):
        from app.core.config import get_settings
        monkeypatch.setattr(get_settings(), "access_token_expire_minutes", -1)
        token = create_access_token("u", "e", None, [])
        with pytest.raises(TokenExpiredError):
            decode_token(token)


class TestAuthServiceUnit:
    def test_unregistered_email_forgot_password_raises_not_found(self):
        from unittest.mock import MagicMock
        from app.services import auth_service
        from app.core.exceptions import NotFoundError

        db = MagicMock()
        db.query.return_value.filter.return_value.first.return_value = None
        with pytest.raises(NotFoundError) as exc_info:
            auth_service.request_password_reset(db, "unregistered@example.com")
        assert "غير مسجل لدينا" in str(exc_info.value)
        assert "المربوط بمنصتنا" in str(exc_info.value)

    def test_unregistered_phone_forgot_password_raises_not_found(self):
        from unittest.mock import MagicMock
        from app.services import auth_service
        from app.core.exceptions import NotFoundError

        db = MagicMock()
        db.query.return_value.filter.return_value.first.return_value = None
        db.query.return_value.filter.return_value.all.return_value = []
        with pytest.raises(NotFoundError) as exc_info:
            auth_service.request_password_reset(db, "01099998888")
        assert "غير مسجل لدينا" in str(exc_info.value)
        assert "المربوط بمنصتنا" in str(exc_info.value)

    def test_phone_sms_dispatched_on_forgot_password(self, monkeypatch):
        from unittest.mock import MagicMock
        from app.services import auth_service
        from app.models.identity import User
        import uuid

        sms_sent = []
        monkeypatch.setattr("app.services.auth_service.send_sms", lambda phone, msg: sms_sent.append((phone, msg)))
        monkeypatch.setattr("app.services.auth_service.send_email_smtp", lambda to, s, b: None)

        fake_user = MagicMock(spec=User)
        fake_user.id = uuid.uuid4()
        fake_user.full_name = "Sara Mostafa"
        fake_user.phone = "01012345678"
        fake_user.email = "sara@pulseops.dev"

        db = MagicMock()
        db.query.return_value.filter.return_value.first.return_value = fake_user

        res = auth_service.request_password_reset(db, "01012345678")
        assert len(sms_sent) == 1
        assert sms_sent[0][0] == "01012345678"
        assert "كود استعادة كلمة المرور" in sms_sent[0][1]
        assert "phone_masked" in res

