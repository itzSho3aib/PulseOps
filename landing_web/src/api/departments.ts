import { apiFetch } from './client';
import type { Department, DepartmentPayload, Paginated } from '@/types/api';

export interface DepartmentUpdatePayload {
  name?: string;
  description?: string | null;
  location?: string | null;
  is_active?: boolean;
}

export const departmentsApi = {
  list(hospitalId: string): Promise<Department[]> {
    return apiFetch<Department[]>('/departments', { query: { hospital_id: hospitalId } });
  },

  get(id: string): Promise<Department> {
    return apiFetch<Department>(`/departments/${id}`);
  },

  create(payload: DepartmentPayload): Promise<Department> {
    return apiFetch<Department>('/departments', { method: 'POST', body: payload });
  },

  update(id: string, payload: DepartmentUpdatePayload): Promise<Department> {
    return apiFetch<Department>(`/departments/${id}`, { method: 'PUT', body: payload });
  },

  remove(id: string): Promise<null> {
    return apiFetch<null>(`/departments/${id}`, { method: 'DELETE' });
  },
};
