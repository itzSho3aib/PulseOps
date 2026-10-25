import uuid
import pytest
from app.database.session import SessionLocal
from app.models.identity import User, ActionToken
from app.services import auth_service
from app.core.exceptions import NotFoundError, ValidationError
from app.core.security import hash_refresh_token

def test_full_two_step_verification_and_forgot_password():
    db = SessionLocal()
    try:
        test_email = f"patient.test_{uuid.uuid4().hex[:6]}@pulseops.dev"
        test_phone = f"010{uuid.uuid4().int % 90000000 + 10000000}"
        test_pass = "StrongPass123!"

        # 1. Registration
        reg = auth_service.register_patient(db, test_email, test_pass, "Test Patient", test_phone, None, "MALE")
        assert reg["requires_verification"] is True
        assert reg.get("dev_code") is None

        user = db.query(User).filter(User.email == test_email).first()
        assert user is not None
        assert user.email_verified_at is None
        assert user.phone_verified_at is None

        # Find the email OTP
        email_token = db.query(ActionToken).filter(
            ActionToken.user_id == user.id,
            ActionToken.token_type == "EMAIL_VERIFICATION",
            ActionToken.used_at.is_(None)
        ).first()
        assert email_token is not None

        # Find code matching the hash
        code = None
        for c in range(100000, 1000000):
            if hash_refresh_token(f"{user.id}:{c}") == email_token.token_hash:
                code = str(c)
                break
        assert code is not None

        # Step 1: Verify Email OTP
        v_email = auth_service.verify_email_code(db, test_email, code)
        assert v_email["email_verified"] is True
        assert v_email["phone_verification_required"] is True
        assert user.email_verified_at is not None

        # Step 2: Verify Phone OTP
        phone_token = db.query(ActionToken).filter(
            ActionToken.user_id == user.id,
            ActionToken.token_type == "PHONE_VERIFICATION",
            ActionToken.used_at.is_(None)
        ).first()
        assert phone_token is not None

        phone_code = None
        for c in range(100000, 1000000):
            if hash_refresh_token(f"{user.id}:{c}") == phone_token.token_hash:
                phone_code = str(c)
                break
        assert phone_code is not None

        v_phone = auth_service.verify_phone_code(db, test_email, phone_code)
        assert user.phone_verified_at is not None
        assert user.is_active is True
        assert "tokens" in v_phone

        # 3. Forgot password with non-existing email
        with pytest.raises(NotFoundError) as exc_email:
            auth_service.request_password_reset(db, "nonexistent_patient_999@example.com")
        assert "هذا البريد الإلكتروني غير مسجل لدينا" in str(exc_email.value.message)

        # 4. Forgot password with non-existing phone
        with pytest.raises(NotFoundError) as exc_phone:
            auth_service.request_password_reset(db, "01000000000")
        assert "غير مسجل لدينا" in str(exc_phone.value.message)

        # 5. Forgot password with registered email -> returns channel EMAIL
        pw_email = auth_service.request_password_reset(db, test_email)
        assert pw_email["channel"] == "EMAIL"
        assert pw_email.get("dev_code") is None

        # 6. Forgot password with registered phone -> returns channel SMS
        pw_phone = auth_service.request_password_reset(db, test_phone)
        assert pw_phone["channel"] == "SMS"
        assert pw_phone.get("dev_code") is None

        # 7. Reset password using the code dispatched
        reset_token = db.query(ActionToken).filter(
            ActionToken.user_id == user.id,
            ActionToken.token_type == "PASSWORD_RESET",
            ActionToken.used_at.is_(None)
        ).first()
        assert reset_token is not None

        reset_code = None
        for c in range(100000, 1000000):
            if hash_refresh_token(f"{user.id}:{c}") == reset_token.token_hash:
                reset_code = str(c)
                break
        assert reset_code is not None

        new_pass = "BrandNewPass2026!"
        auth_service.reset_password(db, reset_code, new_pass, identifier=test_phone)

        # 8. Authenticate with new password
        auth_res = auth_service.authenticate(db, test_email, new_pass, hospital_id=None)
        assert auth_res["user"].id == user.id

    finally:
        db.close()
