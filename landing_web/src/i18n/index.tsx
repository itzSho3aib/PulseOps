import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
  type ReactNode,
} from 'react';
import { ar, en, type Dictionary, type Language } from './dictionaries';

export type { Language } from './dictionaries';

const STORAGE_KEY = 'pulseops.lang';
const DICTS: Record<Language, Dictionary> = { ar, en };

interface LanguageContextValue {
  lang: Language;
  setLang: (lang: Language) => void;
  t: (key: string, vars?: Record<string, string | number>) => string;
}

const LanguageContext = createContext<LanguageContextValue | null>(null);

function initialLang(): Language {
  try {
    const stored = localStorage.getItem(STORAGE_KEY);
    if (stored === 'ar' || stored === 'en') return stored;
  } catch {
    // localStorage unavailable — fall through to default.
  }
  return 'ar';
}

function dirFor(lang: Language): 'rtl' | 'ltr' {
  return lang === 'ar' ? 'rtl' : 'ltr';
}

function interpolate(template: string, vars?: Record<string, string | number>): string {
  if (!vars) return template;
  return template.replace(/\{(\w+)\}/g, (match, name: string) =>
    Object.prototype.hasOwnProperty.call(vars, name) ? String(vars[name]) : match,
  );
}

export function LanguageProvider({ children }: { children: ReactNode }) {
  const [lang, setLangState] = useState<Language>(initialLang);

  const apply = useCallback((next: Language) => {
    document.documentElement.lang = next;
    document.documentElement.dir = dirFor(next);
  }, []);

  // Keep <html lang/dir> in sync with the active language.
  useEffect(() => {
    apply(lang);
  }, [lang, apply]);

  const setLang = useCallback(
    (next: Language) => {
      setLangState(next);
      try {
        localStorage.setItem(STORAGE_KEY, next);
      } catch {
        // Ignore persistence failures (private mode etc.).
      }
      apply(next);
    },
    [apply],
  );

  const t = useCallback(
    (key: string, vars?: Record<string, string | number>): string => {
      const dict = DICTS[lang];
      const value = dict[key] ?? DICTS.en[key];
      if (value === undefined) return key;
      return interpolate(value, vars);
    },
    [lang],
  );

  const value = useMemo<LanguageContextValue>(() => ({ lang, setLang, t }), [lang, setLang, t]);

  return <LanguageContext.Provider value={value}>{children}</LanguageContext.Provider>;
}

export function useLang(): { lang: Language; setLang: (lang: Language) => void } {
  const ctx = useContext(LanguageContext);
  if (!ctx) throw new Error('useLang must be used within <LanguageProvider>');
  return { lang: ctx.lang, setLang: ctx.setLang };
}

export function useT(): (key: string, vars?: Record<string, string | number>) => string {
  const ctx = useContext(LanguageContext);
  if (!ctx) throw new Error('useT must be used within <LanguageProvider>');
  return ctx.t;
}

/** Label for a status/role enum via its dictionary prefix (e.g. `status.BOOKED`). */
export function enumKey(prefix: string, value: string): string {
  return `${prefix}.${value}`;
}

/**
 * Translate a backend-driven enum value under `prefix`, falling back to the raw
 * value when no key exists — so an unknown server value never renders as a raw key.
 */
export function safeEnumT(
  t: (key: string, vars?: Record<string, string | number>) => string,
  prefix: string,
  value: string,
): string {
  const key = `${prefix}.${value}`;
  const out = t(key);
  return out === key ? value : out;
}
