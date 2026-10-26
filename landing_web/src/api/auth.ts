import { apiFetch } from './client';
import type {
  HospitalBrief,
  LoginResponse,
  MeResponse,
  RegisterResponse,
  Role,
  Tokens,
  User,
  VerifyEmailResponse,
} from '@/types/api';

export interface LoginPayload {
  email: string;
  password: string;
  hospital_id?: string | null;
}

export interface RegisterPayload {
  email: string;
  password: string;
  full_name: string;
  phone?: string | null;
  date_of_birth?: string | null;
  gender?: string | null;
}

export const authApi = {
  register(payload: RegisterPayload): Promise<RegisterResponse> {
    return apiFetch<RegisterResponse>('/auth/register', { method: 'POST', body: payload });
  },

  login(payload: LoginPayload): Promise<LoginResponse> {
    return apiFetch<LoginResponse>('/auth/login', { method: 'POST', body: payload });
  },

  refresh(refreshToken: string): Promise<{ tokens: Tokens }> {
    return apiFetch<{ tokens: Tokens }>('/auth/refresh', {
      method: 'POST',
      body: { refresh_token: refreshToken },
    });
  },

  logout(refreshToken: string): Promise<null> {
    return apiFetch<null>('/auth/logout', { method: 'POST', body: { refresh_token: refreshToken } });
  },

  me(): Promise<MeResponse> {
    return apiFetch<MeResponse>('/auth/me');
  },

  switchHospital(hospitalId: string): Promise<{ tokens: Tokens }> {
    return apiFetch<{ tokens: Tokens }>('/auth/switch-hospital', {
      method: 'POST',
      body: { hospital_id: hospitalId },
    });
  },

  passwordForgot(identifier: string): Promise<{
    message: string;
    channel?: 'EMAIL' | 'SMS';
    phone_masked?: string;
    email_masked?: string;
    target?: string;
  }> {
    return apiFetch('/auth/password/forgot', {
      method: 'POST',
      body: { identifier, email: identifier, phone: identifier },
    });
  },

  passwordReset(token: string, newPassword: string, identifier?: string): Promise<{ message: string }> {
    return apiFetch<{ message: string }>('/auth/password/reset', {
      method: 'POST',
      body: { token, new_password: newPassword, identifier, email: identifier },
    });
  },

  verifyEmail(identifier: string, code: string): Promise<VerifyEmailResponse> {
    return apiFetch<VerifyEmailResponse>('/auth/email/verify', {
      method: 'POST',
      body: { identifier, email: identifier, code },
    });
  },

  resendVerification(identifier: string): Promise<{
    message: string;
    email_masked?: string;
  }> {
    return apiFetch('/auth/email/resend', {
      method: 'POST',
      body: { identifier, email: identifier },
    });
  },

  verifyPhone(identifier: string, code: string): Promise<LoginResponse> {
    return apiFetch<LoginResponse>('/auth/phone/verify', {
      method: 'POST',
      body: { identifier, phone: identifier, code },
    });
  },

  resendPhoneVerification(identifier: string): Promise<{
    message: string;
    phone_masked?: string;
  }> {
    return apiFetch('/auth/phone/resend', {
      method: 'POST',
      body: { identifier, phone: identifier },
    });
  },
};

/** Convenience: role label used across the UI. */
export function roleLabel(role: Role): string {
  const labels: Record<Role, string> = {
    PATIENT: 'Patient',
    DOCTOR: 'Doctor',
    RECEPTIONIST: 'Receptionist',
    NURSE: 'Nurse',
    DEPARTMENT_MANAGER: 'Department Manager',
    HOSPITAL_ADMIN: 'Hospital Admin',
    SYSTEM_ADMIN: 'System Admin',
  };
  return labels[role] ?? role;
}

export type { User, HospitalBrief };
