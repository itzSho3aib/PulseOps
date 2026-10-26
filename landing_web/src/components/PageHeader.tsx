import type { ReactNode } from 'react';
import { cn } from '@/lib/utils';

export interface PageHeaderProps {
  title: string;
  description?: string;
  actions?: ReactNode;
  className?: string;
}

export function PageHeader({ title, description, actions, className }: PageHeaderProps) {
  return (
    <div className={cn('mb-7 flex flex-wrap items-start justify-between gap-x-4 gap-y-3', className)}>
      <div className="min-w-0 flex-1 basis-52 border-s-2 border-teal-500 ps-3.5">
        <h1 className="truncate text-2xl font-bold tracking-tight text-slate-900 dark:text-white sm:text-[1.65rem]">
          {title}
        </h1>
        {description && (
          <p className="mt-1 line-clamp-2 break-words text-sm text-slate-500 dark:text-slate-400">{description}</p>
        )}
      </div>
      {actions && <div className="flex w-full flex-wrap items-center gap-2 sm:w-auto sm:max-w-full">{actions}</div>}
    </div>
  );
}
