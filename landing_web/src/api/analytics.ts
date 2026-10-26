import { apiFetch } from './client';
import type {
  BottleneckReport,
  LoadPoint,
  OverviewKPIs,
  UtilizationRow,
  WaitingTimeRow,
} from '@/types/api';

export interface AnalyticsRange {
  date?: string;
  date_from?: string;
  date_to?: string;
}

export const analyticsApi = {
  overview(params: AnalyticsRange = {}): Promise<OverviewKPIs> {
    return apiFetch<OverviewKPIs>('/analytics/overview', { query: { ...params } });
  },

  hospitalLoad(params: AnalyticsRange & { department_id?: string } = {}): Promise<LoadPoint[]> {
    return apiFetch<LoadPoint[]>('/analytics/hospital-load', { query: { ...params } });
  },

  waitingTime(params: { department_id?: string; days?: number } = {}): Promise<WaitingTimeRow[]> {
    return apiFetch<WaitingTimeRow[]>('/analytics/waiting-time', { query: params });
  },

  utilization(params: { days?: number } = {}): Promise<UtilizationRow[]> {
    return apiFetch<UtilizationRow[]>('/analytics/utilization', { query: params });
  },

  bottlenecks(): Promise<BottleneckReport> {
    return apiFetch<BottleneckReport>('/analytics/bottlenecks');
  },
};
