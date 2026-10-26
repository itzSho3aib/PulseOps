import { clearSession, getAccessToken, loadSession, saveSession, updateTokens } from './tokenStore';
import type { Tokens } from '@/types/api';

export function getApiBaseUrl(): string {
  if (typeof window !== 'undefined') {
    const custom = localStorage.getItem('pulseops.api_base_url');
    if (custom && custom.trim()) return custom.trim();

    // Check if running inside Capacitor native container or Android webview
    const isNativeApp =
      Boolean((window as unknown as { Capacitor?: { isNativePlatform?: () => boolean } }).Capacitor?.isNativePlatform?.()) ||
      window.location.protocol === 'file:' ||
      (window.location.hostname === 'localhost' && window.location.port === '');

    if (isNativeApp) {
      // Default to Cloudflare tunnel so it works immediately across 4G/5G mobile data and any Wi-Fi
      return 'https://invisible-repair-browsers-open.trycloudflare.com/api/v1';
    }
  }
  return import.meta.env.VITE_API_BASE_URL || '/api/v1';
}

export function setCustomApiBaseUrl(url: string | null): void {
  if (!url || !url.trim()) {
    localStorage.removeItem('pulseops.api_base_url');
  } else {
    localStorage.setItem('pulseops.api_base_url', url.trim());
  }
}

export const API_BASE_URL: string = getApiBaseUrl();

/** Machine-readable API error parsed from the error envelope. */
export class ApiError extends Error {
  code: string;
  details?: unknown;
  status: number;

  constructor(code: string, message: string, status: number, details?: unknown) {
    super(message);
    this.name = 'ApiError';
    this.code = code || 'UNKNOWN';
    this.details = details;
    this.status = status;
  }
}

type QueryParams = Record<string, string | number | boolean | null | undefined | Array<string | number>>;

export interface RequestOptions {
  method?: 'GET' | 'POST' | 'PUT' | 'PATCH' | 'DELETE';
  query?: QueryParams;
  body?: unknown;
  /** Raw FormData (multipart uploads) — sent without a Content-Type so the browser sets the boundary. */
  formData?: FormData;
  signal?: AbortSignal;
  /** Internal: prevents recursive refresh attempts. */
  _isRetry?: boolean;
}

function buildQuery(query?: QueryParams): string {
  if (!query) return '';
  const search = new URLSearchParams();
  for (const [key, value] of Object.entries(query)) {
    if (value === undefined || value === null || value === '') continue;
    if (Array.isArray(value)) {
      for (const v of value) search.append(key, String(v));
    } else {
      search.append(key, String(value));
    }
  }
  const qs = search.toString();
  return qs ? `?${qs}` : '';
}

export function buildUrl(path: string, query?: QueryParams): string {
  const currentBase = getApiBaseUrl();
  const base = path.startsWith('http') ? path : `${currentBase}${path.startsWith('/') ? path : `/${path}`}`;
  return `${base}${buildQuery(query)}`;
}

interface Envelope<T> {
  success: boolean;
  data?: T;
  error?: { code: string; message: string; details?: unknown };
}

export function redirectToLogin(): void {
  clearSession();
  if (!window.location.pathname.startsWith('/login')) {
    window.location.assign('/login');
  }
}

let refreshInFlight: Promise<boolean> | null = null;

/** One silent refresh; resolves true when new tokens were stored. */
async function tryRefresh(): Promise<boolean> {
  if (refreshInFlight) return refreshInFlight;
  refreshInFlight = (async () => {
    const session = loadSession();
    if (!session?.tokens?.refresh_token) return false;
    try {
      const res = await fetch(buildUrl('/auth/refresh'), {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ refresh_token: session.tokens.refresh_token }),
      });
      if (!res.ok) return false;
      const json = (await res.json()) as Envelope<{ tokens: Tokens }>;
      if (!json.success || !json.data?.tokens) return false;
      updateTokens(json.data.tokens);
      return true;
    } catch {
      return false;
    } finally {
      refreshInFlight = null;
    }
  })();
  return refreshInFlight;
}

async function parseError(res: Response): Promise<ApiError> {
  let code = 'UNKNOWN';
  let message = res.statusText || 'Request failed';
  let details: unknown;
  try {
    const json = (await res.json()) as Envelope<never>;
    if (json?.error) {
      code = json.error.code || code;
      message = json.error.message || message;
      details = json.error.details;
    }
  } catch {
    // non-JSON body
  }
  return new ApiError(code, message, res.status, details);
}

/**
 * Core fetch wrapper for the `{ success, data, error }` envelope.
 * Attaches the Bearer token, transparently refreshes once on 401 TOKEN_EXPIRED,
 * and unwraps `data` (or throws ApiError).
 */
export async function apiFetch<T>(path: string, options: RequestOptions = {}): Promise<T> {
  const { method = 'GET', query, body, formData, signal, _isRetry } = options;

  const headers: Record<string, string> = {};
  const token = getAccessToken();
  if (token) headers.Authorization = `Bearer ${token}`;
  if (body !== undefined) headers['Content-Type'] = 'application/json';

  let res: Response;
  try {
    res = await fetch(buildUrl(path, query), {
      method,
      headers,
      body: formData ? formData : body !== undefined ? JSON.stringify(body) : undefined,
      signal,
    });
  } catch (err) {
    if (err instanceof DOMException && err.name === 'AbortError') throw err;
    if (typeof window !== 'undefined') {
      window.dispatchEvent(new CustomEvent('pulseops:network_error', { detail: { path, currentBase: getApiBaseUrl() } }));
    }
    throw new ApiError('NETWORK_ERROR', 'Cannot reach the server. Check your connection.', 0);
  }

  if (res.status === 204) return undefined as T;

  if (!res.ok) {
    const apiErr = await parseError(res);
    if (res.status === 401 && !_isRetry) {
      // Silent refresh + single replay for expired tokens; anything else fails through.
      const refreshed = await tryRefresh();
      if (refreshed) {
        return apiFetch<T>(path, { ...options, _isRetry: true });
      }
      redirectToLogin();
    }
    throw apiErr;
  }

  const json = (await res.json()) as Envelope<T>;
  if (!json.success) {
    throw new ApiError(
      json.error?.code || 'UNKNOWN',
      json.error?.message || 'Request failed',
      res.status,
      json.error?.details,
    );
  }
  return json.data as T;
}

/** Persist refreshed tokens obtained out-of-band (e.g. switch-hospital). */
export function persistTokens(tokens: Tokens): void {
  const session = loadSession();
  if (session) saveSession({ ...session, tokens });
  else updateTokens(tokens);
}
