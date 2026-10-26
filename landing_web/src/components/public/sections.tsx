import type { ReactNode } from 'react';
import { Link } from 'react-router-dom';
import { useT } from '@/i18n';
import { Button } from '@/components/ui/Button';
import { cn } from '@/lib/utils';
import { IconArrowRight } from '@/components/ui/icons';

/** Bilingual string literal used across public pages. */
export type Bi = { ar: string; en: string };
export function pick(lang: string, s: Bi): string {
  return lang === 'ar' ? s.ar : s.en;
}

/** Page hero: eyebrow, gradient headline, supporting line, CTA row. */
export function PageHero({
  eyebrow,
  title,
  subtitle,
  primary,
  secondary,
  children,
}: {
  eyebrow: string;
  title: string;
  subtitle: string;
  primary?: { label: string; to: string };
  secondary?: { label: string; to: string };
  children?: ReactNode;
}) {
  return (
    <section className="relative mx-auto w-full max-w-7xl px-4 pb-16 pt-14 sm:px-6 sm:pt-20 lg:px-8">
      <div className="mx-auto max-w-3xl text-center">
        <p className="inline-flex items-center gap-2 rounded-full border border-teal-500/25 bg-teal-500/8 px-4 py-1.5 text-[11px] font-bold uppercase tracking-[0.16em] text-teal-700 dark:border-teal-400/20 dark:bg-teal-400/8 dark:text-teal-300">
          <span className="beacon-dot text-teal-500" />
          {eyebrow}
        </p>
        <h1 className="mt-5 text-3xl font-black leading-[1.15] tracking-tight text-slate-900 dark:text-white sm:text-4xl lg:text-5xl">
          {title}
        </h1>
        <p className="mx-auto mt-4 max-w-2xl text-sm leading-relaxed text-slate-600 dark:text-slate-300 sm:text-base">
          {subtitle}
        </p>
        {(primary || secondary) && (
          <div className="mt-7 flex flex-col items-center justify-center gap-3 sm:flex-row">
            {primary && (
              <Link to={primary.to} className="w-full sm:w-auto">
                <Button size="lg" className="w-full rounded-2xl bg-gradient-to-r from-teal-500 to-cyan-500 px-7 text-sm font-black text-white shadow-[0_8px_25px_rgba(20,184,166,0.4)] hover:brightness-105">
                  {primary.label} <IconArrowRight size={16} className="rtl:rotate-180" />
                </Button>
              </Link>
            )}
            {secondary && (
              <Link to={secondary.to} className="w-full sm:w-auto">
                <Button size="lg" variant="secondary" className="w-full rounded-2xl px-7 text-sm font-bold">
                  {secondary.label}
                </Button>
              </Link>
            )}
          </div>
        )}
      </div>
      {children}
    </section>
  );
}

/** Section heading block: eyebrow + title + description, centered. */
export function SectionHeading({ eyebrow, title, description }: { eyebrow?: string; title: string; description?: string }) {
  return (
    <div className="mx-auto max-w-2xl text-center">
      {eyebrow && (
        <p className="text-[11px] font-bold uppercase tracking-[0.18em] text-teal-600 dark:text-teal-400">{eyebrow}</p>
      )}
      <h2 className="mt-2 text-2xl font-black tracking-tight text-slate-900 dark:text-white sm:text-3xl">{title}</h2>
      {description && <p className="mt-3 text-sm leading-relaxed text-slate-600 dark:text-slate-300">{description}</p>}
    </div>
  );
}

/** Glass feature card used in grids across the public site. */
export function FeatureCard({ icon, title, description, className }: { icon: ReactNode; title: string; description: string; className?: string }) {
  return (
    <div className={cn('glass-02 group relative overflow-hidden rounded-3xl p-6 text-start transition-transform duration-300 hover:-translate-y-1', className)}>
      <div className="mb-4 flex h-11 w-11 items-center justify-center rounded-2xl bg-gradient-to-br from-teal-500/15 to-cyan-500/15 text-teal-600 shadow-[inset_0_1px_0_rgba(255,255,255,0.5)] transition-transform duration-300 group-hover:scale-110 dark:text-teal-300">
        {icon}
      </div>
      <h3 className="text-sm font-black text-slate-900 dark:text-white">{title}</h3>
      <p className="mt-1.5 text-xs leading-relaxed text-slate-500 dark:text-slate-400">{description}</p>
    </div>
  );
}

/** Full-width stat band with glass dividers. */
export function StatBand({ stats }: { stats: Array<{ value: string; label: string }> }) {
  return (
    <section className="mx-auto w-full max-w-7xl px-4 sm:px-6 lg:px-8">
      <div className="glass-02 grid grid-cols-2 gap-y-6 rounded-3xl px-6 py-8 sm:px-10 lg:grid-cols-4">
        {stats.map((s) => (
          <div key={s.label} className="text-center">
            <p className="bg-gradient-to-r from-teal-600 to-cyan-500 bg-clip-text text-2xl font-black text-transparent dark:from-teal-300 dark:to-cyan-300 sm:text-3xl">
              {s.value}
            </p>
            <p className="mt-1 text-[11px] font-semibold uppercase tracking-wider text-slate-500 dark:text-slate-400">{s.label}</p>
          </div>
        ))}
      </div>
    </section>
  );
}

/** Closing call-to-action band. */
export function CtaBand({ title, description }: { title: string; description: string }) {
  const t = useT();
  return (
    <section className="mx-auto w-full max-w-7xl px-4 py-16 sm:px-6 lg:px-8">
      <div className="glass-04 relative overflow-hidden rounded-[2rem] px-6 py-12 text-center sm:px-12">
        <div aria-hidden="true" className="pointer-events-none absolute inset-0">
          <div className="brand-orb start-[10%] top-[-30%] h-64 w-64 bg-teal-400/20 dark:bg-teal-500/15" />
          <div className="brand-orb bottom-[-40%] end-[10%] h-64 w-64 bg-cyan-400/20 dark:bg-cyan-500/15" />
        </div>
        <h2 className="relative mx-auto max-w-xl text-2xl font-black tracking-tight text-slate-900 dark:text-white sm:text-3xl">{title}</h2>
        <p className="relative mx-auto mt-3 max-w-lg text-sm text-slate-600 dark:text-slate-300">{description}</p>
        <div className="relative mt-7 flex flex-col items-center justify-center gap-3 sm:flex-row">
          <Link to="/register">
            <Button size="lg" className="w-full rounded-2xl bg-gradient-to-r from-teal-500 to-cyan-500 px-8 text-sm font-black text-white shadow-[0_8px_25px_rgba(20,184,166,0.4)] hover:brightness-105 sm:w-auto">
              {t('public.cta.getStarted')} <IconArrowRight size={16} className="rtl:rotate-180" />
            </Button>
          </Link>
          <Link to="/contact">
            <Button size="lg" variant="secondary" className="w-full rounded-2xl px-8 text-sm font-bold sm:w-auto">
              {t('public.cta.talkToUs')}
            </Button>
          </Link>
        </div>
      </div>
    </section>
  );
}

/** Standard page wrapper with consistent vertical rhythm. */
export function PageSection({ children, className }: { children: ReactNode; className?: string }) {
  return (
    <section className={cn('mx-auto w-full max-w-7xl px-4 py-12 sm:px-6 sm:py-16 lg:px-8', className)}>
      {children}
    </section>
  );
}
