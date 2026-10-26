import { useLang } from '@/i18n';
import { useTheme } from '@/theme/ThemeContext';
import { Link } from 'react-router-dom';
import { LanguageSwitcher } from '@/components/LanguageSwitcher';
import { ThemeToggle } from '@/components/ThemeToggle';
import { PulseOpsLogo } from '@/components/brand/PulseOpsLogo';
import { IconShield } from '@/components/ui/icons';

/** Shared ambient background + header for compact auth pages (forgot/reset). */
export function AuthShell({ children, title, subtitle }: { children: React.ReactNode; title: string; subtitle: string }) {
  const { lang } = useLang();
  const { isDark } = useTheme();
  const isAr = lang === 'ar';
  return (
    <div className="relative flex min-h-screen flex-col overflow-x-hidden bg-slate-50 font-sans text-slate-800 transition-colors duration-200 dark:bg-[#040813] dark:text-slate-100">
      {/* Ambient mesh lighting — same atmosphere as Login */}
      <div
        aria-hidden="true"
        className="pointer-events-none fixed inset-0 opacity-40 dark:opacity-30"
        style={{
          backgroundImage: isDark
            ? 'radial-gradient(circle at 15% 25%, rgba(20, 184, 166, 0.22) 0%, transparent 50%), radial-gradient(circle at 85% 75%, rgba(6, 182, 212, 0.20) 0%, transparent 50%), radial-gradient(circle at 50% 50%, rgba(59, 130, 246, 0.12) 0%, transparent 60%)'
            : 'radial-gradient(circle at 15% 25%, rgba(20, 184, 166, 0.12) 0%, transparent 50%), radial-gradient(circle at 85% 75%, rgba(6, 182, 212, 0.10) 0%, transparent 50%), radial-gradient(circle at 50% 50%, rgba(59, 130, 246, 0.06) 0%, transparent 60%)',
        }}
      />
      <div
        aria-hidden="true"
        className="pointer-events-none fixed inset-0 bg-[linear-gradient(to_right,#64748b12_1px,transparent_1px),linear-gradient(to_bottom,#64748b12_1px,transparent_1px)] dark:bg-[linear-gradient(to_right,#1f293710_1px,transparent_1px),linear-gradient(to_bottom,#1f293710_1px,transparent_1px)] bg-[size:4rem_4rem] [mask-image:radial-gradient(ellipse_60%_50%_at_50%_50%,#000_70%,transparent_100%)]"
      />

      <header className="relative z-10 flex items-center justify-between px-4 py-4 sm:px-8">
        <Link to="/" className="shrink-0 transition-transform hover:scale-105">
          <PulseOpsLogo size="md" theme={isDark ? 'dark' : 'light'} showSubtitle={false} />
        </Link>
        <div className="flex items-center gap-2">
          <LanguageSwitcher />
          <ThemeToggle />
        </div>
      </header>

      <main className="relative z-10 flex flex-1 items-center justify-center px-4 pb-16">
        <div className="w-full max-w-md">
          <div className="rounded-3xl border border-slate-200/90 bg-white/95 p-6 shadow-2xl backdrop-blur-2xl transition-colors duration-200 dark:border-white/20 dark:bg-slate-900/75 sm:p-8">
            <h1 className="text-2xl font-black tracking-tight text-slate-900 dark:text-white">{title}</h1>
            <p className="mt-1 text-xs leading-relaxed text-slate-500 dark:text-slate-300">{subtitle}</p>
            {children}
          </div>
          <p className="mt-5 flex items-center justify-center gap-1.5 text-[10px] font-medium text-slate-400 dark:text-slate-500">
            <IconShield size={12} className="text-teal-500 dark:text-teal-400" />
            {isAr ? 'محمي بأمان PulseOps' : 'Protected by PulseOps security'}
          </p>
        </div>
      </main>
    </div>
  );
}
