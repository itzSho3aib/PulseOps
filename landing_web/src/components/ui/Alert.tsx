import type { ReactNode } from 'react';
import { cn } from '@/lib/utils';
import { IconAlertCircle, IconAlertTriangle, IconCheckCircle, IconInfo } from './icons';

type AlertVariant = 'info' | 'success' | 'warning' | 'danger' | 'emergency';

const styles: Record<AlertVariant, { box: string; icon: ReactNode }> = {
  info: {
    box: 'border-blue-200 dark:border-blue-500/30 bg-blue-50/80 dark:bg-blue-500/10 text-blue-900 dark:text-blue-200',
    icon: <IconInfo size={18} className="text-blue-600 dark:text-blue-400" />,
  },
  success: {
    box: 'border-emerald-200 dark:border-emerald-500/30 bg-emerald-50/80 dark:bg-emerald-500/10 text-emerald-900 dark:text-emerald-200',
    icon: <IconCheckCircle size={18} className="text-emerald-600 dark:text-emerald-400" />,
  },
  warning: {
    box: 'border-amber-200 dark:border-amber-500/30 bg-amber-50/80 dark:bg-amber-500/10 text-amber-900 dark:text-amber-200',
    icon: <IconAlertTriangle size={18} className="text-amber-600 dark:text-amber-400" />,
  },
  danger: {
    box: 'border-red-200 dark:border-red-500/30 bg-red-50/80 dark:bg-red-500/10 text-red-900 dark:text-red-200',
    icon: <IconAlertCircle size={18} className="text-red-600 dark:text-red-400" />,
  },
  emergency: {
    box: 'border-red-300 dark:border-red-500 bg-red-600 text-white shadow-md shadow-red-600/25',
    icon: <IconAlertTriangle size={18} className="text-white animate-pulse" />,
  },
};

export interface AlertProps {
  variant?: AlertVariant;
  title?: string;
  children: ReactNode;
  className?: string;
}

export function Alert({ variant = 'info', title, children, className }: AlertProps) {
  const s = styles[variant];
  return (
    <div
      role="alert"
      className={cn(
        'flex animate-fade-in-up gap-3 rounded-xl border px-4 py-3 shadow-sm motion-reduce:animate-none',
        s.box,
        className,
      )}
    >
      <span className="mt-0.5 shrink-0">{s.icon}</span>
      <div className="min-w-0">
        {title && <p className="text-sm font-semibold">{title}</p>}
        <div className={cn('text-sm leading-relaxed', title && 'mt-0.5')}>{children}</div>
      </div>
    </div>
  );
}
