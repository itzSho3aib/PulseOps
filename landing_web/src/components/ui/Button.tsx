import { forwardRef, type ButtonHTMLAttributes, type ReactNode } from 'react';
import { cn } from '@/lib/utils';
import { IconLoader } from './icons';

type Variant = 'primary' | 'secondary' | 'danger' | 'ghost' | 'subtle';
type Size = 'sm' | 'md' | 'lg' | 'xl' | 'icon';

export interface ButtonProps extends ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: Variant;
  size?: Size;
  loading?: boolean;
  children?: ReactNode;
}

const variantClasses: Record<Variant, string> = {
  primary:
    'bg-gradient-to-r from-teal-500 via-primary-600 to-cyan-500 text-white shadow-[0_4px_16px_rgba(20,184,166,0.35),inset_0_1px_1px_rgba(255,255,255,0.4)] hover:shadow-[0_6px_22px_rgba(20,184,166,0.5),inset_0_1px_1.5px_rgba(255,255,255,0.6)] hover:brightness-105 active:scale-[0.98] border border-white/20',
  secondary:
    'bg-white/70 dark:bg-slate-900/60 backdrop-blur-xl text-slate-800 dark:text-slate-100 border border-slate-300/80 dark:border-white/10 hover:bg-white/95 dark:hover:bg-slate-800/90 shadow-[0_2px_8px_rgba(0,0,0,0.04),inset_0_1px_0_rgba(255,255,255,0.9)] dark:shadow-[0_4px_15px_rgba(0,0,0,0.4),inset_0_1px_0_rgba(255,255,255,0.15)] active:scale-[0.98]',
  danger:
    'bg-gradient-to-r from-red-600 to-rose-600 text-white hover:brightness-105 shadow-[0_4px_16px_rgba(239,68,68,0.35),inset_0_1px_1px_rgba(255,255,255,0.3)] active:scale-[0.98] border border-white/20',
  ghost:
    'text-slate-600 dark:text-slate-300 hover:bg-slate-200/60 dark:hover:bg-slate-800/60 hover:text-slate-900 dark:hover:text-slate-100 active:scale-[0.98]',
  subtle:
    'bg-teal-500/15 dark:bg-teal-500/20 text-teal-700 dark:text-teal-300 hover:bg-teal-500/25 dark:hover:bg-teal-500/30 border border-teal-500/25 active:scale-[0.98]',
};

const sizeClasses: Record<Size, string> = {
  sm: 'h-8 px-3 text-xs gap-1.5',
  md: 'h-11 px-4 text-sm gap-2',
  lg: 'h-12 px-6 text-sm gap-2',
  xl: 'h-12 px-6 text-base gap-2',
  icon: 'h-11 w-11 p-0 justify-center',
};

export const Button = forwardRef<HTMLButtonElement, ButtonProps>(function Button(
  { variant = 'primary', size = 'md', loading = false, className, disabled, children, ...rest },
  ref,
) {
  return (
    <button
      ref={ref}
      disabled={disabled || loading}
      className={cn(
        'inline-flex items-center justify-center rounded-xl font-semibold transition-all duration-150 active:scale-[.97]',
        'focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2',
        'disabled:opacity-50 disabled:pointer-events-none whitespace-nowrap',
        variantClasses[variant],
        sizeClasses[size],
        className,
      )}
      {...rest}
    >
      {loading && <IconLoader size={size === 'sm' ? 13 : 15} />}
      {children}
    </button>
  );
});
