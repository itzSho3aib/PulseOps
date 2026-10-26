import { apiFetch } from './client';
import type { Paginated, Recommendation, RecommendationStatus } from '@/types/api';

export interface RecommendationListParams {
  status?: RecommendationStatus;
  department_id?: string;
  page?: number;
  page_size?: number;
}

export const recommendationsApi = {
  list(params: RecommendationListParams = {}): Promise<Paginated<Recommendation>> {
    return apiFetch<Paginated<Recommendation>>('/recommendations', {
      query: { ...params, page_size: params.page_size ?? 50 },
    });
  },

  generate(): Promise<{ created: number }> {
    return apiFetch<{ created: number }>('/recommendations/generate', { method: 'POST' });
  },

  approve(id: string, note?: string): Promise<Recommendation> {
    return apiFetch<Recommendation>(`/recommendations/${id}/approve`, { method: 'POST', body: { note } });
  },

  reject(id: string, note?: string): Promise<Recommendation> {
    return apiFetch<Recommendation>(`/recommendations/${id}/reject`, { method: 'POST', body: { note } });
  },
};
