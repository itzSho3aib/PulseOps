import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useRef,
  useState,
  type ReactNode,
} from 'react';
import { authApi } from '@/api/auth';
import { persistTokens } from '@/api/client';
import { clearSession, loadSession, saveSession } from '@/api/tokenStore';
import type { HospitalBrief, LoginResponse, MeResponse, RegisterResponse, Role, User, VerifyEmailResponse } from '@/types/api';

export interface AuthState {
  user: User | null;
  roles: Role[];
  permissions: string[];
  activeHospital: HospitalBrief | null;
  /** Hospitals the account belongs to (staff switcher / patient AI picker). */
  hospitals: HospitalBrief[];
  doctorProfileId: string | null;
  patientProfileId: string | null;
  managedDepartmentId: string | null;
}

export interface AuthContextValue extends AuthState {
  status: 'loading' | 'authenticated' | 'unauthenticated';
  login(email: string, password: string, hospitalId?: string | null): Promise<LoginResponse>;
  register(payload: Parameters<typeof authApi.register>[0]): Promise<RegisterResponse>;
  verifyEmail(email: string, code: string): Promise<VerifyEmailResponse>;
  verifyPhone(identifier: string, code: string): Promise<LoginResponse>;
  logout(): Promise<void>;
  switchHospital(hospitalId: string): Promise<void>;
  refreshSession(): Promise<void>;
  hasRole(...roles: Role[]): boolean;
  hasPermission(permission: string): boolean;
}

const AuthContext = createContext<AuthContextValue | null>(null);

function applyMe(me: MeResponse): AuthState {
  return {
    user: me.user,
    roles: me.roles ?? [],
    permissions: me.permissions ?? [],
    activeHospital: me.active_hospital ?? null,
    hospitals: me.hospitals ?? [],
    doctorProfileId: me.doctor_profile?.id ?? null,
    patientProfileId: me.patient_profile?.id ?? null,
    managedDepartmentId: me.managed_department_id ?? null,
  };
}

export function AuthProvider({ children }: { children: ReactNode }) {
  const [state, setState] = useState<AuthState>({
    user: null,
    roles: [],
    permissions: [],
    activeHospital: null,
    hospitals: [],
    doctorProfileId: null,
    patientProfileId: null,
    managedDepartmentId: null,
  });
  const [status, setStatus] = useState<AuthContextValue['status']>('loading');
  const bootstrapped = useRef(false);

  // Bootstrap: restore session from localStorage, then re-validate with /auth/me.
  useEffect(() => {
    if (bootstrapped.current) return;
    bootstrapped.current = true;
    const persisted = loadSession();
    if (!persisted) {
      setStatus('unauthenticated');
      return;
    }
    setState({
      user: persisted.user,
      roles: persisted.roles ?? [],
      permissions: persisted.permissions ?? [],
      activeHospital: persisted.active_hospital ?? null,
      hospitals: persisted.hospitals ?? [],
      doctorProfileId: null,
      patientProfileId: null,
      managedDepartmentId: persisted.managed_department_id ?? null,
    });
    authApi
      .me()
      .then((me) => {
        setState((prev) => ({ ...applyMe(me), hospitals: me.hospitals?.length ? me.hospitals : prev.hospitals }));
        const current = loadSession();
        if (current) {
          saveSession({
            ...current,
            permissions: me.permissions ?? [],
            managed_department_id: me.managed_department_id ?? null,
          });
        }
        setStatus('authenticated');
      })
      .catch(() => {
        clearSession();
        setState({
          user: null,
          roles: [],
          permissions: [],
          activeHospital: null,
          hospitals: [],
          doctorProfileId: null,
          patientProfileId: null,
          managedDepartmentId: null,
        });
        setStatus('unauthenticated');
      });
  }, []);

  const persistFromLogin = useCallback((login: LoginResponse) => {
    saveSession({
      tokens: login.tokens,
      user: login.user,
      roles: login.roles ?? [],
      permissions: [],
      active_hospital: login.active_hospital ?? null,
      hospitals: login.hospitals ?? [],
      managed_department_id: login.managed_department_id ?? null,
    });
  }, []);

  const login = useCallback(
    async (email: string, password: string, hospitalId?: string | null) => {
      const res = await authApi.login({ email, password, hospital_id: hospitalId ?? undefined });
      persistFromLogin(res);
      const me = await authApi.me().catch(() => null);
      if (me) {
        setState({ ...applyMe(me), hospitals: me.hospitals?.length ? me.hospitals : res.hospitals ?? [] });
        const current = loadSession();
        if (current) {
          saveSession({
            ...current,
            permissions: me.permissions ?? [],
            managed_department_id: me.managed_department_id ?? null,
          });
        }
      } else {
        setState({
          user: res.user,
          roles: res.roles ?? [],
          permissions: [],
          activeHospital: res.active_hospital ?? null,
          hospitals: res.hospitals ?? [],
          doctorProfileId: null,
          patientProfileId: null,
          managedDepartmentId: res.managed_department_id ?? null,
        });
      }
      setStatus('authenticated');
      return res;
    },
    [persistFromLogin],
  );

  const register = useCallback(
    async (payload: Parameters<typeof authApi.register>[0]) => {
      const res = await authApi.register(payload);
      if (!res.requires_verification) {
        saveSession({
          tokens: res.tokens,
          user: res.user,
          roles: ['PATIENT'],
          permissions: [],
          active_hospital: null,
          hospitals: [],
        });
        const me = await authApi.me().catch(() => null);
        if (me) setState({ ...applyMe(me), hospitals: [] });
        else
          setState({
            user: res.user,
            roles: ['PATIENT'],
            permissions: [],
            activeHospital: null,
            hospitals: [],
            doctorProfileId: null,
            patientProfileId: null,
            managedDepartmentId: null,
          });
        setStatus('authenticated');
      }
      return res;
    },
    [],
  );

  const verifyEmail = useCallback(
    async (email: string, code: string) => {
      const res = await authApi.verifyEmail(email, code);
      if (!res.phone_verification_required && res.tokens && res.user) {
        persistFromLogin(res as LoginResponse);
        const me = await authApi.me().catch(() => null);
        if (me) {
          setState({ ...applyMe(me), hospitals: me.hospitals?.length ? me.hospitals : res.hospitals ?? [] });
        } else {
          setState({
            user: res.user,
            roles: res.roles ?? [],
            permissions: [],
            activeHospital: res.active_hospital ?? null,
            hospitals: res.hospitals ?? [],
            doctorProfileId: null,
            patientProfileId: null,
            managedDepartmentId: null,
          });
        }
        setStatus('authenticated');
      }
      return res;
    },
    [persistFromLogin],
  );

  const verifyPhone = useCallback(
    async (identifier: string, code: string) => {
      const res = await authApi.verifyPhone(identifier, code);
      persistFromLogin(res);
      const me = await authApi.me().catch(() => null);
      if (me) {
        setState({ ...applyMe(me), hospitals: me.hospitals?.length ? me.hospitals : res.hospitals ?? [] });
      } else {
        setState({
          user: res.user,
          roles: res.roles ?? [],
          permissions: [],
          activeHospital: res.active_hospital ?? null,
          hospitals: res.hospitals ?? [],
          doctorProfileId: null,
          patientProfileId: null,
          managedDepartmentId: res.managed_department_id ?? null,
        });
      }
      setStatus('authenticated');
      return res;
    },
    [persistFromLogin],
  );

  const logout = useCallback(async () => {
    const persisted = loadSession();
    if (persisted?.tokens?.refresh_token) {
      authApi.logout(persisted.tokens.refresh_token).catch(() => undefined);
    }
    clearSession();
    setState({
      user: null,
      roles: [],
      permissions: [],
      activeHospital: null,
      hospitals: [],
      doctorProfileId: null,
      patientProfileId: null,
      managedDepartmentId: null,
    });
    setStatus('unauthenticated');
  }, []);

  const switchHospital = useCallback(async (hospitalId: string) => {
    const res = await authApi.switchHospital(hospitalId);
    persistTokens(res.tokens);
    const me = await authApi.me();
    setState((prev) => ({ ...applyMe(me), hospitals: me.hospitals?.length ? me.hospitals : prev.hospitals }));
    setStatus('authenticated');
  }, []);

  const refreshSession = useCallback(async () => {
    const me = await authApi.me();
    setState((prev) => ({ ...applyMe(me), hospitals: me.hospitals?.length ? me.hospitals : prev.hospitals }));
    setStatus('authenticated');
  }, []);

  const hasRole = useCallback((...roles: Role[]) => roles.some((r) => state.roles.includes(r)), [state.roles]);
  const hasPermission = useCallback((permission: string) => state.permissions.includes(permission), [state.permissions]);

  const value = useMemo<AuthContextValue>(
    () => ({
      ...state,
      status,
      login,
      register,
      verifyEmail,
      verifyPhone,
      logout,
      switchHospital,
      refreshSession,
      hasRole,
      hasPermission,
    }),
    [state, status, login, register, verifyEmail, verifyPhone, logout, switchHospital, refreshSession, hasRole, hasPermission],
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth(): AuthContextValue {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used within <AuthProvider>');
  return ctx;
}

/** Primary role for display purposes. */
export function primaryRole(roles: Role[]): Role | undefined {
  const order: Role[] = [
    'SYSTEM_ADMIN',
    'HOSPITAL_ADMIN',
    'DEPARTMENT_MANAGER',
    'DOCTOR',
    'RECEPTIONIST',
    'NURSE',
    'PATIENT',
  ];
  for (const r of order) if (roles.includes(r)) return r;
  return roles[0];
}
