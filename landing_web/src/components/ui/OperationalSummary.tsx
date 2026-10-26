import { useState, type ReactNode } from 'react';
import { Card } from './Card';
import { Skeleton } from './Skeleton';
import { cn } from '@/lib/utils';
import { IconChevronDown } from './icons';

export interface SummaryMetric {
  label: string;
  value: number | string;
  icon?: ReactNode;
  tone?: 'default' | 'good' | 'warning' | 'critical' | 'info';
  loading?: boolean;
}

export interface OperationalSummaryProps {
  /** Short heading, e.g. "Hospital Status" or "Department Status". */
  title: string;
  metrics: SummaryMetric[];
  /** Optional slot for a "View details" link/button under the metrics. */
  action?: ReactNode;
  /** Metrics hidden behind the expandable "View details" section. */
  extraMetrics?: SummaryMetric[];
  className?: string;
}

const toneClasses: Record<NonNullable<SummaryMetric['tone']>, string> = {
  default: 'text-slate-900 dark:text-white',
  good: 'text-emerald-600 dark:text-emerald-400',
  warning: 'text-amber-600 dark:text-amber-400',
  critical: 'text-red-600 dark:text-red-400',
  info: 'text-cyan-600 dark:text-cyan-400',
};

function MetricRow({ metric }: { metric: SummaryMetric }) {
  return (
    <div className="flex items-center justify-between gap-3 py-2">
      <span className="flex min-w-0 items-center gap-2 text-xs font-medium text-slate-500 dark:text-slate-400">
        {metric.icon && <span className="shrink-0 text-slate-400 dark:text-slate-500">{metric.icon}</span>}
        <span className="truncate">{metric.label}</span>
      </span>
      {metric.loading ? (
        <Skeleton className="h-4 w-12" />
      ) : (
        <span className={cn('shrink-0 text-sm font-bold tabular-nums', toneClasses[metric.tone ?? 'default'])}>
          {metric.value}
        </span>
      )}
    </div>
  );
}

/**
 * Mobile-first KPI consolidation. Instead of a grid of tiny stat cards,
 * phones get one calm "Operational Summary" card with expandable metrics.
 * On md+ screens render nothing (parent decides; desktop keeps the grid).
 */
export function OperationalSummary({ title, metrics, extraMetrics, action, className }: OperationalSummaryProps) {
  const [expanded, setExpanded] = useState(false);
  if (metrics.length === 0) return null;

  return (
    <Card className={cn('md:hidden', className)}>
      <div className="px-4 py-3.5">
        <p className="text-[11px] font-bold uppercase tracking-wider text-teal-600 dark:text-teal-400">{title}</p>
        <div className="mt-1 divide-y divide-slate-100 dark:divide-slate-800/70">
          {metrics.map((m) => (
            <MetricRow key={m.label} metric={m} />
          ))}
          {expanded && extraMetrics?.map((m) => <MetricRow key={m.label} metric={m} />)}
        </div>

        <div className="mt-2 flex items-center justify-between gap-2">
          {extraMetrics && extraMetrics.length > 0 && (
            <button
              type="button"
              onClick={() => setExpanded((e) => !e)}
              aria-expanded={expanded}
              className="flex min-h-11 items-center gap-1 text-xs font-bold text-teal-600 active:scale-95 dark:text-teal-400"
            >
              {expanded ? '−' : '+'}
              <IconChevronDown size={13} className={cn('transition-transform', expanded && 'rotate-180')} />
            </button>
          )}
          {action}
        </div>
      </div>
    </Card>
  );
}
