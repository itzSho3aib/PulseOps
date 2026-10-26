import type { ReactNode } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '@/auth/AuthContext';
import { Skeleton } from '@/components/ui/Skeleton';
import { IconAlertCircle, IconAlertTriangle, IconChevronRight, IconInfo, IconCheckCircle } from '@/components/ui/icons';
import { useLang, useT } from '@/i18n';
import { localizeDepartment } from '@/i18n/helpers';
import { cn } from '@/lib/utils';
import type { DeptSnapshot, FlowSnapshot, LoadLevel } from '@/hooks/useOpsSnapshot';

export type Tone = 'teal' | 'blue' | 'violet' | 'amber' | 'rose' | 'emerald' | 'slate';

const TONE_ICON: Record<Tone, string> = {
  teal: 'bg-teal-500/12 text-teal-600 dark:text-teal-300',
  blue: 'bg-blue-500/12 text-blue-600 dark:text-blue-300',
  violet: 'bg-violet-500/12 text-violet-600 dark:text-violet-300',
  amber: 'bg-amber-500/14 text-amber-600 dark:text-amber-300',
  rose: 'bg-rose-500/12 text-rose-600 dark:text-rose-300',
  emerald: 'bg-emerald-500/12 text-emerald-600 dark:text-emerald-300',
  slate: 'bg-slate-500/10 text-slate-600 dark:text-slate-300',
};
const TONE_STROKE: Record<Tone, string> = {
  teal: '#14b8a6', blue: '#3b82f6', violet: '#8b5cf6', amber: '#f59e0b',
  rose: '#f43f5e', emerald: '#10b981', slate: '#94a3b8',
};
const TONE_BAR: Record<Tone, string> = {
  teal: 'bg-teal-500', blue: 'bg-blue-500', violet: 'bg-violet-500', amber: 'bg-amber-500',
  rose: 'bg-rose-500', emerald: 'bg-emerald-500', slate: 'bg-slate-400',
};

/** Renders children only when the user holds ANY of the given permissions. */
export function Can({ perm, children }: { perm: string | string[]; children: ReactNode }) {
  const { hasPermission } = useAuth();
  const list = Array.isArray(perm) ? perm : [perm];
  return list.some((p) => hasPermission(p)) ? <>{children}</> : null;
}

export function Panel({
  title, subtitle, action, children, className, bodyClassName,
}: {
  title?: ReactNode; subtitle?: ReactNode; action?: ReactNode; children: ReactNode;
  className?: string; bodyClassName?: string;
}) {
  return (
    <section
      className={cn(
        'relative min-w-0 rounded-2xl border border-slate-200/70 bg-white/80 shadow-[0_1px_2px_rgba(15,23,42,0.04),0_8px_24px_-12px_rgba(15,23,42,0.12)] backdrop-blur-xl',
        'dark:border-white/[0.07] dark:bg-slate-900/55 dark:shadow-[0_8px_30px_-14px_rgba(0,0,0,0.6)]',
        className,
      )}
    >
      {(title || action) && (
        <header className="flex items-start justify-between gap-3 px-4 pb-1 pt-4 sm:px-5">
          <div className="min-w-0">
            {title && <h2 className="truncate text-[15px] font-extrabold tracking-tight text-slate-900 dark:text-white">{title}</h2>}
            {subtitle && <p className="mt-0.5 text-xs text-slate-500 dark:text-slate-400">{subtitle}</p>}
          </div>
          {action && <div className="shrink-0">{action}</div>}
        </header>
      )}
      <div className={cn('px-4 pb-4 pt-3 sm:px-5', bodyClassName)}>{children}</div>
    </section>
  );
}

export function Kpi({
  label, value, hint, icon, tone = 'teal', loading, trend,
}: {
  label: string; value: ReactNode; hint?: ReactNode; icon: ReactNode; tone?: Tone; loading?: boolean;
  trend?: { text: string; good: boolean } | null;
}) {
  return (
    <div
      className={cn(
        'flex min-w-0 items-center gap-3 rounded-2xl border border-slate-200/70 bg-white/80 p-3.5 backdrop-blur-xl sm:gap-4 sm:p-4',
        'shadow-[0_1px_2px_rgba(15,23,42,0.04),0_8px_24px_-14px_rgba(15,23,42,0.14)]',
        'dark:border-white/[0.07] dark:bg-slate-900/55',
      )}
    >
      <span className={cn('flex h-11 w-11 shrink-0 items-center justify-center rounded-xl sm:h-12 sm:w-12', TONE_ICON[tone])}>
        {icon}
      </span>
      <div className="min-w-0 flex-1">
        <p className="truncate text-xs font-semibold text-slate-500 dark:text-slate-400">{label}</p>
        {loading ? (
          <Skeleton className="mt-1.5 h-7 w-16 rounded-lg" />
        ) : (
          <p className="mt-0.5 flex items-baseline gap-2">
            <span className="text-2xl font-black tabular-nums tracking-tight text-slate-900 dark:text-white sm:text-[28px]">{value}</span>
            {trend && (
              <span className={cn('text-[11px] font-bold', trend.good ? 'text-emerald-600 dark:text-emerald-400' : 'text-rose-600 dark:text-rose-400')}>
                {trend.text}
              </span>
            )}
          </p>
        )}
        {hint && <p className="mt-0.5 truncate text-[11px] text-slate-400 dark:text-slate-500">{hint}</p>}
      </div>
    </div>
  );
}

export function Sparkline({ data, tone = 'teal', className }: { data: number[]; tone?: Tone; className?: string }) {
  const w = 120, h = 34, pad = 3;
  const max = Math.max(1, ...data);
  const step = data.length > 1 ? (w - pad * 2) / (data.length - 1) : 0;
  const pts = data.map((v, i) => [pad + i * step, h - pad - (v / max) * (h - pad * 2)] as const);
  const line = pts.map(([x, y], i) => `${i ? 'L' : 'M'}${x.toFixed(1)},${y.toFixed(1)}`).join(' ');
  const area = `${line} L${(pad + (data.length - 1) * step).toFixed(1)},${h} L${pad},${h} Z`;
  const color = TONE_STROKE[tone];
  const id = `sp-${tone}-${data.join('-')}`;
  return (
    <svg viewBox={`0 0 ${w} ${h}`} className={cn('h-9 w-full', className)} preserveAspectRatio="none" aria-hidden="true">
      <defs>
        <linearGradient id={id} x1="0" x2="0" y1="0" y2="1">
          <stop offset="0%" stopColor={color} stopOpacity="0.28" />
          <stop offset="100%" stopColor={color} stopOpacity="0" />
        </linearGradient>
      </defs>
      <path d={area} fill={`url(#${id})`} />
      <path d={line} fill="none" stroke={color} strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}

const LEVEL_TONE: Record<LoadLevel, Tone> = { normal: 'emerald', elevated: 'amber', high: 'rose' };

export function LevelPill({ level }: { level: LoadLevel }) {
  const { lang } = useLang();
  const ar = lang === 'ar';
  const label = { normal: ar ? 'طبيعي' : 'Normal', elevated: ar ? 'مرتفع' : 'Elevated', high: ar ? 'ضغط عالي' : 'High load' }[level];
  const tone = LEVEL_TONE[level];
  return (
    <span className="inline-flex items-center gap-1 text-[11px] font-bold">
      <span className={cn('h-1.5 w-1.5 rounded-full', TONE_BAR[tone])} />
      <span className={cn(level === 'normal' ? 'text-emerald-600 dark:text-emerald-400' : level === 'elevated' ? 'text-amber-600 dark:text-amber-400' : 'text-rose-600 dark:text-rose-400')}>
        {label}
      </span>
    </span>
  );
}

export function DeptCard({ dept, to }: { dept: DeptSnapshot; to?: string }) {
  const t = useT();
  const { lang } = useLang();
  const ar = lang === 'ar';
  const tone = LEVEL_TONE[dept.level];
  const name = localizeDepartment(dept.name, t) || dept.name;
  const body = (
    <div
      className={cn(
        'h-full rounded-2xl border border-slate-200/70 bg-white/70 p-3.5 transition-all',
        'hover:-translate-y-0.5 hover:border-teal-500/30 hover:shadow-md',
        'dark:border-white/[0.07] dark:bg-slate-900/50 dark:hover:border-teal-400/25',
      )}
    >
      <div className="flex items-center gap-2.5">
        <span className={cn('flex h-9 w-9 shrink-0 items-center justify-center rounded-full text-[13px] font-black', TONE_ICON[tone])}>
          {name.slice(0, 1)}
        </span>
        <div className="min-w-0">
          <p className="truncate text-[13px] font-extrabold text-slate-900 dark:text-white">{name}</p>
          <LevelPill level={dept.level} />
        </div>
      </div>
      <div className="mt-3 flex items-end justify-between gap-2">
        <div>
          <p className="text-[11px] font-medium text-slate-400">{ar ? 'في الانتظار' : 'Waiting'}</p>
          <p className="text-3xl font-black leading-none tabular-nums text-slate-900 dark:text-white">{dept.waiting}</p>
        </div>
        <div className="w-20 shrink-0"><Sparkline data={dept.series} tone={tone === 'emerald' ? 'teal' : tone} /></div>
      </div>
      <dl className="mt-3 grid grid-cols-2 gap-2 border-t border-slate-100 pt-2.5 text-[11px] dark:border-white/5">
        <div>
          <dt className="text-slate-400">{ar ? 'متوسط الانتظار' : 'Avg wait'}</dt>
          <dd className="font-extrabold tabular-nums text-slate-800 dark:text-slate-100">
            {dept.avgWaitMin != null ? `${dept.avgWaitMin} ${ar ? 'د' : 'min'}` : '—'}
          </dd>
        </div>
        <div>
          <dt className="text-slate-400">{ar ? 'أطباء متاحون' : 'Doctors on duty'}</dt>
          <dd className="font-extrabold tabular-nums text-slate-800 dark:text-slate-100">{dept.staffOnDuty}</dd>
        </div>
      </dl>
    </div>
  );
  return to ? <Link to={to} className="block h-full">{body}</Link> : body;
}

/** The patient's journey today as a connected strip: expected → waiting → in consultation → done. */
export function FlowStrip({ flow, loading, compactLabels }: { flow: FlowSnapshot; loading?: boolean; compactLabels?: boolean }) {
  const { lang } = useLang();
  const ar = lang === 'ar';
  const total = Math.max(1, flow.total);
  const stages: Array<{ key: string; label: string; value: number; tone: Tone; sub?: string }> = [
    { key: 'expected', label: ar ? 'متوقع وصولهم' : 'Expected', value: flow.expected, tone: 'blue' },
    { key: 'late', label: ar ? 'متأخرون' : 'Running late', value: flow.late, tone: 'amber', sub: ar ? 'لم يحضروا بعد' : 'not arrived' },
    { key: 'waiting', label: ar ? 'في الانتظار' : 'Waiting', value: flow.waiting, tone: 'violet' },
    { key: 'consult', label: ar ? 'في الكشف' : 'In consultation', value: flow.inConsultation, tone: 'teal' },
    { key: 'done', label: ar ? 'تم الكشف' : 'Completed', value: flow.completed, tone: 'emerald' },
  ];
  return (
    <div className="grid grid-cols-2 gap-2.5 sm:grid-cols-3 lg:grid-cols-5">
      {stages.map((s, i) => (
        <div
          key={s.key}
          className={cn(
            'relative rounded-2xl border border-slate-200/70 bg-white/70 p-3 dark:border-white/[0.07] dark:bg-slate-900/50',
            i === 4 && 'col-span-2 sm:col-span-1',
          )}
        >
          <p className={cn('truncate text-[11px] font-bold', compactLabels && 'text-[10px]', 'text-slate-500 dark:text-slate-400')}>{s.label}</p>
          {loading ? (
            <Skeleton className="mt-1.5 h-7 w-12 rounded-lg" />
          ) : (
            <p className="mt-1 text-2xl font-black tabular-nums text-slate-900 dark:text-white">{s.value}</p>
          )}
          <div className="mt-2 h-1.5 overflow-hidden rounded-full bg-slate-100 dark:bg-white/10">
            <div className={cn('h-full rounded-full transition-all', TONE_BAR[s.tone])} style={{ width: `${Math.round((s.value / total) * 100)}%` }} />
          </div>
          {s.sub && <p className="mt-1 truncate text-[10px] text-slate-400">{s.sub}</p>}
        </div>
      ))}
    </div>
  );
}

export interface InsightItem {
  id: string;
  tone: 'critical' | 'warning' | 'info' | 'good';
  title: string;
  text?: string;
  meta?: string;
  to?: string;
}

const INSIGHT_STYLE = {
  critical: { icon: <IconAlertCircle size={16} />, cls: 'bg-rose-500/12 text-rose-600 dark:text-rose-300', title: 'text-rose-700 dark:text-rose-300' },
  warning: { icon: <IconAlertTriangle size={16} />, cls: 'bg-amber-500/14 text-amber-600 dark:text-amber-300', title: 'text-amber-700 dark:text-amber-300' },
  info: { icon: <IconInfo size={16} />, cls: 'bg-blue-500/12 text-blue-600 dark:text-blue-300', title: 'text-slate-900 dark:text-white' },
  good: { icon: <IconCheckCircle size={16} />, cls: 'bg-emerald-500/12 text-emerald-600 dark:text-emerald-300', title: 'text-slate-900 dark:text-white' },
} as const;

export function InsightList({ items, empty }: { items: InsightItem[]; empty: string }) {
  if (items.length === 0) {
    return <p className="py-6 text-center text-xs text-slate-400 dark:text-slate-500">{empty}</p>;
  }
  return (
    <ul className="divide-y divide-slate-100 dark:divide-white/5">
      {items.map((it) => {
        const s = INSIGHT_STYLE[it.tone];
        const inner = (
          <div className="flex items-start gap-3 py-3">
            <span className={cn('mt-0.5 flex h-8 w-8 shrink-0 items-center justify-center rounded-full', s.cls)}>{s.icon}</span>
            <div className="min-w-0 flex-1">
              <div className="flex items-start justify-between gap-2">
                <p className={cn('text-[13px] font-extrabold leading-snug', s.title)}>{it.title}</p>
                {it.meta && <span className="shrink-0 text-[10px] text-slate-400">{it.meta}</span>}
              </div>
              {it.text && <p className="mt-0.5 text-xs leading-relaxed text-slate-500 dark:text-slate-400">{it.text}</p>}
            </div>
          </div>
        );
        return (
          <li key={it.id}>
            {it.to ? <Link to={it.to} className="block rounded-lg transition-colors hover:bg-slate-50/70 dark:hover:bg-white/[0.03]">{inner}</Link> : inner}
          </li>
        );
      })}
    </ul>
  );
}

export interface QuickAction {
  key: string;
  label: string;
  icon: ReactNode;
  to?: string;
  onClick?: () => void;
  /** Hidden unless the user holds one of these permissions. */
  perm?: string | string[];
  primary?: boolean;
}

export function QuickActions({ actions, columns = 1 }: { actions: QuickAction[]; columns?: 1 | 2 }) {
  const { hasPermission } = useAuth();
  const visible = actions.filter((a) => {
    if (!a.perm) return true;
    return (Array.isArray(a.perm) ? a.perm : [a.perm]).some((p) => hasPermission(p));
  });
  if (visible.length === 0) return null;
  const cls = (primary?: boolean) =>
    cn(
      'group flex min-h-11 w-full items-center justify-between gap-2 rounded-xl border px-3.5 text-xs font-bold transition-all active:scale-[0.99]',
      primary
        ? 'border-transparent bg-gradient-to-r from-teal-500 to-cyan-500 text-white shadow-[0_6px_18px_-6px_rgba(20,184,166,0.6)] hover:brightness-105'
        : 'border-slate-200/70 bg-slate-50/60 text-slate-700 hover:border-teal-500/30 hover:bg-teal-500/5 dark:border-white/[0.07] dark:bg-white/[0.03] dark:text-slate-200',
    );
  return (
    <div className={cn('grid gap-2', columns === 2 && 'sm:grid-cols-2')}>
      {visible.map((a) => {
        const content = (
          <>
            <span className="flex items-center gap-2">
              <span className={a.primary ? '' : 'text-teal-600 dark:text-teal-400'}>{a.icon}</span>
              {a.label}
            </span>
            <IconChevronRight size={14} className="opacity-50 rtl:rotate-180" />
          </>
        );
        return a.to ? (
          <Link key={a.key} to={a.to} className={cls(a.primary)}>{content}</Link>
        ) : (
          <button key={a.key} type="button" onClick={a.onClick} className={cls(a.primary)}>{content}</button>
        );
      })}
    </div>
  );
}

export function SectionTitle({ children }: { children: ReactNode }) {
  return <h2 className="mb-2.5 text-xs font-bold uppercase tracking-wider text-slate-500 dark:text-slate-400">{children}</h2>;
}
