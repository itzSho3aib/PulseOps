import pytest

from app.models.enums import RoleEnum
from app.permissions.registry import PERMISSIONS, ROLE_PERMISSIONS, permissions_for_roles


class TestRegistryConsistency:
    def test_all_granted_permissions_exist_in_catalogue(self):
        for role, perms in ROLE_PERMISSIONS.items():
            unknown = perms - set(PERMISSIONS)
            assert not unknown, f"{role} grants unknown permissions: {unknown}"

    def test_every_role_has_permissions(self):
        for role in RoleEnum:
            assert ROLE_PERMISSIONS.get(role), f"{role} has no permissions"

    def test_no_role_is_empty_of_read_permissions(self):
        for role, perms in ROLE_PERMISSIONS.items():
            assert any(p.endswith(":read") or ":read" in p or p == "ai:use" for p in perms), role


class TestSensitivity:
    """Security invariants: untrusted roles must never hold dangerous permissions."""

    DANGEROUS = {"users:manage", "hospitals:manage", "system:manage", "documents:manage",
                 "ml:train", "settings:manage", "automation:manage"}

    def test_patient_cannot_get_dangerous_permissions(self):
        patient = permissions_for_roles([RoleEnum.PATIENT])
        assert not patient & self.DANGEROUS

    def test_nurse_cannot_get_dangerous_permissions(self):
        nurse = permissions_for_roles([RoleEnum.NURSE])
        assert not nurse & self.DANGEROUS

    def test_receptionist_cannot_get_dangerous_permissions(self):
        reception = permissions_for_roles([RoleEnum.RECEPTIONIST])
        assert not reception & self.DANGEROUS

    def test_doctor_cannot_manage_users(self):
        doctor = permissions_for_roles([RoleEnum.DOCTOR])
        assert "users:manage" not in doctor

    def test_only_system_admin_manages_hospitals(self):
        for role in RoleEnum:
            if role != RoleEnum.SYSTEM_ADMIN:
                assert "hospitals:manage" not in permissions_for_roles([role])

    def test_patient_cannot_read_all_appointments(self):
        assert "appointments:read:all" not in permissions_for_roles([RoleEnum.PATIENT])

    def test_patient_cannot_use_queue_manage(self):
        assert "queue:manage" not in permissions_for_roles([RoleEnum.PATIENT])

    def test_unknown_role_returns_empty(self):
        assert permissions_for_roles(["NOT_A_ROLE"]) == set()

    def test_role_combination_accumulates(self):
        combined = permissions_for_roles([RoleEnum.PATIENT, RoleEnum.RECEPTIONIST])
        assert "ai:use" in combined
        assert "walkin:create" in combined
