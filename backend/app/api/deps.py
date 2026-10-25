"""Shared router dependencies."""
from fastapi import Depends, Request

from app.auth.dependencies import Actor, get_current_actor
from app.core.ratelimit import SlidingWindowLimiter, client_ip
from app.database.session import get_db
from sqlalchemy.orm import Session


def db_session(db: Session = Depends(get_db)) -> Session:
    return db


def actor(current: Actor = Depends(get_current_actor)) -> Actor:
    return current


from app.core.config import get_settings

auth_limiter = SlidingWindowLimiter("auth", 60)
ai_limiter = SlidingWindowLimiter("ai", 60)


def rate_limit_auth(request: Request) -> None:
    settings = get_settings()
    if settings.env == "testing":
        return
    auth_limiter.limit = settings.rate_limit_auth_per_minute
    auth_limiter.check(client_ip(request))


def rate_limit_ai(request: Request, current: Actor = Depends(get_current_actor)) -> None:
    settings = get_settings()
    if settings.env == "testing":
        return
    ai_limiter.limit = settings.rate_limit_ai_per_minute
    ai_limiter.check(str(current.user_id))
