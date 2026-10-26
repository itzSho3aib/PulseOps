import { apiFetch } from './client';
import type { AiAuditLog, AiAuditQuery, AuditLog, AuditQuery, Paginated } from '@/types/api';

export const auditApi = {
  logs(params: AuditQuery = {}): Promise<Paginated<AuditLog>> {
    return apiFetch<Paginated<AuditLog>>('/audit/logs', {
      query: { ...params, page_size: params.page_size ?? 25 },
    });
  },

  aiLogs(params: AiAuditQuery = {}): Promise<Paginated<AiAuditLog>> {
    return apiFetch<Paginated<AiAuditLog>>('/audit/ai', {
      query: { ...params, page_size: params.page_size ?? 25 },
    });
  },
};
