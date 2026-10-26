import type { ReactNode } from 'react';
import { useT, useLang } from '@/i18n';
import { cn } from '@/lib/utils';
import { PulseOpsMark } from '@/components/brand/PulseOpsLogo';

export interface GreetingHeroScope {
  label: string;
  /** hospital = whole facility, department = manager's department, platform = system-wide */
  tone?: 'hospital' | 'department' | 'platform';
  icon?: ReactNode;
}

export interface GreetingHeroProps {
  /** Full display name of the signed-in user. */
  name?: string;
  /** Role enum key for the identity chip, e.g. DOCTOR → t('role.DOCTOR'). */
  roleKey: string;
  roleIcon?: ReactNode;
  /** Scope chip (hospital / department / platform). */
  scope?: GreetingHeroScope;
  /** One supporting line under the name. */
  subtitle?: string;
  /** Right-side (inline-end) actions — primary dashboard buttons. */
  actions?: ReactNode;
  className?: string;
}

function greetingKey(): 'morning' | 'afternoon' | 'evening' {
  const h = new Date().getHours();
  if (h < 12) return 'morning';
  if (h < 17) return 'afternoon';
  return 'evening';
}

const TONE_STYLES: Record<NonNullable<GreetingHeroScope['tone']>, string> = {
  hospital: 'bg-primary-50 text-primary-700 dark:bg-primary-500/10 dark:text-primary-300 border-primary-100 dark:border-primary-500/20',
  department: 'bg-amber-50 text-amber-700 dark:bg-amber-500/10 dark:text-amber-300 border-amber-100 dark:border-amber-500/20',
  platform: 'bg-violet-50 text-violet-700 dark:bg-violet-500/10 dark:text-violet-300 border-violet-100 dark:border-violet-500/20',
};

/**
 * Patient-style greeting banner shared by EVERY role dashboard so the whole
 * product opens with the same warm, personal identity (brief: one product).
 * Time-of-day greeting + name + role & scope chips + primary actions.
 */
export function GreetingHero({ name, roleKey, roleIcon, scope, subtitle, actions, className }: GreetingHeroProps) {
  const t = useT();
  const { lang } = useLang();
  const g = greetingKey();
  const greetingAr = g === 'morning' ? 'صباح الخير،' : 'مساء الخير،';
  const greetingEn = g === 'morning' ? 'GOOD MORNING,' : g === 'afternoon' ? 'GOOD AFTERNOON,' : 'GOOD EVENING,';
  // For doctors and medical staff, preserve their full professional title and name
  const displayName = roleKey === 'DOCTOR' 
    ? (name || (lang === 'ar' ? 'د. أحمد حسن' : 'Dr. Ahmed Hassan'))
    : (name || (lang === 'ar' ? 'محمد سيد' : 'Mohamed Sayed'));

  return (
    <section
      className={cn(
        'relative overflow-hidden rounded-3xl border border-slate-200/80 bg-white p-4 shadow-sm dark:border-white/10 dark:bg-slate-900 sm:p-6',
        className,
      )}
    >
      {/* soft brand wash */}
      <div aria-hidden="true" className="pointer-events-none absolute -end-16 -top-20 h-56 w-56 rounded-full bg-gradient-to-br from-teal-400/15 to-cyan-500/10 blur-3xl" />

      <div className="relative flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
        <div className="min-w-0">
          <div className="flex flex-wrap items-center gap-2">
            <p className="text-[11px] font-black uppercase tracking-[0.14em] text-teal-600 dark:text-teal-400">
              {lang === 'ar' ? greetingAr : greetingEn}
            </p>
            {/* Role identity chip */}
            <span className="inline-flex items-center gap-1.5 rounded-full border border-teal-500/20 bg-teal-500/8 px-2.5 py-0.5 text-[10px] font-bold text-teal-700 dark:border-teal-400/20 dark:bg-teal-400/10 dark:text-teal-300">
              {roleIcon}
              {t(`role.${roleKey}`)}
            </span>
            {/* Scope chip */}
            {scope?.label && (
              <span
                className={cn(
                  'inline-flex max-w-[16rem] items-center gap-1.5 rounded-full border px-2.5 py-0.5 text-[10px] font-bold',
                  TONE_STYLES[scope.tone ?? 'hospital'],
                )}
              >
                {scope.icon}
                <span className="truncate">{scope.label}</span>
              </span>
            )}
          </div>
          <h1 className="mt-1 truncate text-2xl font-black tracking-tight text-[#0f2744] dark:text-white sm:text-3xl">
            {displayName}
          </h1>
          {subtitle && (
            <p className="mt-1 text-xs leading-snug text-slate-500 dark:text-slate-400">{subtitle}</p>
          )}
        </div>

        <div className="flex shrink-0 items-center gap-3">
          {actions}
          {/* Brand mark watermark */}
          <span aria-hidden="true" className="hidden h-14 w-14 items-center justify-center rounded-2xl border border-teal-500/20 bg-teal-500/5 text-teal-500/80 dark:text-teal-400/70 sm:flex">
            <PulseOpsMark size={30} />
          </span>
        </div>
      </div>
    </section>
  );
}
