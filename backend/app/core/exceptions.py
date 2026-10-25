from typing import Any, Dict, Optional


class AppError(Exception):
    """Base class for all application errors. Never leak stack traces."""

    status_code: int = 400
    code: str = "BAD_REQUEST"

    def __init__(self, message: str, details: Optional[Dict[str, Any]] = None, code: Optional[str] = None):
        super().__init__(message)
        self.message = message
        self.details = details or {}
        if code:
            self.code = code


class UnauthenticatedError(AppError):
    status_code = 401
    code = "UNAUTHENTICATED"


class TokenExpiredError(UnauthenticatedError):
    code = "TOKEN_EXPIRED"


class TokenInvalidError(UnauthenticatedError):
    code = "TOKEN_INVALID"


class PermissionDeniedError(AppError):
    status_code = 403
    code = "FORBIDDEN"


class NotFoundError(AppError):
    status_code = 404
    code = "NOT_FOUND"


class ConflictError(AppError):
    status_code = 409
    code = "CONFLICT"


class SlotTakenError(ConflictError):
    code = "SLOT_TAKEN"


class SlotInvalidError(AppError):
    status_code = 422
    code = "SLOT_INVALID"


class OutsideScheduleError(SlotInvalidError):
    code = "OUTSIDE_SCHEDULE"


class InBreakError(SlotInvalidError):
    code = "IN_BREAK"


class InPastError(SlotInvalidError):
    code = "IN_PAST"


class DailyLimitError(SlotInvalidError):
    code = "DAILY_LIMIT"


class ProfileIncompleteError(AppError):
    status_code = 422
    code = "PROFILE_INCOMPLETE"


class ValidationError(AppError):
    status_code = 422
    code = "VALIDATION_ERROR"


class InsufficientFundsError(AppError):
    status_code = 402
    code = "INSUFFICIENT_FUNDS"


class RateLimitedError(AppError):
    status_code = 429
    code = "RATE_LIMITED"


class FileTooLargeError(AppError):
    status_code = 413
    code = "FILE_TOO_LARGE"


class UnsupportedFileTypeError(AppError):
    status_code = 415
    code = "UNSUPPORTED_FILE_TYPE"


class ExternalServiceError(AppError):
    status_code = 503
    code = "EXTERNAL_SERVICE_UNAVAILABLE"


class AiUnavailableError(ExternalServiceError):
    code = "AI_UNAVAILABLE"
