import { apiFetch } from './client';
import type { PlatformSettings, SystemHealth } from '@/types/api';

export const adminApi = {
  health(): Promise<SystemHealth> {
    return apiFetch<SystemHealth>('/admin/health');
  },

  getSettings(): Promise<PlatformSettings> {
    return apiFetch<PlatformSettings>('/admin/settings');
  },

  updateSettings(payload: PlatformSettings): Promise<PlatformSettings> {
    return apiFetch<PlatformSettings>('/admin/settings', { method: 'PUT', body: payload });
  },
};
