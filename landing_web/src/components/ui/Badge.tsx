import type { HTMLAttributes } from 'react';
import { cn } from '@/lib/utils';

export type BadgeVariant =
  | 'gray'
  | 'teal'
  | 'green'
  | 'amber'
  | 'red'
  | 'blue'
  | 'violet'
  | 'sky'
  | 'rose'
  | 'indigo';

const variants: Record<BadgeVariant, string> = {
  gray: 'bg-slate-100 dark:bg-slate-800/80 text-slate-700 dark:text-slate-200 ring-slate-200/80 dark:ring-slate-700',
  teal: 'bg-primary-50 dark:bg-primary-500/15 text-primary-700 dark:text-primary-300 ring-primary-200/80 dark:ring-primary-500/30',
  green: 'bg-emerald-50 dark:bg-emerald-500/15 text-emerald-700 dark:text-emerald-300 ring-emerald-200/80 dark:ring-emerald-500/30',
  amber: 'bg-amber-50 dark:bg-amber-500/15 text-amber-700 dark:text-amber-300 ring-amber-200/80 dark:ring-amber-500/30',
  red: 'bg-red-50 dark:bg-red-500/15 text-red-700 dark:text-red-300 ring-red-200/80 dark:ring-red-500/30',
  blue: 'bg-blue-50 dark:bg-blue-500/15 text-blue-700 dark:text-blue-300 ring-blue-200/80 dark:ring-blue-500/30',
  violet: 'bg-violet-50 dark:bg-violet-500/15 text-violet-700 dark:text-violet-300 ring-violet-200/80 dark:ring-violet-500/30',
  sky: 'bg-sky-50 dark:bg-sky-500/15 text-sky-700 dark:text-sky-300 ring-sky-200/80 dark:ring-sky-500/30',
  rose: 'bg-rose-50 dark:bg-rose-500/15 text-rose-700 dark:text-rose-300 ring-rose-200/80 dark:ring-rose-500/30',
  indigo: 'bg-indigo-50 dark:bg-indigo-500/15 text-indigo-700 dark:text-indigo-300 ring-indigo-200/80 dark:ring-indigo-500/30',
};

export interface BadgeProps extends HTMLAttributes<HTMLSpanElement> {
  variant?: BadgeVariant;
  dot?: boolean;
  /** Animate the dot with a subtle pulse (e.g. live queue indicators). */
  pulse?: boolean;
}

export function Badge({ variant = 'gray', dot = false, pulse = false, className, children, ...rest }: BadgeProps) {
  return (
    <span
      className={cn(
        'inline-flex items-center gap-1.5 rounded-full px-2.5 py-0.5 text-[11px] font-semibold ring-1 ring-inset shadow-xs transition-colors',
        variants[variant],
        className,
      )}
      {...rest}
    >
      {dot && (
        <span
          className={cn(
            'h-1.5 w-1.5 rounded-full bg-current opacity-80',
            pulse && 'animate-pulse-soft motion-reduce:animate-none',
          )}
        />
      )}
      {children}
    </span>
  );
}
