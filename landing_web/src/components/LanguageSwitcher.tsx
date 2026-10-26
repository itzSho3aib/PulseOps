import { useLang } from '@/i18n';
import { useT } from '@/i18n';
import { cn } from '@/lib/utils';

/**
 * Small language toggle. Shows the OTHER language's marker:
 * "EN" while in Arabic, "عربي" while in English.
 */
export function LanguageSwitcher({ className }: { className?: string }) {
  const { lang, setLang } = useLang();
  const t = useT();

  return (
    <button
      type="button"
      aria-label={t('common.switchLanguage')}
      title={t('common.switchLanguage')}
      onClick={() => setLang(lang === 'ar' ? 'en' : 'ar')}
      className={cn(
        'inline-flex h-8 sm:h-9 min-w-8 sm:min-w-9 items-center justify-center rounded-xl border',
        'border-slate-200/90 dark:border-slate-800 bg-white/90 dark:bg-slate-900/90 backdrop-blur-sm',
        'px-2 sm:px-2.5 text-[11px] sm:text-xs font-bold text-slate-700 dark:text-slate-200 shadow-sm',
        'transition-all duration-200 hover:border-primary-500/50 hover:bg-slate-50 dark:hover:bg-slate-800',
        'hover:text-primary-600 dark:hover:text-primary-400 active:scale-95',
        'focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary-500',
        className,
      )}
    >
      {lang === 'ar' ? 'EN' : 'عربي'}
    </button>
  );
}
