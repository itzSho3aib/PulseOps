import { apiFetch } from './client';
import type { DemandForecast, ModelStatus, NoShowPrediction } from '@/types/api';

export const mlApi = {
  predictNoShow(appointmentId: string): Promise<NoShowPrediction> {
    return apiFetch<NoShowPrediction>(`/ml/no-show/${appointmentId}`, { method: 'POST' });
  },

  demand(params: { days?: number; department_id?: string } = {}): Promise<DemandForecast> {
    return apiFetch<DemandForecast>('/ml/demand', { query: params });
  },

  train(model: 'no_show'): Promise<{ status: string; metrics?: Record<string, number> }> {
    return apiFetch<{ status: string; metrics?: Record<string, number> }>('/ml/train', {
      method: 'POST',
      body: { model },
    });
  },

  models(): Promise<ModelStatus[]> {
    return apiFetch<ModelStatus[]>('/ml/models');
  },
};
