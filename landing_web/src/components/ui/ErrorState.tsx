import type { ReactNode } from 'react';
import { cn } from '@/lib/utils';
import { IconAlertCircle } from './icons';

export interface ErrorStateProps {
  title: string;
  description?: string;
  /** Retry action — renders a "try again" button when provided. */
  onRetry?: () => void;
  retryLabel?: string;
  icon?: ReactNode;
  className?: string;
}

/**
 * Unified error state for failed queries and unavailable features.
 * Tables/lists that fail to load must render this — never an empty state
 * (which lies to the user) and never an infinite skeleton.
 */
export function ErrorState({ title, description, onRetry, retryLabel, icon, className }: ErrorStateProps) {
  return (
    <div
      role="alert"
      className={cn(
        'flex animate-fade-in flex-col items-center justify-center px-6 py-12 text-center',
        className,
      )}
    >
      <div className="mb-3 flex h-12 w-12 items-center justify-center rounded-full bg-red-50 text-red-500 dark:bg-red-500/10 dark:text-red-400">
        {icon ?? <IconAlertCircle size={22} />}
      </div>
      <p className="text-sm font-semibold text-slate-700 dark:text-slate-200">{title}</p>
      {description && <p className="mt-1 max-w-sm text-xs leading-relaxed text-slate-500 dark:text-slate-400">{description}</p>}
      {onRetry && (
        <button
          type="button"
          onClick={onRetry}
          className="mt-4 inline-flex h-9 items-center gap-1.5 rounded-xl border border-teal-500/30 bg-teal-500/10 px-4 text-xs font-bold text-teal-700 transition-all hover:bg-teal-500/20 active:scale-95 dark:text-teal-300"
        >
          {retryLabel ?? '↻'}
        </button>
      )}
    </div>
  );
}
