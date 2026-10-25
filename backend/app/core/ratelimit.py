import threading
import time
from collections import defaultdict, deque
from typing import Deque, Dict, Tuple

from fastapi import Request

from app.core.exceptions import RateLimitedError

_lock = threading.Lock()
_buckets: Dict[Tuple[str, str], Deque[float]] = defaultdict(deque)


class SlidingWindowLimiter:
    """In-process sliding window rate limiter. For multi-instance deployments
    back this with Redis; the interface stays the same."""

    def __init__(self, name: str, limit_per_minute: int):
        self.name = name
        self.limit = limit_per_minute

    def check(self, key: str) -> None:
        now = time.monotonic()
        bucket_key = (self.name, key)
        with _lock:
            bucket = _buckets[bucket_key]
            while bucket and now - bucket[0] > 60:
                bucket.popleft()
            if len(bucket) >= self.limit:
                raise RateLimitedError(
                    "Too many requests. Please wait a moment and try again.",
                    details={"retry_after_seconds": 30},
                )
            bucket.append(now)


def client_ip(request: Request) -> str:
    forwarded = request.headers.get("x-forwarded-for")
    if forwarded:
        return forwarded.split(",")[0].strip()
    return request.client.host if request.client else "unknown"
