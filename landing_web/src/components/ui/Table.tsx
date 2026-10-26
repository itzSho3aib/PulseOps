import type { HTMLAttributes, ReactNode, TdHTMLAttributes, ThHTMLAttributes } from 'react';
import { cn } from '@/lib/utils';

export function Table({ className, ...rest }: HTMLAttributes<HTMLTableElement>) {
  return (
    <div className="w-full overflow-x-auto">
      <table className={cn('w-full min-w-[640px] border-collapse text-start text-sm', className)} {...rest} />
    </div>
  );
}

export function THead({ className, ...rest }: HTMLAttributes<HTMLTableSectionElement>) {
  return <thead className={cn('bg-slate-50/80 dark:bg-slate-800/40 text-slate-600 dark:text-slate-300 border-b border-slate-200/80 dark:border-slate-800', className)} {...rest} />;
}

export function TBody({ className, ...rest }: HTMLAttributes<HTMLTableSectionElement>) {
  return <tbody className={cn('divide-y divide-slate-100 dark:divide-slate-800/80', className)} {...rest} />;
}

export function TR({ className, ...rest }: HTMLAttributes<HTMLTableRowElement>) {
  return (
    <tr className={cn('transition-colors hover:bg-slate-50/80 dark:hover:bg-slate-800/50', className)} {...rest} />
  );
}

export function TH({ className, ...rest }: ThHTMLAttributes<HTMLTableCellElement>) {
  return (
    <th
      scope="col"
      className={cn(
        'whitespace-nowrap px-4 py-2.5 text-xs font-semibold uppercase tracking-wide text-slate-500 dark:text-slate-400',
        className,
      )}
      {...rest}
    />
  );
}

export function TD({ className, ...rest }: TdHTMLAttributes<HTMLTableCellElement>) {
  return <td className={cn('px-4 py-3 align-middle text-slate-700 dark:text-slate-200', className)} {...rest} />;
}

/**
 * Mobile counterpart for data tables: render each row as a touch-friendly
 * card. Standard composition:
 *
 *   <div className="hidden md:block"><Table>…</Table></div>
 *   <div className="md:hidden space-y-2">
 *     {rows.map(r => <TableRowCard title={…} subtitle={…} fields={[…]} action={…} />)}
 *   </div>
 */
export interface TableRowCardProps {
  title: string;
  /** Small line under the title (doctor, department…). */
  subtitle?: string;
  /** Compact key/value chips rendered between subtitle and trailing badge. */
  fields?: Array<{ label: string; value: string }>;
  /** Right-aligned status/badge slot. */
  badge?: ReactNode;
  /** Trailing action (View / Open). */
  action?: ReactNode;
  onClick?: () => void;
  className?: string;
}

export function TableRowCard({ title, subtitle, fields, badge, action, onClick, className }: TableRowCardProps) {
  const interactive = Boolean(onClick || action);
  return (
    <div
      onClick={onClick}
      role={onClick ? 'button' : undefined}
      tabIndex={onClick ? 0 : undefined}
      onKeyDown={onClick ? (e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); onClick(); } } : undefined}
      className={cn(
        'mobile-card-tap rounded-2xl border border-slate-200/80 bg-white/90 p-3.5 shadow-card backdrop-blur-xl transition-all dark:border-slate-800 dark:bg-[#101726]/90',
        interactive && 'cursor-pointer active:scale-[0.99] hover:border-teal-500/30 dark:hover:border-teal-400/30',
        className,
      )}
    >
      <div className="flex items-start justify-between gap-2">
        <div className="min-w-0">
          <p className="truncate text-sm font-bold text-slate-900 dark:text-white">{title}</p>
          {subtitle && <p className="mt-0.5 truncate text-xs text-slate-500 dark:text-slate-400">{subtitle}</p>}
        </div>
        {badge}
      </div>
      {fields && fields.length > 0 && (
        <div className="mt-2 flex flex-wrap gap-x-4 gap-y-1">
          {fields.map((f) => (
            <span key={f.label} className="text-[11px] text-slate-500 dark:text-slate-400">
              <span className="font-semibold text-slate-600 dark:text-slate-300">{f.label}</span>{' '}
              <span className="tabular-nums">{f.value}</span>
            </span>
          ))}
        </div>
      )}
      {action && <div className="mt-2.5 flex justify-end">{action}</div>}
    </div>
  );
}
