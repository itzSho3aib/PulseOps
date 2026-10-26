import React from 'react';
import { cn } from '@/lib/utils';

export interface PulseOpsLogoProps extends React.SVGProps<SVGSVGElement> {
  size?: number;
  className?: string;
  glow?: boolean;
}

/**
 * The Official PulseOps Brand Mark (Cross + 'P' + Pulse ECG line + Dot).
 * Directly crafted from the PulseOps Master Brand Identity.
 */
export function PulseOpsMark({ size = 36, className, glow = true, ...props }: PulseOpsLogoProps) {
  const gradientId = React.useId();
  const filterId = React.useId();

  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 120 120"
      fill="none"
      xmlns="http://www.w3.org/2000/svg"
      className={cn('shrink-0 select-none', className)}
      aria-hidden="true"
      {...props}
    >
      <defs>
        {/* Main 3D P-Loop Gradient: Blue to Cyan/Teal */}
        <linearGradient id={`${gradientId}-p`} x1="20" y1="10" x2="110" y2="100" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stopColor="#1e40af" />
          <stop offset="25%" stopColor="#2563eb" />
          <stop offset="60%" stopColor="#0ea5e9" />
          <stop offset="100%" stopColor="#06b6d4" />
        </linearGradient>

        {/* Medical Cross Body Gradient */}
        <linearGradient id={`${gradientId}-cross`} x1="10" y1="40" x2="80" y2="110" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stopColor="#0891b2" />
          <stop offset="45%" stopColor="#0d9488" />
          <stop offset="100%" stopColor="#059669" />
        </linearGradient>

        {/* Subtle Ambient Glow */}
        {glow && (
          <filter id={filterId} x="-20%" y="-20%" width="140%" height="140%">
            <feGaussianBlur in="SourceGraphic" stdDeviation="3" result="blur" />
            <feMerge>
              <feMergeNode in="blur" opacity="0.4" />
              <feMergeNode in="SourceGraphic" />
            </feMerge>
          </filter>
        )}
      </defs>

      <g filter={glow ? `url(#${filterId})` : undefined}>
        {/* Top/Right Sweeping P-Loop */}
        <path
          d="M48 10 H82 C98.5 10 112 23.5 112 40 C112 56.5 98.5 70 82 70 H64 V52 H80 C86.6 52 92 46.6 92 40 C92 33.4 86.6 28 80 28 H48 V10 Z"
          fill={`url(#${gradientId}-p)`}
        />

        {/* The Medical Cross Body (Left Arm, Bottom Leg, and Base) */}
        <path
          d="M48 20 H68 V42 H90 C95.5 42 100 46.5 100 52 C100 57.5 95.5 62 90 62 H68 V96 C68 101.5 63.5 106 58 106 C52.5 106 48 101.5 48 96 V62 H26 C20.5 62 16 57.5 16 52 C16 46.5 20.5 42 26 42 H48 V20 Z"
          fill={`url(#${gradientId}-cross)`}
        />

        {/* Crisp ECG Pulse Heartbeat Line with End Node */}
        <path
          d="M 12 52 H 34 L 41 38 L 51 68 L 59 44 L 64 52 H 84"
          stroke="#ffffff"
          strokeWidth="5"
          strokeLinecap="round"
          strokeLinejoin="round"
        />

        {/* ECG Node Dot */}
        <circle cx="86" cy="52" r="5" fill="#ffffff" />
      </g>
    </svg>
  );
}

export interface PulseOpsLogoFullProps {
  size?: 'sm' | 'md' | 'lg' | 'xl';
  showSubtitle?: boolean;
  className?: string;
  theme?: 'dark' | 'light' | 'auto';
}

/**
 * The Full PulseOps Logo with typography and subtitle.
 */
export function PulseOpsLogo({
  size = 'md',
  showSubtitle = true,
  className,
  theme = 'auto',
}: PulseOpsLogoFullProps) {
  const markSizes = {
    sm: 28,
    md: 38,
    lg: 48,
    xl: 64,
  };

  const textSizes = {
    sm: 'text-base',
    md: 'text-xl',
    lg: 'text-2xl',
    xl: 'text-4xl',
  };

  const subtitleSizes = {
    sm: 'text-[7px] tracking-[0.18em]',
    md: 'text-[9px] tracking-[0.22em]',
    lg: 'text-[11px] tracking-[0.26em]',
    xl: 'text-xs tracking-[0.32em]',
  };

  const isDark = theme === 'dark';
  const isLight = theme === 'light';

  return (
    <div dir="ltr" className={cn('flex items-center gap-2.5 select-none text-left', className)}>
      <PulseOpsMark size={markSizes[size]} />
      <div className="flex flex-col leading-none">
        <div className={cn('font-black tracking-tight flex items-baseline', textSizes[size])}>
          <span
            className={cn(
              isDark
                ? 'text-white'
                : isLight
                ? 'text-[#071328]'
                : 'text-slate-900 dark:text-white'
            )}
          >
            Pulse
          </span>
          <span className="text-teal-500 dark:text-teal-400">Ops</span>
        </div>
        {showSubtitle && (
          <span
            className={cn(
              'mt-1 font-semibold uppercase text-slate-400 dark:text-slate-400',
              subtitleSizes[size]
            )}
          >
            SMART HOSPITAL OPERATIONS
          </span>
        )}
      </div>
    </div>
  );
}
