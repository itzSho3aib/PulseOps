import { useQuery } from '@tanstack/react-query';
import { useMemo, useState } from 'react';
import { doctorsApi } from '@/api/doctors';
import { Skeleton } from '@/components/ui/Skeleton';
import { useT, useLang } from '@/i18n';
import { formatDate } from '@/i18n/helpers';
import { cn, formatTime } from '@/lib/utils';
import type { Slot } from '@/types/api';

export interface SlotPickerProps {
  doctorId: string;
  date: string;
  value: string | null;
  onChange: (slotStart: string) => void;
  className?: string;
}

export function SlotPicker({ doctorId, date, value, onChange, className }: SlotPickerProps) {
  const t = useT();
  const { lang } = useLang();
  const { data, isLoading, isError, error } = useQuery({
    queryKey: ['slots', doctorId, date],
    queryFn: () => doctorsApi.availableSlots(doctorId, date),
    enabled: Boolean(doctorId && date),
    staleTime: 15_000,
  });

  const slots = useMemo<Slot[]>(() => data?.slots ?? [], [data]);

  if (isLoading) {
    return (
      <div className={cn('grid grid-cols-[repeat(auto-fill,minmax(76px,1fr))] gap-2', className)}>
        {Array.from({ length: 10 }).map((_, i) => (
          <Skeleton key={i} className="h-9" />
        ))}
      </div>
    );
  }

  if (isError) {
    return (
      <p className={cn('text-xs text-red-600 dark:text-red-400', className)}>
        {t('queue.couldNotLoadSlots', { error: error instanceof Error ? error.message : t('queue.unknownError') })}
      </p>
    );
  }

  if (slots.length === 0) {
    return <p className={cn('text-xs text-slate-500 dark:text-slate-400', className)}>{t('queue.noSlotsDefined', { date: formatDate(date, lang) })}</p>;
  }

  return (
    <div className={cn('grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 gap-2.5', className)} role="radiogroup" aria-label={t('queue.availableTimeSlots')}>
      {slots.map((slot) => {
        const selected = value === slot.start;
        const isAr = lang === 'ar';
        return (
          <button
            key={slot.start}
            type="button"
            role="radio"
            aria-checked={selected}
            disabled={!slot.available}
            onClick={() => onChange(slot.start)}
            className={cn(
              'group relative flex flex-col items-center justify-center p-3 rounded-2xl border text-xs transition-all duration-200 cursor-pointer',
              slot.available
                ? selected
                  ? 'border-cyan-400 bg-gradient-to-r from-pulse-blue to-electric-cyan text-white shadow-glow scale-[1.03] ring-2 ring-white/20'
                  : 'border-slate-200/80 dark:border-slate-800 bg-white/80 dark:bg-slate-900/80 backdrop-blur-md text-slate-800 dark:text-slate-100 hover:border-cyan-500/50 hover:shadow-md active:scale-95'
                : 'cursor-not-allowed border-slate-200/50 dark:border-slate-800/40 bg-slate-100/60 dark:bg-slate-900/30 text-slate-400 dark:text-slate-600 opacity-60'
            )}
          >
            <span className="font-bold text-sm tracking-tight font-mono">
              {formatTime(slot.start, lang)}
            </span>
            <span
              className={cn(
                'mt-1 text-[10px] font-semibold px-2 py-0.5 rounded-full uppercase tracking-wider',
                slot.available
                  ? selected
                    ? 'bg-white/25 text-white'
                    : 'bg-emerald-500/10 text-emerald-600 dark:text-emerald-400 border border-emerald-500/20'
                  : 'text-slate-400'
              )}
            >
              {slot.available
                ? selected
                  ? (isAr ? 'تم الاختيار' : 'Selected')
                  : (isAr ? 'متاح' : 'Available')
                : (isAr ? 'غير متاح' : 'Unavailable')}
            </span>
          </button>
        );
      })}
    </div>
  );
}

/** Small hook for local slot selection state. */
export function useSlotSelection(initial: string | null = null) {
  return useState<string | null>(initial);
}
