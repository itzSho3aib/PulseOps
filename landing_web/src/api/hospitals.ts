import { apiFetch } from './client';
import type { Hospital, HospitalCreatePayload, HospitalUpdatePayload, Paginated } from '@/types/api';

export interface HospitalListParams {
  search?: string;
  city?: string;
  page?: number;
  page_size?: number;
}

export const hospitalsApi = {
  list(params: HospitalListParams = {}): Promise<Paginated<Hospital>> {
    return apiFetch<Paginated<Hospital>>('/hospitals', { query: { ...params, page_size: params.page_size ?? 50 } });
  },

  get(id: string): Promise<Hospital> {
    return apiFetch<Hospital>(`/hospitals/${id}`);
  },

  create(payload: HospitalCreatePayload): Promise<Hospital> {
    return apiFetch<Hospital>('/hospitals', { method: 'POST', body: payload });
  },

  update(id: string, payload: HospitalUpdatePayload): Promise<Hospital> {
    return apiFetch<Hospital>(`/hospitals/${id}`, { method: 'PUT', body: payload });
  },

  remove(id: string): Promise<null> {
    return apiFetch<null>(`/hospitals/${id}`, { method: 'DELETE' });
  },
};
