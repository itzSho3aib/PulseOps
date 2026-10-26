import { apiFetch, buildUrl } from './client';
import { getAccessToken } from './tokenStore';
import type { ActionConfirmResponse, ChatMessage, ChatResponse, Conversation, Paginated } from '@/types/api';

export interface ChatPageContext {
  path?: string;
  role?: string;
  department?: string;
}

export interface ChatStreamHandlers {
  /** Progressive answer tokens (final model round only). */
  onDelta?: (text: string) => void;
  /** Tool activity: (tool_name, 'start' | 'end', final_status?). */
  onStatus?: (toolName: string, phase: 'start' | 'end', status?: string) => void;
  signal?: AbortSignal;
  pageContext?: ChatPageContext;
}

/**
 * Streaming chat over Server-Sent Events. Resolves with the authoritative
 * final payload (same shape as POST /ai/chat) once the `done` event arrives.
 */
async function chatStream(conversationId: string, message: string, handlers: ChatStreamHandlers = {}): Promise<ChatResponse> {
  const headers: Record<string, string> = { 'Content-Type': 'application/json' };
  const token = getAccessToken();
  if (token) headers.Authorization = `Bearer ${token}`;

  const res = await fetch(buildUrl('/ai/chat/stream'), {
    method: 'POST',
    headers,
    body: JSON.stringify({
      conversation_id: conversationId,
      message,
      page_context: handlers.pageContext,
    }),
    signal: handlers.signal,
  });

  if (!res.ok || !res.body) {
    // Surface the standard envelope error so callers see the real message.
    let code = 'UNKNOWN';
    let msg = res.statusText || 'Request failed';
    try {
      const json = await res.json();
      if (json?.error) {
        code = json.error.code || code;
        msg = json.error.message || msg;
      }
    } catch {
      // non-JSON body
    }
    const err = new Error(msg) as Error & { code?: string; status?: number };
    err.code = code;
    err.status = res.status;
    throw err;
  }

  const reader = res.body.getReader();
  const decoder = new TextDecoder();
  let buffer = '';
  let finalPayload: ChatResponse | null = null;
  let streamError: string | null = null;

  const handleEvent = (event: string, raw: string) => {
    if (!raw) return;
    let data: unknown;
    try {
      data = JSON.parse(raw);
    } catch {
      return;
    }
    if (event === 'delta' && data && typeof (data as { text?: unknown }).text === 'string') {
      handlers.onDelta?.((data as { text: string }).text);
    } else if (event === 'status' && data && typeof data === 'object') {
      const d = data as { tool_name?: string; phase?: 'start' | 'end'; status?: string };
      if (d.tool_name && d.phase) handlers.onStatus?.(d.tool_name, d.phase, d.status);
    } else if (event === 'done') {
      finalPayload = data as ChatResponse;
    } else if (event === 'error' && data && typeof (data as { message?: unknown }).message === 'string') {
      streamError = (data as { message: string }).message;
    }
  };

  // Parse the SSE byte stream: events separated by blank lines.
  while (true) {
    const { done, value } = await reader.read();
    if (done) break;
    buffer += decoder.decode(value, { stream: true });
    let sep: number;
    while ((sep = buffer.indexOf('\n\n')) !== -1) {
      const block = buffer.slice(0, sep);
      buffer = buffer.slice(sep + 2);
      let event = 'message';
      const dataLines: string[] = [];
      for (const line of block.split('\n')) {
        if (line.startsWith('event:')) event = line.slice(6).trim();
        else if (line.startsWith('data:')) dataLines.push(line.slice(5).trimStart());
      }
      handleEvent(event, dataLines.join('\n'));
    }
  }

  if (streamError) throw new Error(streamError);
  if (!finalPayload) throw new Error('The assistant response ended unexpectedly. Please try again.');
  return finalPayload;
}

export const aiApi = {
  createConversation(hospitalId?: string | null): Promise<Conversation> {
    return apiFetch<Conversation>('/ai/conversations', {
      method: 'POST',
      body: hospitalId ? { hospital_id: hospitalId } : {},
    });
  },

  listConversations(): Promise<Conversation[]> {
    return apiFetch<Conversation[] | Paginated<Conversation>>('/ai/conversations', { query: { page_size: 50 } }).then(
      (res) => (Array.isArray(res) ? res : res?.items ?? [])
    );
  },

  getMessages(conversationId: string): Promise<ChatMessage[]> {
    return apiFetch<ChatMessage[] | Paginated<ChatMessage>>(`/ai/conversations/${conversationId}/messages`, {
      query: { page_size: 100 },
    }).then((res) => (Array.isArray(res) ? res : res?.items ?? []));
  },

  chat(conversationId: string, message: string): Promise<ChatResponse> {
    return apiFetch<ChatResponse>('/ai/chat', {
      method: 'POST',
      body: { conversation_id: conversationId, message },
    });
  },

  chatStream,

  confirmAction(actionId: string): Promise<ActionConfirmResponse> {
    return apiFetch<ActionConfirmResponse>(`/ai/actions/${actionId}/confirm`, { method: 'POST' });
  },

  cancelAction(actionId: string): Promise<null> {
    return apiFetch<null>(`/ai/actions/${actionId}/cancel`, { method: 'POST' });
  },

  deleteConversation(conversationId: string): Promise<{ deleted: boolean; conversation_id: string }> {
    return apiFetch<{ deleted: boolean; conversation_id: string }>(`/ai/conversations/${conversationId}`, {
      method: 'DELETE',
    });
  },

  deleteAllConversations(): Promise<{ deleted: boolean; count: number }> {
    return apiFetch<{ deleted: boolean; count: number }>('/ai/conversations', {
      method: 'DELETE',
    });
  },
};
