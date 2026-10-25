import asyncio
import logging
from typing import Dict, Optional, Set

from fastapi import WebSocket

logger = logging.getLogger("pulseops.ws")


class ConnectionManager:
    """Tracks websocket clients per hospital and broadcasts operational events.
    Failures are swallowed: live updates are an enhancement, never a dependency."""

    def __init__(self) -> None:
        self._connections: Dict[str, Set[WebSocket]] = {}
        self._user_connections: Dict[str, Set[WebSocket]] = {}
        self._lock = asyncio.Lock()

    async def connect(self, hospital_id: str, websocket: WebSocket) -> None:
        await websocket.accept()
        async with self._lock:
            self._connections.setdefault(hospital_id, set()).add(websocket)

    async def disconnect(self, hospital_id: str, websocket: WebSocket) -> None:
        async with self._lock:
            conns = self._connections.get(hospital_id)
            if conns:
                conns.discard(websocket)
                if not conns:
                    self._connections.pop(hospital_id, None)

    async def connect_user(self, user_id: str, websocket: WebSocket) -> None:
        async with self._lock:
            self._user_connections.setdefault(user_id, set()).add(websocket)

    async def disconnect_user(self, user_id: str, websocket: WebSocket) -> None:
        async with self._lock:
            conns = self._user_connections.get(user_id)
            if conns:
                conns.discard(websocket)
                if not conns:
                    self._user_connections.pop(user_id, None)

    async def send_to_user(self, user_id: str, event_type: str, data: dict) -> None:
        message = {"type": event_type, "data": data}
        async with self._lock:
            targets = list(self._user_connections.get(user_id, []))
        for ws in targets:
            try:
                await ws.send_json(message)
            except Exception:  # noqa: BLE001
                await self.disconnect_user(user_id, ws)

    async def broadcast(self, hospital_id: str, event_type: str, data: dict) -> None:
        message = {"type": event_type, "hospital_id": hospital_id, "data": data}
        async with self._lock:
            targets = list(self._connections.get(hospital_id, []))
        for ws in targets:
            try:
                await ws.send_json(message)
            except Exception:  # noqa: BLE001
                await self.disconnect(hospital_id, ws)

    def client_count(self, hospital_id: Optional[str] = None) -> int:
        if hospital_id:
            return len(self._connections.get(hospital_id, ()))
        return sum(len(v) for v in self._connections.values())


manager = ConnectionManager()
