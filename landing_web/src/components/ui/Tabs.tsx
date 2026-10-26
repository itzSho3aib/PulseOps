import { useId, useState, type ReactNode } from 'react';
import { cn } from '@/lib/utils';

export interface TabItem {
  id: string;
  label: string;
  content: ReactNode;
}

export function Tabs({ items, initial, className }: { items: TabItem[]; initial?: string; className?: string }) {
  const initialId = initial ?? items[0]?.id;
  const [active, setActive] = useState<string | undefined>(initialId);
  const baseId = useId();
  const current = active && items.some((i) => i.id === active) ? active : initialId;

  return (
    <div className={className}>
      <div role="tablist" className="no-scrollbar flex gap-1 overflow-x-auto border-b border-slate-200 dark:border-slate-800 dark:border-slate-700">
        {items.map((item) => {
          const selected = item.id === current;
          return (
            <button
              key={item.id}
              role="tab"
              id={`${baseId}-tab-${item.id}`}
              aria-selected={selected}
              aria-controls={`${baseId}-panel-${item.id}`}
              onClick={() => setActive(item.id)}
              className={cn(
                'whitespace-nowrap border-b-2 px-3.5 py-2.5 text-sm font-medium transition-colors',
                selected
                  ? 'border-primary-600 text-primary-700 dark:text-primary-300 dark:border-primary-400 dark:text-primary-300'
                  : 'border-transparent text-slate-500 dark:text-slate-400 hover:text-slate-700 hover:border-slate-300 dark:text-slate-400 dark:hover:text-slate-200 dark:hover:border-slate-600',
              )}
            >
              {item.label}
            </button>
          );
        })}
      </div>
      {items.map((item) => (
        <div
          key={item.id}
          role="tabpanel"
          id={`${baseId}-panel-${item.id}`}
          aria-labelledby={`${baseId}-tab-${item.id}`}
          hidden={item.id !== current}
          className="pt-4"
        >
          {item.id === current && item.content}
        </div>
      ))}
    </div>
  );
}
