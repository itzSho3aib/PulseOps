import { useEffect, useMemo, useRef, useState, type ReactNode } from 'react';
import { createPortal } from 'react-dom';
import { useNavigate } from 'react-router-dom';
import { useLang, useT } from '@/i18n';
import { cn } from '@/lib/utils';
import { IconArrowRight, IconSearch, IconSparkles, IconX } from '@/components/ui/icons';

export interface CommandItem {
  to: string;
  labelKey: string;
  icon: ReactNode;
  keywords?: string[];
}

interface CommandPaletteProps {
  open: boolean;
  onClose: () => void;
  items: CommandItem[];
}

/**
 * Keyboard-first navigation for every role. It deliberately only exposes routes
 * that the current session can already see, keeping the command centre aligned
 * with server-side RBAC instead of creating a second permission model.
 */
export function CommandPalette({ open, onClose, items }: CommandPaletteProps) {
  const t = useT();
  const { lang } = useLang();
  const navigate = useNavigate();
  const inputRef = useRef<HTMLInputElement>(null);
  const [query, setQuery] = useState('');
  const [activeIndex, setActiveIndex] = useState(0);

  const results = useMemo(() => {
    const needle = query.trim().toLocaleLowerCase(lang === 'ar' ? 'ar' : 'en');
    if (!needle) return items;
    return items.filter((item) => {
      const haystack = [t(item.labelKey), ...(item.keywords ?? [])].join(' ').toLocaleLowerCase(lang === 'ar' ? 'ar' : 'en');
      return haystack.includes(needle);
    });
  }, [items, lang, query, t]);

  useEffect(() => {
    if (!open) return;
    setQuery('');
    setActiveIndex(0);
    document.body.style.overflow = 'hidden';
    const frame = window.requestAnimationFrame(() => inputRef.current?.focus());
    return () => {
      document.body.style.overflow = '';
      window.cancelAnimationFrame(frame);
    };
  }, [open]);

  useEffect(() => {
    setActiveIndex(0);
  }, [query]);

  if (!open) return null;

  const choose = (item: CommandItem) => {
    navigate(item.to);
    onClose();
  };

  const handleKeyDown = (event: React.KeyboardEvent<HTMLInputElement>) => {
    if (event.key === 'Escape') {
      event.preventDefault();
      onClose();
    }
    if (!results.length) return;
    if (event.key === 'ArrowDown') {
      event.preventDefault();
      setActiveIndex((current) => (current + 1) % results.length);
    }
    if (event.key === 'ArrowUp') {
      event.preventDefault();
      setActiveIndex((current) => (current - 1 + results.length) % results.length);
    }
    if (event.key === 'Enter') {
      event.preventDefault();
      choose(results[activeIndex] ?? results[0]);
    }
  };

  return createPortal(
    // Mobile: full-screen search experience. Tablet/desktop: floating palette.
    <div className="fixed inset-0 z-[60] flex items-stretch justify-center sm:items-start sm:px-5 sm:pt-[10vh]" role="presentation">
      <button
        type="button"
        className="absolute inset-0 cursor-default bg-slate-950/65 backdrop-blur-md animate-fade-in"
        aria-label={t('common.closeDialog')}
        onClick={onClose}
      />
      <section
        role="dialog"
        aria-modal="true"
        aria-label={t('command.title')}
        className="relative flex h-full w-full max-w-2xl flex-col overflow-hidden rounded-none border-0 border-white/60 bg-white/95 shadow-2xl shadow-slate-950/25 ring-1 ring-teal-500/10 backdrop-blur-2xl animate-scale-in dark:border-teal-400/20 dark:bg-[#0a1222]/95 dark:shadow-black/60 sm:h-auto sm:max-h-[80vh] sm:rounded-[1.35rem] sm:border"
      >
        <div className="pointer-events-none absolute inset-x-0 top-0 h-px bg-gradient-to-r from-transparent via-teal-400 to-transparent" />
        <div className="flex items-center gap-3 border-b border-slate-200/80 px-4 py-3 dark:border-slate-800/90 sm:px-5">
          <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-gradient-to-br from-teal-500 to-cyan-500 text-white shadow-glow">
            <IconSparkles size={18} />
          </span>
          <div className="min-w-0 flex-1">
            <p className="text-[10px] font-bold uppercase tracking-[0.16em] text-teal-700 dark:text-teal-300">PulseOps</p>
            <p className="text-sm font-bold text-slate-900 dark:text-white">{t('command.title')}</p>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label={t('common.closeDialog')}
            className="rounded-xl p-2 text-slate-400 transition-colors hover:bg-slate-100 hover:text-slate-700 dark:hover:bg-slate-800 dark:hover:text-slate-200"
          >
            <IconX size={18} />
          </button>
        </div>

        <div className="p-3 sm:p-4">
          <div className="relative">
            <IconSearch size={18} className="pointer-events-none absolute start-3.5 top-1/2 -translate-y-1/2 text-teal-600 dark:text-teal-400" />
            <input
              ref={inputRef}
              value={query}
              onChange={(event) => setQuery(event.target.value)}
              onKeyDown={handleKeyDown}
              placeholder={t('command.placeholder')}
              className="h-12 w-full rounded-xl border border-slate-200 bg-slate-50 ps-11 pe-16 text-sm font-medium text-slate-900 outline-none transition-all placeholder:font-normal placeholder:text-slate-400 focus:border-teal-500 focus:bg-white focus:ring-4 focus:ring-teal-500/10 dark:border-slate-700 dark:bg-slate-900/70 dark:text-slate-100 dark:placeholder:text-slate-500 dark:focus:border-teal-400 dark:focus:bg-slate-900"
            />
            <kbd className="absolute end-3 top-1/2 -translate-y-1/2 rounded-md border border-slate-200 bg-white px-1.5 py-0.5 font-mono text-[10px] font-semibold text-slate-400 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-500">ESC</kbd>
          </div>

          <div className="mt-3 overflow-hidden rounded-xl border border-slate-100 bg-slate-50/70 p-1.5 dark:border-slate-800 dark:bg-slate-950/40">
            <p className="px-2.5 py-1.5 text-[10px] font-bold uppercase tracking-[0.14em] text-slate-400 dark:text-slate-500">{query ? t('command.results') : t('command.quickAccess')}</p>
            <div className="min-h-0 flex-1 overflow-y-auto sm:flex-none sm:max-h-[min(52vh,26rem)]">
              {results.length ? (
                results.map((item, index) => (
                  <button
                    key={`${item.to}-${item.labelKey}`}
                    type="button"
                    onMouseEnter={() => setActiveIndex(index)}
                    onClick={() => choose(item)}
                    className={cn(
                      'group flex w-full items-center gap-3 rounded-lg px-2.5 py-2.5 text-start transition-all',
                      activeIndex === index
                        ? 'bg-white text-slate-900 shadow-sm ring-1 ring-teal-500/15 dark:bg-slate-800 dark:text-white dark:ring-teal-400/20'
                        : 'text-slate-600 hover:bg-white hover:text-slate-900 dark:text-slate-400 dark:hover:bg-slate-800/70 dark:hover:text-slate-100',
                    )}
                  >
                    <span className={cn('flex h-8 w-8 shrink-0 items-center justify-center rounded-lg transition-colors', activeIndex === index ? 'bg-teal-500/10 text-teal-700 dark:bg-teal-400/15 dark:text-teal-300' : 'bg-slate-200/70 text-slate-500 dark:bg-slate-800 dark:text-slate-500')}>
                      {item.icon}
                    </span>
                    <span className="min-w-0 flex-1 truncate text-sm font-semibold">{t(item.labelKey)}</span>
                    <IconArrowRight size={16} className="shrink-0 text-slate-300 transition-transform group-hover:translate-x-0.5 group-hover:text-teal-500 rtl:rotate-180 rtl:group-hover:-translate-x-0.5 dark:text-slate-600" />
                  </button>
                ))
              ) : (
                <div className="px-4 py-12 text-center">
                  <span className="mx-auto flex h-11 w-11 items-center justify-center rounded-2xl bg-slate-200/70 text-slate-400 dark:bg-slate-800 dark:text-slate-500"><IconSearch size={20} /></span>
                  <p className="mt-3 text-sm font-semibold text-slate-700 dark:text-slate-300">{t('command.emptyTitle')}</p>
                  <p className="mt-1 text-xs text-slate-500 dark:text-slate-400">{t('command.emptyDesc')}</p>
                </div>
              )}
            </div>
          </div>
        </div>

        <footer className="mt-auto flex items-center justify-between border-t border-slate-100 bg-slate-50/70 px-5 py-2.5 text-[10px] font-medium text-slate-400 dark:border-slate-800 dark:bg-slate-950/30 dark:text-slate-500">
          <span className="hidden sm:inline">{t('command.keyboardHint')}</span>
          <span className="sm:hidden">{t('command.quickAccess')}</span>
          <span className="hidden sm:inline">{t('command.routeHint')}</span>
        </footer>
      </section>
    </div>,
    document.body,
  );
}
