import { useT } from '@/i18n';
import { useTheme } from '@/theme/ThemeContext';
import { cn } from '@/lib/utils';

export function ThemeToggle({ className }: { className?: string }) {
  const { theme, setTheme, isDark } = useTheme();
  const t = useT();

  return (
    <button
      type="button"
      aria-label={t('common.toggleTheme')}
      title={t('common.toggleTheme')}
      aria-pressed={isDark}
      onClick={() => setTheme(isDark ? 'light' : 'dark')}
      className={cn(
        'group relative inline-flex h-8 w-8 sm:h-9 sm:w-9 items-center justify-center rounded-xl border',
        'border-slate-200/90 dark:border-slate-800 bg-white/90 dark:bg-slate-900/90 backdrop-blur-sm',
        'text-slate-600 dark:text-slate-300 shadow-sm',
        'transition-all duration-300 ease-out',
        'hover:border-primary-500/50 hover:bg-slate-50 dark:hover:bg-slate-800',
        'hover:text-primary-600 dark:hover:text-primary-400',
        'hover:shadow-[0_0_12px_rgba(20,184,166,0.25)] active:scale-95',
        'focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary-500',
        className,
      )}
    >
      <div className="relative h-4 w-4 overflow-hidden">
        {/* Sun icon */}
        <span
          className={cn(
            'absolute inset-0 flex items-center justify-center transition-all duration-300 transform',
            isDark
              ? 'translate-y-0 rotate-0 opacity-100 text-amber-400'
              : 'translate-y-4 rotate-90 opacity-0 text-slate-400',
          )}
        >
          <svg
            width="17"
            height="17"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            strokeWidth={2.2}
            strokeLinecap="round"
            strokeLinejoin="round"
            aria-hidden="true"
          >
            <circle cx="12" cy="12" r="4" />
            <path d="M12 2v2M12 20v2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M4.93 19.07l1.41-1.41M17.66 6.34l1.41-1.41" />
          </svg>
        </span>

        {/* Moon icon */}
        <span
          className={cn(
            'absolute inset-0 flex items-center justify-center transition-all duration-300 transform',
            !isDark
              ? 'translate-y-0 rotate-0 opacity-100 text-slate-700'
              : '-translate-y-4 -rotate-90 opacity-0 text-slate-500',
          )}
        >
          <svg
            width="17"
            height="17"
            viewBox="0 0 24 24"
            fill="none"
            stroke="currentColor"
            strokeWidth={2.2}
            strokeLinecap="round"
            strokeLinejoin="round"
            aria-hidden="true"
          >
            <path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z" />
          </svg>
        </span>
      </div>
    </button>
  );
}
