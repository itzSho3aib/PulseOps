import { apiFetch } from './client';
import type { Notification, Paginated } from '@/types/api';

export interface NotificationListParams {
  unread_only?: boolean;
  page?: number;
  page_size?: number;
}

export const notificationsApi = {
  list(params: NotificationListParams = {}): Promise<Paginated<Notification>> {
    return apiFetch<Paginated<Notification>>('/notifications', {
      query: { ...params, page_size: params.page_size ?? 20 },
    });
  },

  markRead(id: string): Promise<null> {
    return apiFetch<null>(`/notifications/${id}/read`, { method: 'POST' });
  },

  markAllRead(): Promise<null> {
    return apiFetch<null>('/notifications/read-all', { method: 'POST' });
  },
};
