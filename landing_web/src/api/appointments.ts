import { apiFetch } from './client';
import type { Appointment, AppointmentCreatePayload, AppointmentListParams, Paginated } from '@/types/api';

export const appointmentsApi = {
  list(params: AppointmentListParams = {}): Promise<Paginated<Appointment>> {
    return apiFetch<Paginated<Appointment>>('/appointments', {
      query: { ...params, page_size: params.page_size ?? 50 },
    });
  },

  get(id: string): Promise<Appointment> {
    return apiFetch<Appointment>(`/appointments/${id}`);
  },

  create(payload: AppointmentCreatePayload): Promise<Appointment> {
    return apiFetch<Appointment>('/appointments', { method: 'POST', body: payload });
  },

  confirm(id: string): Promise<Appointment> {
    return apiFetch<Appointment>(`/appointments/${id}/confirm`, { method: 'POST' });
  },

  cancel(id: string, reason?: string): Promise<Appointment> {
    return apiFetch<Appointment>(`/appointments/${id}/cancel`, { method: 'POST', body: { reason } });
  },

  bulkCancel(payload: { appointment_ids?: string[]; all_mine?: boolean; reason?: string }): Promise<{
    cancelled_count: number;
    failed_count: number;
    cancelled: Appointment[];
    failed: Array<{ appointment_id: string; error: string }>;
  }> {
    return apiFetch('/appointments/bulk-cancel', { method: 'POST', body: payload });
  },

  reschedule(id: string, date: string, startTime: string): Promise<Appointment> {
    return apiFetch<Appointment>(`/appointments/${id}/reschedule`, {
      method: 'POST',
      body: { date, start_time: startTime },
    });
  },

  checkIn(id: string, force = false): Promise<Appointment> {
    return apiFetch<Appointment>(`/appointments/${id}/check-in`, { method: 'POST', body: { force } });
  },

  noShow(id: string): Promise<Appointment> {
    return apiFetch<Appointment>(`/appointments/${id}/no-show`, { method: 'POST' });
  },

  start(id: string): Promise<Appointment> {
    return apiFetch<Appointment>(`/appointments/${id}/start`, { method: 'POST' });
  },

  complete(id: string): Promise<Appointment> {
    return apiFetch<Appointment>(`/appointments/${id}/complete`, { method: 'POST' });
  },
};
