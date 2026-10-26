import React from 'react';
import { PulseOpsMark } from '@/components/brand/PulseOpsLogo';
import { useTheme } from '@/theme/ThemeContext';
import { cn } from '@/lib/utils';

export interface WebSplashLoaderProps {
  message?: string;
  fullScreen?: boolean;
}

export function WebSplashLoader({ message, fullScreen = true }: WebSplashLoaderProps) {
  const { isDark } = useTheme();

  return (
    <div
      className={cn(
        'flex flex-col items-center justify-center transition-colors duration-300',
        fullScreen ? 'fixed inset-0 z-50 min-h-screen w-screen' : 'w-full py-16',
        isDark ? 'bg-[#040813] text-white' : 'bg-slate-50 text-slate-900'
      )}
    >
      {/* Ambient background glow */}
      <div
        aria-hidden="true"
        className="pointer-events-none absolute inset-0 -z-10 opacity-30"
        style={{
          backgroundImage: isDark
            ? 'radial-gradient(circle at 50% 50%, rgba(20, 184, 166, 0.20) 0%, transparent 60%)'
            : 'radial-gradient(circle at 50% 50%, rgba(20, 184, 166, 0.15) 0%, transparent 60%)',
        }}
      />

      <div className="flex flex-col items-center gap-5">
        {/* Animated Brand Mark with soft glow and heartbeat */}
        <div className="relative">
          <div
            className={cn(
              'absolute -inset-4 rounded-3xl blur-xl opacity-40 transition-opacity',
              isDark ? 'bg-cyan-500/30' : 'bg-teal-500/20'
            )}
          />
          <div
            className={cn(
              'relative rounded-2xl p-4 shadow-xl border transition-all animate-pulse',
              isDark
                ? 'bg-slate-900/80 border-white/10 shadow-cyan-950/40'
                : 'bg-white border-slate-200/80 shadow-slate-200'
            )}
          >
            <PulseOpsMark size={56} glow={true} />
          </div>
        </div>

        {/* Brand Lockup Typography */}
        <div className="flex flex-col items-center text-center">
          <div className="flex items-baseline gap-1 font-black text-2xl tracking-tight">
            <span className={isDark ? 'text-white' : 'text-slate-900'}>Pulse</span>
            <span className="text-teal-500">Ops</span>
            <span className="ms-1.5 rounded bg-teal-500/15 border border-teal-500/30 px-1.5 py-0.5 text-[10px] font-bold text-teal-500">
              OS
            </span>
          </div>
          <span className="text-[10px] font-bold tracking-[0.25em] text-slate-400 mt-1 uppercase">
            Smart Hospital Operations
          </span>
        </div>

        {/* Dynamic Loading Pulse Dots */}
        <div className="flex flex-col items-center gap-2 mt-2">
          <div className="flex items-center gap-2">
            <span className="h-2 w-2 rounded-full bg-teal-400 animate-ping" />
            <span className="h-2 w-2 rounded-full bg-cyan-400 animate-ping [animation-delay:150ms]" />
            <span className="h-2 w-2 rounded-full bg-blue-500 animate-ping [animation-delay:300ms]" />
          </div>
          {message && (
            <p className="text-xs font-semibold text-slate-400 mt-1">
              {message}
            </p>
          )}
        </div>
      </div>
    </div>
  );
}
