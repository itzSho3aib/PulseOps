import { apiFetch } from './client';
import type {
  AvailableSlots,
  Doctor,
  DoctorCreatePayload,
  DoctorUpdatePayload,
  Paginated,
  TimeOff,
  TimeOffPayload,
} from '@/types/api';

export interface DoctorListParams {
  hospital_id: string;
  department_id?: string;
  search?: string;
  page?: number;
  page_size?: number;
}

export const doctorsApi = {
  list(params: DoctorListParams): Promise<Paginated<Doctor>> {
    return apiFetch<Paginated<Doctor>>('/doctors', {
      query: { ...params, page_size: params.page_size ?? 50 },
    });
  },

  get(id: string): Promise<Doctor> {
    return apiFetch<Doctor>(`/doctors/${id}`);
  },

  create(payload: DoctorCreatePayload): Promise<Doctor> {
    return apiFetch<Doctor>('/doctors', { method: 'POST', body: payload });
  },

  update(id: string, payload: DoctorUpdatePayload): Promise<Doctor> {
    return apiFetch<Doctor>(`/doctors/${id}`, { method: 'PUT', body: payload });
  },

  remove(id: string): Promise<null> {
    return apiFetch<null>(`/doctors/${id}`, { method: 'DELETE' });
  },

  availableSlots(doctorId: string, date: string): Promise<AvailableSlots> {
    return apiFetch<AvailableSlots>(`/doctors/${doctorId}/available-slots`, { query: { date } });
  },

  listTimeOff(doctorId: string): Promise<TimeOff[]> {
    return apiFetch<TimeOff[]>(`/doctors/${doctorId}/time-off`);
  },

  createTimeOff(doctorId: string, payload: TimeOffPayload): Promise<TimeOff> {
    return apiFetch<TimeOff>(`/doctors/${doctorId}/time-off`, { method: 'POST', body: payload });
  },
};
