import { apiFetch } from './client';
import type { Paginated, Queue, WalkInPayload } from '@/types/api';

export interface QueueListParams {
  department_id?: string;
  date?: string;
}

export interface QueueEventListParams {
  status?: string;
  page?: number;
}

export const queuesApi = {
  /** Staff: department queues for a date (defaults to today server-side). */
  list(params: QueueListParams = {}): Promise<Queue[]> {
    return apiFetch<Queue[]>('/queues', { query: { ...params } });
  },

  /** Patient: their active queue entry. */
  mine(): Promise<Queue[]> {
    return apiFetch<Queue[]>('/queues/mine');
  },

  walkIn(payload: WalkInPayload): Promise<Queue> {
    return apiFetch<Queue>('/queues/walk-in', { method: 'POST', body: payload });
  },

  callNext(departmentId?: string): Promise<unknown> {
    return apiFetch<unknown>('/queues/call-next', {
      method: 'POST',
      query: departmentId ? { department_id: departmentId } : undefined,
    });
  },

  callEntry(entryId: string): Promise<unknown> {
    return apiFetch<unknown>(`/queue-entries/${entryId}/call`, { method: 'POST' });
  },

  startEntry(entryId: string): Promise<unknown> {
    return apiFetch<unknown>(`/queue-entries/${entryId}/start`, { method: 'POST' });
  },

  completeEntry(entryId: string): Promise<unknown> {
    return apiFetch<unknown>(`/queue-entries/${entryId}/complete`, { method: 'POST' });
  },

  skipEntry(entryId: string): Promise<unknown> {
    return apiFetch<unknown>(`/queue-entries/${entryId}/skip`, { method: 'POST' });
  },
};
