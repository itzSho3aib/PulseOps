import { apiFetch } from './client';
import type { Clinic, ClinicPayload, Paginated } from '@/types/api';

export interface ClinicListParams {
  hospital_id: string;
  department_id?: string;
}

export interface ClinicUpdatePayload {
  name?: string;
  room_number?: string | null;
  capacity?: number | null;
  is_active?: boolean;
}

export const clinicsApi = {
  list(params: ClinicListParams): Promise<Clinic[]> {
    return apiFetch<Clinic[]>('/clinics', { query: { ...params } });
  },

  get(id: string): Promise<Clinic> {
    return apiFetch<Clinic>(`/clinics/${id}`);
  },

  create(payload: ClinicPayload): Promise<Clinic> {
    return apiFetch<Clinic>('/clinics', { method: 'POST', body: payload });
  },

  update(id: string, payload: ClinicUpdatePayload): Promise<Clinic> {
    return apiFetch<Clinic>(`/clinics/${id}`, { method: 'PUT', body: payload });
  },

  remove(id: string): Promise<null> {
    return apiFetch<null>(`/clinics/${id}`, { method: 'DELETE' });
  },
};

export type { Paginated };
