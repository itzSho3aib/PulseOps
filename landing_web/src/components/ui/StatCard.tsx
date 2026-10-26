import type { ReactNode } from 'react';
import { Card, CardContent } from './Card';
import { Skeleton } from './Skeleton';
import { cn } from '@/lib/utils';

export interface StatCardProps {
  label: string;
  value: number | string;
  loading?: boolean;
  icon?: ReactNode;
  subtext?: string;
  className?: string;
}

export function StatCard({ label, value, loading, icon, subtext, className }: StatCardProps) {
  return (
    <Card className={cn('rounded-2xl border-slate-200/80 dark:border-slate-800 shadow-sm', className)}>
      <CardContent className="p-4 sm:p-5">
        <div className="flex items-center justify-between gap-2">
          <p className="text-xs font-semibold text-slate-500 dark:text-slate-400">{label}</p>
          {icon && <span className="shrink-0">{icon}</span>}
        </div>
        <div className="mt-2 flex items-baseline gap-2">
          {loading ? (
            <Skeleton className="h-8 w-16 rounded-lg" />
          ) : (
            <p className="text-2xl sm:text-3xl font-black text-slate-900 dark:text-white tracking-tight">{value}</p>
          )}
        </div>
        {subtext && <p className="mt-1 text-[11px] text-slate-400 dark:text-slate-500">{subtext}</p>}
      </CardContent>
    </Card>
  );
}
