import { apiFetch } from './client';
import type { Paginated, StaffCreatePayload, StaffUpdatePayload, StaffUser } from '@/types/api';

export interface UserListParams {
  search?: string;
  role?: string;
  page?: number;
  page_size?: number;
}

export const usersApi = {
  list(params: UserListParams = {}): Promise<Paginated<StaffUser>> {
    return apiFetch<Paginated<StaffUser>>('/users', { query: { ...params, page_size: params.page_size ?? 20 } });
  },

  get(id: string): Promise<StaffUser> {
    return apiFetch<StaffUser>(`/users/${id}`);
  },

  create(payload: StaffCreatePayload): Promise<StaffUser> {
    return apiFetch<StaffUser>('/users', { method: 'POST', body: payload });
  },

  update(id: string, payload: StaffUpdatePayload): Promise<StaffUser> {
    return apiFetch<StaffUser>(`/users/${id}`, { method: 'PUT', body: payload });
  },

  remove(id: string): Promise<null> {
    return apiFetch<null>(`/users/${id}`, { method: 'DELETE' });
  },
};
