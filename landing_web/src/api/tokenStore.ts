import type { Tokens, HospitalBrief, Role, User } from '@/types/api';

export const AUTH_STORAGE_KEY = 'pulseops.auth';

/** Everything the app persists across reloads (localStorage key "pulseops.auth"). */
export interface PersistedSession {
  tokens: Tokens;
  user: User | null;
  roles: Role[];
  permissions: string[];
  active_hospital: HospitalBrief | null;
  /** Hospitals the user belongs to (captured at login; used by the switcher / AI picker). */
  hospitals: HospitalBrief[];
  managed_department_id?: string | null;
}

export function loadSession(): PersistedSession | null {
  try {
    const raw = localStorage.getItem(AUTH_STORAGE_KEY);
    if (!raw) return null;
    const parsed = JSON.parse(raw) as PersistedSession;
    if (!parsed?.tokens?.access_token) return null;
    return parsed;
  } catch {
    return null;
  }
}

export function saveSession(session: PersistedSession): void {
  try {
    localStorage.setItem(AUTH_STORAGE_KEY, JSON.stringify(session));
  } catch {
    // storage full / unavailable — ignore
  }
}

export function clearSession(): void {
  try {
    localStorage.removeItem(AUTH_STORAGE_KEY);
  } catch {
    // ignore
  }
}

export function updateTokens(tokens: Tokens): void {
  const current = loadSession();
  if (current) saveSession({ ...current, tokens });
}

export function getAccessToken(): string | null {
  return loadSession()?.tokens.access_token ?? null;
}
