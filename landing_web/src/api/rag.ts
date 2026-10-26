import { apiFetch } from './client';
import type { DocumentType, Paginated, RagDocument, RagSearchResponse } from '@/types/api';

export interface RagListParams {
  status?: string;
}

export const ragApi = {
  upload(file: File, documentType: DocumentType, version?: number): Promise<RagDocument> {
    const form = new FormData();
    form.append('file', file);
    form.append('document_type', documentType);
    if (version !== undefined && !Number.isNaN(version)) form.append('version', String(version));
    return apiFetch<RagDocument>('/rag/documents', { method: 'POST', formData: form });
  },

  list(params: RagListParams = {}): Promise<Paginated<RagDocument>> {
    return apiFetch<Paginated<RagDocument>>('/rag/documents', {
      query: { ...params, page_size: 50 },
    });
  },

  remove(id: string): Promise<null> {
    return apiFetch<null>(`/rag/documents/${id}`, { method: 'DELETE' });
  },

  search(query: string, k = 4): Promise<RagSearchResponse> {
    return apiFetch<RagSearchResponse>('/rag/search', { method: 'POST', body: { query, k } });
  },
};
