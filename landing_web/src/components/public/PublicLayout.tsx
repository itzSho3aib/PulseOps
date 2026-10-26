import { useEffect, useState } from 'react';
import { Link, NavLink, useLocation } from 'react-router-dom';
import { useT } from '@/i18n';
import { useLang } from '@/i18n';
import { LanguageSwitcher } from '@/components/LanguageSwitcher';
import { ThemeToggle } from '@/components/ThemeToggle';
import { PulseOpsLogo } from '@/components/brand/PulseOpsLogo';
import { Button } from '@/components/ui/Button';
import { IconArrowRight, IconMenu, IconX } from '@/components/ui/icons';
import { cn } from '@/lib/utils';

const PRIMARY_LINKS = [
  { to: '/platform', labelKey: 'public.nav.platform' },
  { to: '/solutions', labelKey: 'public.nav.solutions' },
  { to: '/ai', labelKey: 'public.nav.ai' },
  { to: '/features', labelKey: 'public.nav.features' },
  { to: '/faq', labelKey: 'public.nav.faq' },
  { to: '/about', labelKey: 'public.nav.about' },
];

const FOOTER_COLUMNS = [
  {
    titleKey: 'public.footer.product',
    links: [
      { to: '/platform', labelKey: 'public.nav.platform' },
      { to: '/solutions', labelKey: 'public.nav.solutions' },
      { to: '/ai', labelKey: 'public.nav.ai' },
      { to: '/features', labelKey: 'public.nav.features' },
    ],
  },
  {
    titleKey: 'public.footer.company',
    links: [
      { to: '/about', labelKey: 'public.nav.about' },
      { to: '/contact', labelKey: 'public.nav.contact' },
    ],
  },
  {
    titleKey: 'public.footer.support',
    links: [
      { to: '/help', labelKey: 'public.nav.help' },
      { to: '/faq', labelKey: 'public.nav.faq' },
    ],
  },
  {
    titleKey: 'public.footer.legal',
    links: [
      { to: '/privacy', labelKey: 'Privacy' },
      { to: '/terms', labelKey: 'Terms' },
    ],
  },
];

/**
 * Shared chrome for every public page — one cohesive premium website.
 * Glass header that solidifies on scroll, full-screen mobile menu, rich footer.
 */
export function PublicLayout({ children }: { children: React.ReactNode }) {
  const t = useT();
  const { lang } = useLang();
  const location = useLocation();
  const [scrolled, setScrolled] = useState(false);
  const [menuOpen, setMenuOpen] = useState(false);

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 12);
    onScroll();
    window.addEventListener('scroll', onScroll, { passive: true });
    return () => window.removeEventListener('scroll', onScroll);
  }, []);

  useEffect(() => {
    setMenuOpen(false);
  }, [location.pathname]);

  useEffect(() => {
    document.body.style.overflow = menuOpen ? 'hidden' : '';
    return () => {
      document.body.style.overflow = '';
    };
  }, [menuOpen]);

  return (
    <div className="relative flex min-h-screen flex-col overflow-x-hidden bg-[#f5faff] text-slate-800 transition-colors duration-200 dark:bg-[#06101f] dark:text-slate-100">
      {/* Ambient brand atmosphere */}
      <div aria-hidden="true" className="pointer-events-none fixed inset-0">
        <div className="brand-orb start-[-8%] top-[-12%] h-[42rem] w-[42rem] bg-teal-400/10 dark:bg-teal-500/10 animate-liquid-drift" />
        <div className="brand-orb end-[-10%] top-[22%] h-[38rem] w-[38rem] bg-cyan-400/10 dark:bg-cyan-500/8 animate-liquid-drift-reverse" />
        <div className="brand-orb bottom-[-16%] start-[30%] h-[34rem] w-[34rem] bg-blue-400/8 dark:bg-blue-500/8" />
      </div>

      {/* Floating pill nav — same floating-nav language as the landing.
          Always glass so the pill is visible at rest, not only after scrolling. */}
      <div className="sticky top-2 sm:top-3 z-40 px-3 sm:px-6 pointer-events-none">
        <header
          className={cn(
            'pointer-events-auto mx-auto flex h-14 w-full max-w-7xl items-center gap-3 rounded-full glass-03 px-4 shadow-command-center transition-all duration-300 sm:h-16 sm:px-6',
            scrolled && 'shadow-[0_18px_45px_-12px_rgba(15,23,42,0.25)] dark:shadow-[0_18px_50px_-10px_rgba(0,0,0,0.8)]',
          )}
        >
          <Link to="/" className="shrink-0 transition-transform hover:scale-105">
            <PulseOpsLogo size="sm" showSubtitle={false} />
          </Link>

          <nav aria-label={lang === 'ar' ? 'التنقل الرئيسي' : 'Main navigation'} className="hidden flex-1 items-center justify-center gap-1 lg:flex">
            {PRIMARY_LINKS.map((l) => (
              <NavLink
                key={l.to}
                to={l.to}
                className={({ isActive }) =>
                  cn(
                    'rounded-xl px-3.5 py-2 text-[13px] font-semibold transition-colors',
                    isActive
                      ? 'bg-teal-500/10 text-teal-700 dark:bg-teal-400/10 dark:text-teal-300'
                      : 'text-slate-600 hover:bg-slate-900/5 hover:text-slate-900 dark:text-slate-300 dark:hover:bg-white/5 dark:hover:text-white',
                  )
                }
              >
                {t(l.labelKey)}
              </NavLink>
            ))}
          </nav>

          <div className="ms-auto flex items-center gap-1.5 sm:gap-2 lg:ms-0">
            <LanguageSwitcher />
            <ThemeToggle />
            <Link to="/login" className="hidden sm:block">
              <Button size="sm" className="rounded-xl bg-gradient-to-r from-teal-500 to-cyan-500 text-xs font-bold text-white shadow-[0_4px_16px_rgba(20,184,166,0.35)] hover:brightness-105">
                {t('public.cta.signIn')}
              </Button>
            </Link>
            <button
              type="button"
              aria-label={lang === 'ar' ? 'القائمة' : 'Menu'}
              aria-expanded={menuOpen}
              onClick={() => setMenuOpen((o) => !o)}
              className="rounded-xl p-2.5 text-slate-600 hover:bg-slate-900/5 dark:text-slate-300 dark:hover:bg-white/5 lg:hidden"
            >
              {menuOpen ? <IconX size={20} /> : <IconMenu size={20} />}
            </button>
          </div>
        </header>
      </div>

      {/* Mobile full-screen menu */}
      {menuOpen && (
        <div className="fixed inset-0 z-50 flex flex-col bg-white/95 backdrop-blur-2xl animate-fade-in dark:bg-[#06101f]/95 lg:hidden">
          <div className="flex h-16 items-center justify-between px-4 sm:px-6">
            <PulseOpsLogo size="sm" showSubtitle={false} />
            <button
              type="button"
              aria-label="Close menu"
              onClick={() => setMenuOpen(false)}
              className="rounded-xl p-2.5 text-slate-500 hover:bg-slate-900/5 dark:text-slate-300 dark:hover:bg-white/5"
            >
              <IconX size={20} />
            </button>
          </div>
          <nav aria-label={lang === 'ar' ? 'التنقل الرئيسي' : 'Main navigation'} className="flex-1 overflow-y-auto px-5 py-6">
            <div className="space-y-1">
              {[...PRIMARY_LINKS, { to: '/contact', labelKey: 'public.nav.contact' }, { to: '/help', labelKey: 'public.nav.help' }].map((l) => (
                <NavLink
                  key={l.to}
                  to={l.to}
                  className={({ isActive }) =>
                    cn(
                      'flex min-h-12 items-center justify-between rounded-2xl px-4 text-base font-bold transition-colors',
                      isActive
                        ? 'bg-teal-500/10 text-teal-700 dark:bg-teal-400/10 dark:text-teal-300'
                        : 'text-slate-700 hover:bg-slate-900/5 dark:text-slate-200 dark:hover:bg-white/5',
                    )
                  }
                >
                  {t(l.labelKey)}
                  <IconArrowRight size={16} className="text-slate-300 rtl:rotate-180 dark:text-slate-600" />
                </NavLink>
              ))}
            </div>
            <Link to="/login" className="mt-6 block">
              <Button size="lg" className="w-full rounded-2xl bg-gradient-to-r from-teal-500 to-cyan-500 text-sm font-black text-white shadow-[0_4px_16px_rgba(20,184,166,0.35)]">
                {t('public.cta.signIn')}
              </Button>
            </Link>
          </nav>
        </div>
      )}

      <main className="relative z-10 flex-1">{children}</main>

      {/* Footer */}
      <footer className="relative z-10 mt-24 border-t border-slate-200/70 dark:border-white/5">
        <div className="mx-auto w-full max-w-7xl px-4 py-12 sm:px-6 lg:px-8">
          <div className="grid gap-10 md:grid-cols-2 lg:grid-cols-6">
            <div className="lg:col-span-2">
              <PulseOpsLogo size="sm" showSubtitle={false} />
              <p className="mt-3 max-w-xs text-xs leading-relaxed text-slate-500 dark:text-slate-400">
                {t('public.footer.tagline')}
              </p>
            </div>
            {FOOTER_COLUMNS.map((col) => (
              <div key={col.titleKey}>
                <p className="text-[11px] font-bold uppercase tracking-[0.14em] text-slate-400 dark:text-slate-500">{t(col.titleKey)}</p>
                <ul className="mt-3 space-y-2">
                  {col.links.map((l) => (
                    <li key={l.to + l.labelKey}>
                      <Link
                        to={l.to}
                        className="text-[13px] font-medium text-slate-600 transition-colors hover:text-teal-600 dark:text-slate-300 dark:hover:text-teal-300"
                      >
                        {t(l.labelKey)}
                      </Link>
                    </li>
                  ))}
                </ul>
              </div>
            ))}
          </div>
          <div className="mt-10 flex flex-col items-center justify-between gap-3 border-t border-slate-200/70 pt-6 text-[11px] text-slate-400 dark:border-white/5 dark:text-slate-500 sm:flex-row">
            <p>© {new Date().getFullYear()} PulseOps. {t('public.footer.rights')}</p>
            <p className="flex items-center gap-1.5">
              <span className="beacon-dot text-emerald-500" />
              {lang === 'ar' ? 'جميع الأنظمة تعمل' : 'All systems operational'}
            </p>
          </div>
        </div>
      </footer>
    </div>
  );
}
