from enum import Enum


class RoleEnum(str, Enum):
    PATIENT = "PATIENT"
    DOCTOR = "DOCTOR"
    RECEPTIONIST = "RECEPTIONIST"
    NURSE = "NURSE"
    DEPARTMENT_MANAGER = "DEPARTMENT_MANAGER"
    HOSPITAL_ADMIN = "HOSPITAL_ADMIN"
    SYSTEM_ADMIN = "SYSTEM_ADMIN"


class AppointmentStatus(str, Enum):
    BOOKED = "BOOKED"
    CONFIRMED = "CONFIRMED"
    ARRIVED = "ARRIVED"
    WAITING = "WAITING"
    IN_CONSULTATION = "IN_CONSULTATION"
    COMPLETED = "COMPLETED"
    CANCELLED = "CANCELLED"
    NO_SHOW = "NO_SHOW"
    RESCHEDULED = "RESCHEDULED"


ACTIVE_APPOINTMENT_STATUSES = (
    AppointmentStatus.BOOKED,
    AppointmentStatus.CONFIRMED,
    AppointmentStatus.ARRIVED,
    AppointmentStatus.WAITING,
    AppointmentStatus.IN_CONSULTATION,
)
# Statuses that occupy a slot (block double booking)
SLOT_OCCUPYING_STATUSES = ACTIVE_APPOINTMENT_STATUSES + (AppointmentStatus.COMPLETED,)


class BookingSource(str, Enum):
    WEB = "WEB"
    MOBILE = "MOBILE"
    AI = "AI"
    RECEPTION = "RECEPTION"


class QueueEntryStatus(str, Enum):
    # Issued when an appointment is booked online. The ticket number exists
    # immediately, but the patient is not part of the live staff queue until
    # they confirm attendance with the QR pass at reception.
    RESERVED = "RESERVED"
    WAITING = "WAITING"
    CALLED = "CALLED"
    IN_SERVICE = "IN_SERVICE"
    DONE = "DONE"
    SKIPPED = "SKIPPED"


class QueueStatus(str, Enum):
    OPEN = "OPEN"
    CLOSED = "CLOSED"


class EntryType(str, Enum):
    BOOKED = "BOOKED"
    WALK_IN = "WALK_IN"


class DocumentStatus(str, Enum):
    PENDING = "PENDING"
    PROCESSING = "PROCESSING"
    READY = "READY"
    FAILED = "FAILED"


class DocumentType(str, Enum):
    RULES = "RULES"
    INSURANCE = "INSURANCE"
    VISIT_INSTRUCTIONS = "VISIT_INSTRUCTIONS"
    DEPARTMENTS = "DEPARTMENTS"
    REQUIRED_DOCUMENTS = "REQUIRED_DOCUMENTS"
    CANCELLATION_POLICY = "CANCELLATION_POLICY"
    EMERGENCY_POLICY = "EMERGENCY_POLICY"
    OTHER = "OTHER"


class ToolCallStatus(str, Enum):
    PENDING_CONFIRMATION = "PENDING_CONFIRMATION"
    EXECUTED = "EXECUTED"
    REJECTED = "REJECTED"
    FAILED = "FAILED"


class AiMessageType(str, Enum):
    SYSTEM = "system"
    USER = "user"
    ASSISTANT = "assistant"
    TOOL = "tool"


class PredictionType(str, Enum):
    NO_SHOW = "NO_SHOW"
    DEMAND = "DEMAND"
    BOTTLENECK = "BOTTLENECK"


class RecommendationStatus(str, Enum):
    PENDING = "PENDING"
    APPROVED = "APPROVED"
    REJECTED = "REJECTED"
    EXECUTED = "EXECUTED"
    DISMISSED = "DISMISSED"


class N8nEventStatus(str, Enum):
    PENDING = "PENDING"
    SENT = "SENT"
    FAILED = "FAILED"


class TimeOffType(str, Enum):
    VACATION = "VACATION"
    BLOCKED = "BLOCKED"


class NotificationChannel(str, Enum):
    IN_APP = "IN_APP"
    EMAIL = "EMAIL"


class ActionTokenType(str, Enum):
    PASSWORD_RESET = "PASSWORD_RESET"
    EMAIL_VERIFICATION = "EMAIL_VERIFICATION"
    PHONE_VERIFICATION = "PHONE_VERIFICATION"
