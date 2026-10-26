import type { ReactNode } from 'react';
import { cn } from '@/lib/utils';

/**
 * Tiny entrance wrapper: fades/slides its content in on mount.
 * Direction-aware: slides in from the inline "start" side by default;
 * pass direction="end" to enter from the inline end (e.g. toasts).
 */
export function FadeIn({
  children,
  className,
  direction = 'up',
  delay = 0,
}: {
  children: ReactNode;
  className?: string;
  direction?: 'up' | 'start' | 'end' | 'none';
  delay?: number;
}) {
  const animClass =
    direction === 'up'
      ? 'animate-fade-in-up'
      : direction === 'none'
        ? 'animate-fade-in'
        : direction === 'start'
          ? 'ltr:animate-slide-in-start rtl:animate-slide-in-end'
          : 'ltr:animate-slide-in-end rtl:animate-slide-in-start';
  return (
    <div className={cn(animClass, className)} style={delay ? { animationDelay: `${delay}ms` } : undefined}>
      {children}
    </div>
  );
}
