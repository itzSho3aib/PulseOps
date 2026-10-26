import { useLang } from '@/i18n';

export function CommandCenterFooter() {
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const nowStr = new Date().toLocaleTimeString(isAr ? 'ar-EG' : 'en-US', {
    hour: 'numeric',
    minute: '2-digit',
  });

  return (
    <footer className="mt-8 flex flex-wrap items-center justify-between gap-3 border-t border-slate-200/80 pt-4 text-xs text-slate-500 dark:border-white/[0.08] dark:text-slate-400">
      <div className="flex items-center gap-2">
        <span className="h-2 w-2 rounded-full bg-emerald-500 animate-pulse" />
        <span className="font-semibold text-slate-700 dark:text-slate-300">
          {isAr ? 'بيانات حية ومباشرة من أنظمة المستشفى' : 'Live data from hospital systems'}
        </span>
        <span className="text-slate-300 dark:text-slate-700">|</span>
        <span>
          {isAr ? `آخر تحديث: ${nowStr}` : `Last updated: ${nowStr}`}
        </span>
      </div>

      <div className="flex items-center gap-3 text-[11px] font-mono text-slate-400">
        <span>PulseOps Operations Command Center</span>
        <span className="rounded-md bg-slate-100 px-1.5 py-0.5 font-bold text-slate-600 dark:bg-slate-800 dark:text-slate-300">
          v1.2.0
        </span>
      </div>
    </footer>
  );
}
