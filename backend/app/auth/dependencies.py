import uuid
from dataclasses import dataclass, field
from typing import Optional, Set

from fastapi import Depends, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from app.core.exceptions import PermissionDeniedError, UnauthenticatedError
from app.core.security import decode_token
from app.database.session import get_db
from app.models.identity import User
from app.models.enums import RoleEnum
from app.permissions.registry import permissions_for_roles

_bearer = HTTPBearer(auto_error=False)


@dataclass
class Actor:
    """The authenticated context. Hospital scope is derived here from the token +
    membership tables — NEVER from request bodies or query parameters (patients'
        browsing context excepted, and it is validated separately)."""

    user_id: uuid.UUID
    email: str
    hospital_id: Optional[uuid.UUID]
    global_roles: Set[str] = field(default_factory=set)
    hospital_role: Optional[str] = None
    permissions: Set[str] = field(default_factory=set)
    is_system_admin: bool = False
    managed_department_id: Optional[uuid.UUID] = None

    def has(self, permission: str) -> bool:
        return permission in self.permissions

    @property
    def roles(self) -> Set[str]:
        roles = set(self.global_roles)
        if self.hospital_role:
            roles.add(self.hospital_role)
        return roles

    def require(self, *perms: str) -> None:
        missing = [p for p in perms if p not in self.permissions]
        if missing:
            raise PermissionDeniedError(
                "You do not have permission to perform this action.",
                details={"missing_permissions": missing},
            )

    def require_hospital(self) -> uuid.UUID:
        if not self.hospital_id:
            raise PermissionDeniedError("This action requires an active hospital context.")
        return self.hospital_id


def _build_actor(user: User, hospital_id: Optional[uuid.UUID]) -> Actor:
    global_roles = set(user.global_role_names)
    hospital_role = None
    managed_department_id = None
    if hospital_id is not None:
        for membership in user.hospital_memberships:
            if membership.hospital_id == hospital_id:
                hospital_role = membership.role_name
                if membership.role_name == RoleEnum.DEPARTMENT_MANAGER.value and membership.department_id:
                    managed_department_id = membership.department_id
                break

    effective_roles = set(global_roles)
    if hospital_role:
        effective_roles.add(hospital_role)
    permissions = permissions_for_roles(effective_roles)

    return Actor(
        user_id=user.id,
        email=user.email,
        hospital_id=hospital_id,
        global_roles=global_roles,
        hospital_role=hospital_role,
        permissions=permissions,
        is_system_admin=user.is_system_admin or RoleEnum.SYSTEM_ADMIN in effective_roles,
        managed_department_id=managed_department_id,
    )


def get_current_actor(
    request: Request,
    credentials: HTTPAuthorizationCredentials = Depends(_bearer),
    db: Session = Depends(get_db),
) -> Actor:
    if credentials is None:
        raise UnauthenticatedError("Authentication required.")
    payload = decode_token(credentials.credentials, expected_type="access")
    user = db.get(User, uuid.UUID(payload["sub"]))
    if user is None or not user.is_active or user.deleted_at is not None:
        raise UnauthenticatedError("Account not found or inactive.")

    hospital_id = payload.get("hospital_id")
    hospital_id = uuid.UUID(hospital_id) if hospital_id else None
    if hospital_id is not None and not user.is_system_admin:
        if not any(m.hospital_id == hospital_id for m in user.hospital_memberships):
            raise UnauthenticatedError("Hospital context is no longer valid for this account.")

    request.state.actor = _build_actor(user, hospital_id)
    return request.state.actor


def require_permissions(*perms: str):
    def checker(actor: Actor = Depends(get_current_actor)) -> Actor:
        actor.require(*perms)
        return actor
    return checker


def require_roles(*roles: str):
    def checker(actor: Actor = Depends(get_current_actor)) -> Actor:
        if actor.is_system_admin and RoleEnum.SYSTEM_ADMIN.value in roles:
            return actor
        if not actor.roles.intersection(roles):
            raise PermissionDeniedError("Your role cannot perform this action.")
        return actor
    return checker
