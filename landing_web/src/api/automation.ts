import { apiFetch } from './client';
import type { AutomationEvent, AutomationStatus, Paginated } from '@/types/api';

export interface AutomationEventParams {
  status?: string;
  page?: number;
  page_size?: number;
}

export const automationApi = {
  status(): Promise<AutomationStatus> {
    return apiFetch<AutomationStatus>('/automation/status');
  },

  events(params: AutomationEventParams = {}): Promise<Paginated<AutomationEvent>> {
    return apiFetch<Paginated<AutomationEvent>>('/automation/events', {
      query: { ...params, page_size: params.page_size ?? 25 },
    });
  },

  test(): Promise<{ status: string; message?: string }> {
    return apiFetch<{ status: string; message?: string }>('/automation/test', { method: 'POST' });
  },
};
