import { apiFetch } from './client';
import type { Schedule, SchedulePayload, ScheduleUpdatePayload } from '@/types/api';

export const schedulesApi = {
  listByDoctor(doctorId: string): Promise<Schedule[]> {
    return apiFetch<Schedule[]>('/schedules', { query: { doctor_id: doctorId } });
  },

  create(payload: SchedulePayload): Promise<Schedule> {
    return apiFetch<Schedule>('/schedules', { method: 'POST', body: payload });
  },

  update(id: string, payload: ScheduleUpdatePayload): Promise<Schedule> {
    return apiFetch<Schedule>(`/schedules/${id}`, { method: 'PUT', body: payload });
  },

  remove(id: string): Promise<null> {
    return apiFetch<null>(`/schedules/${id}`, { method: 'DELETE' });
  },

  addBreak(id: string, payload: { start_time: string; end_time: string; reason?: string | null }): Promise<Schedule> {
    return apiFetch<Schedule>(`/schedules/${id}/breaks`, { method: 'POST', body: payload });
  },

  removeBreak(id: string, breakId: string): Promise<null> {
    return apiFetch<null>(`/schedules/${id}/breaks/${breakId}`, { method: 'DELETE' });
  },
};
