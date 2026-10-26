import { Link } from 'react-router-dom';
import { useT, useLang } from '@/i18n';
import { Button } from '@/components/ui/Button';
import { PulseOpsLogo } from '@/components/brand/PulseOpsLogo';
import { LanguageSwitcher } from '@/components/LanguageSwitcher';
import { ThemeToggle } from '@/components/ThemeToggle';
import { IconRefresh } from '@/components/ui/icons';

/** Shared full-screen status page for 500 / maintenance. */
export function StatusShell({ code, title, description, showRetry = false }: { code: string; title: string; description: string; showRetry?: boolean }) {
  const t = useT();
  const { lang } = useLang();
  return (
    <div className="relative flex min-h-screen flex-col overflow-x-hidden bg-[#f5faff] font-sans text-slate-800 dark:bg-[#06101f] dark:text-slate-100">
      <div aria-hidden="true" className="pointer-events-none fixed inset-0">
        <div className="brand-orb start-[-10%] top-[-10%] h-[36rem] w-[36rem] bg-teal-400/10 dark:bg-teal-500/10 animate-liquid-drift" />
        <div className="brand-orb end-[-10%] bottom-[-12%] h-[32rem] w-[32rem] bg-cyan-400/10 dark:bg-cyan-500/8 animate-liquid-drift-reverse" />
      </div>

      <header className="relative z-10 flex items-center justify-between px-4 py-4 sm:px-8">
        <Link to="/" className="shrink-0">
          <PulseOpsLogo size="md" showSubtitle={false} />
        </Link>
        <div className="flex items-center gap-2">
          <LanguageSwitcher />
          <ThemeToggle />
        </div>
      </header>

      <main className="relative z-10 flex flex-1 items-center justify-center px-4 pb-24">
        <div className="glass-04 mx-auto w-full max-w-lg rounded-[2rem] px-8 py-12 text-center">
          <p className="bg-gradient-to-r from-teal-600 to-cyan-500 bg-clip-text text-6xl font-black text-transparent dark:from-teal-300 dark:to-cyan-300">
            {code}
          </p>
          <h1 className="mt-4 text-xl font-black tracking-tight text-slate-900 dark:text-white">{title}</h1>
          <p className="mx-auto mt-3 max-w-sm text-sm leading-relaxed text-slate-600 dark:text-slate-300">{description}</p>
          <div className="mt-8 flex flex-col items-center justify-center gap-3 sm:flex-row">
            {showRetry && (
              <Button onClick={() => window.location.reload()} className="w-full rounded-2xl bg-gradient-to-r from-teal-500 to-cyan-500 px-6 text-sm font-black text-white shadow-[0_8px_25px_rgba(20,184,166,0.4)] sm:w-auto">
                <IconRefresh size={15} /> {t('public.retryNow')}
              </Button>
            )}
            <Link to="/" className="w-full sm:w-auto">
              <Button variant="secondary" size="lg" className="w-full rounded-2xl px-6 text-sm font-bold">
                {t('public.backHome')}
              </Button>
            </Link>
          </div>
          <p className="mt-8 flex items-center justify-center gap-1.5 text-[10px] font-medium text-slate-400 dark:text-slate-500">
            <span className="beacon-dot text-amber-500" />
            {lang === 'ar' ? 'تراقب أنظمتنا الحالة تلقائياً' : 'Our systems monitor status automatically'}
          </p>
        </div>
      </main>
    </div>
  );
}

export default function ServerErrorPage() {
  const t = useT();
  return <StatusShell code="500" title={t('public.500.title')} description={t('public.500.desc')} showRetry />;
}
