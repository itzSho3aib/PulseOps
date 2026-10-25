"""Hospital-local time helpers.

Appointment dates/times are stored as *local wall-clock* values for the
hospital (e.g. 08:00 in Cairo). Anything that compares them with "now" or
decides which day's queue is "today" must use the hospital's timezone, not UTC
— otherwise the queue rolls over at 03:00 Cairo time and check-in windows are
shifted by the UTC offset.
"""
from datetime import date, datetime, time, timezone, tzinfo
from typing import Optional

DEFAULT_TZ = "Africa/Cairo"


def hospital_tz(tz_name: Optional[str] = None) -> tzinfo:
    try:
        from zoneinfo import ZoneInfo

        return ZoneInfo(tz_name or DEFAULT_TZ)
    except Exception:  # noqa: BLE001 — missing tzdata: fall back to server local time
        return datetime.now().astimezone().tzinfo or timezone.utc


def tz_for_hospital(hospital) -> tzinfo:
    return hospital_tz(getattr(hospital, "timezone", None) if hospital is not None else None)


def local_now(hospital=None) -> datetime:
    return datetime.now(tz_for_hospital(hospital))


def local_today(hospital=None) -> date:
    return local_now(hospital).date()


def local_datetime(day: date, at: time, hospital=None) -> datetime:
    """Combine a stored local date + time into an aware datetime."""
    return datetime.combine(day, at, tzinfo=tz_for_hospital(hospital))
