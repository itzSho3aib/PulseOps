"""Central RBAC registry.

The database `roles`/`permissions`/`role_permissions` tables are seeded FROM this
registry so admins can inspect grants in the UI, but enforcement always reads
this module — never user-supplied or client-modifiable data.
"""
from typing import Dict, Set

from app.models.enums import RoleEnum

# ---- Permission catalogue -------------------------------------------------

PERMISSIONS: Dict[str, str] = {
    # hospitals / platform
    "hospitals:read": "View hospital directory",
    "hospitals:manage": "Create and configure hospitals (platform)",
    "system:manage": "Platform administration and global audit",
    # identity
    "users:read": "View users",
    "users:manage": "Create and manage users and roles",
    # catalog
    "departments:read": "View departments",
    "departments:manage": "Manage departments",
    "clinics:read": "View clinics",
    "clinics:manage": "Manage clinics",
    "doctors:read": "View doctors",
    "doctors:manage": "Manage doctors",
    "schedules:read": "View schedules and availability",
    "schedules:manage": "Manage schedules, breaks and time off",
    # patients / appointments
    "patients:read": "View patient operational information",
    "patients:manage": "Register and manage patient operational records",
    "appointments:read:own": "View own appointments",
    "appointments:read:all": "View all appointments in scope",
    "appointments:create": "Create appointments",
    "appointments:modify": "Modify/cancel appointments on behalf of patients",
    "checkin:perform": "Check patients in",
    "consultations:manage": "Start/complete consultations",
    # queue
    "queue:read": "View queues",
    "queue:manage": "Operate the queue (call, skip, complete)",
    "walkin:create": "Register walk-in patients",
    # AI / RAG
    "ai:use": "Use the AI assistant",
    "ai:audit:read": "Read AI audit logs",
    "documents:manage": "Upload and manage RAG documents",
    "rag:search": "Search hospital knowledge base",
    # analytics / ML
    "analytics:read": "View operational analytics",
    "ml:use": "Use ML predictions and forecasts",
    "ml:train": "Train ML models",
    "recommendations:read": "View operational recommendations",
    "recommendations:review": "Approve/reject recommendations",
    # misc
    "audit:read": "Read audit logs",
    "settings:manage": "Manage hospital settings",
    "automation:manage": "Manage automation and view n8n events",
    "notifications:read:own": "Read own notifications",
}

# ---- Role → permission grants ---------------------------------------------

ROLE_PERMISSIONS: Dict[RoleEnum, Set[str]] = {
    RoleEnum.PATIENT: {
        "hospitals:read", "departments:read", "doctors:read", "schedules:read",
        "appointments:read:own", "appointments:create", "queue:read",
        "ai:use", "notifications:read:own",
    },
    RoleEnum.DOCTOR: {
        "hospitals:read", "departments:read", "doctors:read", "schedules:read",
        "appointments:read:own", "appointments:read:all", "consultations:manage",
        "queue:read", "queue:manage", "patients:read", "analytics:read", "ai:use", "notifications:read:own",
    },
    RoleEnum.RECEPTIONIST: {
        "hospitals:read", "departments:read", "clinics:read", "doctors:read", "schedules:read",
        "patients:read", "patients:manage", "appointments:read:all", "appointments:create",
        "appointments:modify", "checkin:perform", "queue:read", "queue:manage",
        "walkin:create", "ai:use", "notifications:read:own",
    },
    RoleEnum.NURSE: {
        "hospitals:read", "departments:read", "doctors:read",
        "patients:read", "appointments:read:all", "checkin:perform",
        "queue:read", "queue:manage", "ai:use", "notifications:read:own",
    },
    RoleEnum.DEPARTMENT_MANAGER: {
        "hospitals:read", "departments:read", "clinics:read", "doctors:read", "doctors:manage",
        "schedules:read", "schedules:manage", "patients:read", "appointments:read:all",
        "queue:read", "analytics:read", "ml:use", "recommendations:read",
        "recommendations:review", "rag:search", "ai:use", "notifications:read:own",
    },
    RoleEnum.HOSPITAL_ADMIN: {
        "hospitals:read", "users:read", "users:manage", "departments:read", "departments:manage",
        "clinics:read", "clinics:manage", "doctors:read", "doctors:manage",
        "schedules:read", "schedules:manage", "patients:read", "patients:manage",
        "appointments:read:all", "appointments:create", "appointments:modify",
        "checkin:perform", "queue:read", "queue:manage", "walkin:create",
        "ai:use", "ai:audit:read", "documents:manage", "rag:search",
        "analytics:read", "ml:use", "ml:train", "recommendations:read", "recommendations:review",
        "audit:read", "settings:manage", "automation:manage", "notifications:read:own",
    },
    RoleEnum.SYSTEM_ADMIN: {
        "hospitals:read", "hospitals:manage", "system:manage", "users:read", "users:manage",
        "departments:read", "clinics:read", "doctors:read", "schedules:read",
        "patients:read", "appointments:read:all", "queue:read", "ai:audit:read",
        "analytics:read", "audit:read", "automation:manage", "ai:use", "notifications:read:own",
    },
}


def permissions_for_roles(roles) -> Set[str]:
    granted: Set[str] = set()
    for role in roles:
        try:
            granted |= ROLE_PERMISSIONS.get(RoleEnum(role), set())
        except ValueError:
            continue
    return granted
