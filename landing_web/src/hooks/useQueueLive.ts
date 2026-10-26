import { useEffect, useRef } from 'react';
import { useQueryClient } from '@tanstack/react-query';
import { getAccessToken, loadSession } from '@/api/tokenStore';
import { API_BASE_URL } from '@/api/client';
import type { WsEvent } from '@/types/api';

export interface UseQueueLiveOptions {
  /** Set false to keep the socket closed (e.g. when logged out). */
  enabled?: boolean;
  /** Extra handler; runs after the built-in cache invalidations. */
  onEvent?: (event: WsEvent) => void;
}

function buildWsUrl(): string | null {
  const token = getAccessToken();
  if (!token) return null;
  const base = API_BASE_URL;
  let url: string;
  if (/^https?:\/\//i.test(base)) {
    url = base.replace(/^http/i, 'ws');
  } else {
    const proto = window.location.protocol === 'https:' ? 'wss:' : 'ws:';
    url = `${proto}//${window.location.host}${base}`;
  }
  const path = url.endsWith('/') ? `${url}ws` : `${url}/ws`;
  return `${path}?token=${encodeURIComponent(token)}`;
}

/**
 * Live WebSocket connection to /api/v1/ws with exponential reconnect backoff.
 * On queue.updated / appointment.updated it invalidates the relevant TanStack Query caches.
 */
export function useQueueLive({ enabled = true, onEvent }: UseQueueLiveOptions = {}): void {
  const queryClient = useQueryClient();
  const onEventRef = useRef(onEvent);
  onEventRef.current = onEvent;
  // Reconnect when the token changes (login / refresh / switch-hospital).
  const token = loadSession()?.tokens.access_token ?? null;

  useEffect(() => {
    if (!enabled || !token) return;

    let ws: WebSocket | null = null;
    let closedByUs = false;
    let attempt = 0;
    let retryTimer: ReturnType<typeof setTimeout> | null = null;

    const invalidate = (event: WsEvent) => {
      if (event.type === 'queue.updated') {
        void queryClient.invalidateQueries({ queryKey: ['queues'] });
      } else if (event.type === 'appointment.updated') {
        void queryClient.invalidateQueries({ queryKey: ['appointments'] });
      } else if (event.type === 'notification.created') {
        void queryClient.invalidateQueries({ queryKey: ['notifications'] });
      }
      onEventRef.current?.(event);
    };

    const connect = () => {
      const url = buildWsUrl();
      if (!url) return;
      try {
        ws = new WebSocket(url);
      } catch {
        scheduleRetry();
        return;
      }

      ws.onopen = () => {
        attempt = 0;
      };

      ws.onmessage = (msg) => {
        try {
          const event = JSON.parse(String(msg.data)) as WsEvent;
          if (event?.type) invalidate(event);
        } catch {
          // ignore malformed frames
        }
      };

      ws.onclose = () => {
        if (!closedByUs) scheduleRetry();
      };

      ws.onerror = () => {
        ws?.close();
      };
    };

    const scheduleRetry = () => {
      if (closedByUs) return;
      attempt += 1;
      const delay = Math.min(1000 * 2 ** Math.min(attempt - 1, 5), 30_000);
      retryTimer = setTimeout(connect, delay);
    };

    connect();

    return () => {
      closedByUs = true;
      if (retryTimer) clearTimeout(retryTimer);
      ws?.close();
      ws = null;
    };
  }, [enabled, token, queryClient]);
}
