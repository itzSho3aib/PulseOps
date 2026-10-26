import type { Language } from '@/i18n/dictionaries';

/** Small shared helpers: class merging, date/time formatting, labels. */
export function cn(...parts: Array<string | false | null | undefined>): string {
  return parts.filter(Boolean).join(' ');
}

/** Local date as YYYY-MM-DD. */
export function todayStr(): string {
  const d = new Date();
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${d.getFullYear()}-${m}-${day}`;
}

export function addDaysStr(dateStr: string, days: number): string {
  const d = new Date(`${dateStr}T00:00:00`);
  d.setDate(d.getDate() + days);
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${d.getFullYear()}-${m}-${day}`;
}

export function formatDate(dateStr?: string | null): string {
  if (!dateStr) return '—';
  const d = new Date(`${dateStr.slice(0, 10)}T00:00:00`);
  if (Number.isNaN(d.getTime())) return dateStr;
  return d.toLocaleDateString(undefined, { weekday: 'short', month: 'short', day: 'numeric', year: 'numeric' });
}

export function formatDateShort(dateStr?: string | null): string {
  if (!dateStr) return '—';
  const d = new Date(`${dateStr.slice(0, 10)}T00:00:00`);
  if (Number.isNaN(d.getTime())) return dateStr;
  return d.toLocaleDateString(undefined, { month: 'short', day: 'numeric' });
}

export function formatTime(time?: string | null, lang?: Language | string | null): string {
  if (!time) return '—';

  let isAr = true;
  if (lang) {
    isAr = String(lang).startsWith('ar');
  } else if (typeof document !== 'undefined') {
    const stored = localStorage.getItem('pulseops.lang');
    const dir = document.documentElement.getAttribute('dir');
    isAr = stored ? stored.startsWith('ar') : dir === 'rtl';
  }

  let hours = 0;
  let minutes = 0;
  let found = false;

  if (time.includes('T')) {
    const d = new Date(time);
    if (!Number.isNaN(d.getTime())) {
      hours = d.getHours();
      minutes = d.getMinutes();
      found = true;
    }
  }

  if (!found) {
    const m = /(\d{1,2}):(\d{2})/.exec(time);
    if (!m) return time;
    hours = parseInt(m[1], 10);
    minutes = parseInt(m[2], 10);
  }

  const isPm = hours >= 12;
  const h12 = hours % 12 === 0 ? 12 : hours % 12;
  const hStr = String(h12).padStart(2, '0');
  const mStr = String(minutes).padStart(2, '0');
  const period = isAr ? (isPm ? 'م' : 'ص') : (isPm ? 'PM' : 'AM');
  return `${hStr}:${mStr} ${period}`;
}

export function formatDateTime(iso?: string | null, lang?: Language | string | null): string {
  if (!iso) return '—';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return iso;
  let isAr = true;
  if (lang) {
    isAr = String(lang).startsWith('ar');
  } else if (typeof document !== 'undefined') {
    const stored = localStorage.getItem('pulseops.lang');
    const dir = document.documentElement.getAttribute('dir');
    isAr = stored ? stored.startsWith('ar') : dir === 'rtl';
  }
  return d.toLocaleString(isAr ? 'ar-EG' : 'en-US', {
    month: 'short',
    day: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
    hour12: true,
  });
}

const RELATIVE_LABELS: Record<Language, { justNow: string; mins: string; hours: string; days: string }> = {
  ar: { justNow: 'الآن', mins: 'قبل {n} د', hours: 'قبل {n} س', days: 'قبل {n} يوم' },
  en: { justNow: 'just now', mins: '{n}m ago', hours: '{n}h ago', days: '{n}d ago' },
};

export function relativeTime(iso?: string | null, lang: Language = 'en'): string {
  if (!iso) return '';
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '';
  const diff = Date.now() - d.getTime();
  const mins = Math.round(diff / 60_000);
  const labels = RELATIVE_LABELS[lang] ?? RELATIVE_LABELS.en;
  if (mins < 1) return labels.justNow;
  if (mins < 60) return labels.mins.replace('{n}', String(mins));
  const hours = Math.round(mins / 60);
  if (hours < 24) return labels.hours.replace('{n}', String(hours));
  const days = Math.round(hours / 24);
  if (days < 30) return labels.days.replace('{n}', String(days));
  return formatDateShort(iso);
}

export function formatBytes(bytes?: number | null): string {
  if (bytes === null || bytes === undefined) return '—';
  if (bytes < 1024) return `${bytes} B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
  return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
}

export function formatPercent(value?: number | null, fraction = true): string {
  if (value === null || value === undefined) return '—';
  const pct = fraction ? value * 100 : value;
  return `${pct.toFixed(1)}%`;
}

export const WEEKDAYS = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

export function weekdayLabel(weekday: number | null, specificDate?: string | null): string {
  if (weekday !== null && weekday !== undefined) return WEEKDAYS[weekday] ?? `Day ${weekday}`;
  if (specificDate) return formatDate(specificDate);
  return '—';
}

export function errorMessage(err: unknown): string {
  if (err && typeof err === 'object' && 'message' in err) return String((err as Error).message);
  return 'Something went wrong';
}
