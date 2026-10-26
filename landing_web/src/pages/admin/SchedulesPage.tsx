import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { doctorsApi } from '@/api/doctors';
import { schedulesApi } from '@/api/schedules';
import { PageHeader } from '@/components/PageHeader';
import { Button } from '@/components/ui/Button';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import { Dialog } from '@/components/ui/Dialog';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { Input, Select } from '@/components/ui/Input';
import { Skeleton } from '@/components/ui/Skeleton';
import { useToast } from '@/components/ui/Toast';
import { useAuth } from '@/auth/AuthContext';
import { useT, useLang } from '@/i18n';
import { formatDate, localizeDepartment, localizeDoctorFullName } from '@/i18n/helpers';
import { formatTime } from '@/lib/utils';
import type { Schedule, TimeOff } from '@/types/api';

export default function SchedulesPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const { activeHospital } = useAuth();
  const hospitalId = activeHospital?.id ?? '';

  const [doctorId, setDoctorId] = useState('');

  const doctorsQuery = useQuery({
    queryKey: ['doctors', 'schedules', hospitalId],
    queryFn: () => doctorsApi.list({ hospital_id: hospitalId, page_size: 100 }),
    enabled: Boolean(hospitalId),
  });

  const schedulesQuery = useQuery({
    queryKey: ['schedules', doctorId],
    queryFn: () => schedulesApi.listByDoctor(doctorId),
    enabled: Boolean(doctorId),
  });

  const timeOffQuery = useQuery({
    queryKey: ['time-off', doctorId],
    queryFn: () => doctorsApi.listTimeOff(doctorId),
    enabled: Boolean(doctorId),
  });

  const schedules = schedulesQuery.data ?? [];
  const byWeekday = new Map<number, Schedule[]>();
  for (const s of schedules) {
    const key = s.weekday ?? -1;
    byWeekday.set(key, [...(byWeekday.get(key) ?? []), s]);
  }

  return (
    <div className="space-y-6">
      <PageHeader
        title={t('nav.schedules')}
        description={t('admin.schedulesDesc')}
        actions={
          <div className="flex w-full gap-2 sm:w-72">
            <Select
              value={doctorId}
              onChange={(e) => setDoctorId(e.target.value)}
              aria-label={t('admin.pickDoctor')}
              placeholder={t('admin.selectDoctor')}
            >
              {(doctorsQuery.data?.items ?? []).map((d) => (
                <option key={d.id} value={d.id}>
                  {localizeDoctorFullName(d.title, d.name, lang)}
                </option>
              ))}
            </Select>
          </div>
        }
      />

      {!doctorId ? (
        <EmptyState title={t('admin.pickDoctor')} description={t('admin.pickDoctorDesc')} />
      ) : schedulesQuery.isError ? (
        <ErrorState
          title={isAr ? 'تعذر تحميل الجداول' : 'Failed to load schedules'}
          description={schedulesQuery.error instanceof Error ? schedulesQuery.error.message : undefined}
          onRetry={() => schedulesQuery.refetch()}
          retryLabel={t('common.retry')}
        />
      ) : schedulesQuery.isLoading ? (
        <div className="grid gap-3 grid-cols-1 sm:grid-cols-2 md:grid-cols-3 lg:grid-cols-4">
          {Array.from({ length: 7 }).map((_, i) => (
            <Skeleton key={i} className="h-40" />
          ))}
        </div>
      ) : (
        <>
          <div className="grid gap-3 grid-cols-1 sm:grid-cols-2 md:grid-cols-3 lg:grid-cols-4">
            {Array.from({ length: 7 }).map((_, idx) => (
              <DayCell key={idx} day={t(`common.weekday.${idx}`)} weekday={idx} schedules={byWeekday.get(idx) ?? []} doctorId={doctorId} />
            ))}
            {(byWeekday.get(-1) ?? []).map((s) => (
              <DayCell
                key={s.id}
                day={s.specific_date ? t('admin.specialDateWith', { date: formatDate(s.specific_date, lang) }) : t('admin.specialDate')}
                weekday={null}
                schedules={[s]}
                doctorId={doctorId}
              />
            ))}
          </div>

          <TimeOffSection
            doctorId={doctorId}
            items={timeOffQuery.data ?? []}
            loading={timeOffQuery.isLoading}
            error={timeOffQuery.error instanceof Error ? timeOffQuery.error : null}
            onRetry={() => timeOffQuery.refetch()}
          />
        </>
      )}
    </div>
  );
}

function DayCell({
  day,
  weekday,
  schedules,
  doctorId,
}: {
  day: string;
  weekday: number | null;
  schedules: Schedule[];
  doctorId: string;
}) {
  const t = useT();
  const [adding, setAdding] = useState(false);

  return (
    <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl flex flex-col justify-between overflow-hidden">
      <div className="flex items-center justify-between border-b border-slate-100 dark:border-white/5 bg-slate-50/50 dark:bg-white/[0.02] px-3.5 py-2.5">
        <span className="min-w-0 truncate text-xs font-bold uppercase tracking-wider text-slate-700 dark:text-slate-300">{day}</span>
        <button
          type="button"
          onClick={() => setAdding(true)}
          className="flex h-7 w-7 shrink-0 items-center justify-center rounded-lg bg-teal-50 dark:bg-teal-950/40 text-teal-600 dark:text-teal-400 font-bold hover:bg-teal-100 dark:hover:bg-teal-900/50 transition-colors"
          aria-label={t('admin.addScheduleFor', { day })}
        >
          +
        </button>
      </div>
      <div className="space-y-2.5 p-3 flex-1">
        {schedules.length === 0 ? (
          <p className="py-4 text-center text-xs text-slate-400 dark:text-slate-500 font-medium">{t('admin.closed')}</p>
        ) : (
          schedules.map((s) => <ScheduleBlock key={s.id} schedule={s} doctorId={doctorId} />)
        )}
      </div>

      <ScheduleDialog
        open={adding}
        onClose={() => setAdding(false)}
        doctorId={doctorId}
        weekday={weekday}
      />
    </div>
  );
}

function ScheduleBlock({ schedule, doctorId }: { schedule: Schedule; doctorId: string }) {
  const t = useT();
  const toast = useToast();
  const queryClient = useQueryClient();
  const [breakOpen, setBreakOpen] = useState(false);
  const [deletingBreak, setDeletingBreak] = useState<string | null>(null);
  const [deleting, setDeleting] = useState(false);

  const invalidate = () => {
    void queryClient.invalidateQueries({ queryKey: ['schedules'] });
    void queryClient.invalidateQueries({ queryKey: ['slots'] });
  };

  const removeSchedule = useMutation({
    mutationFn: () => schedulesApi.remove(schedule.id),
    onSuccess: () => {
      invalidate();
      toast.success(t('admin.scheduleRemoved'));
    },
    onError: (e) => toast.error(t('admin.deleteFailed'), e instanceof Error ? e.message : undefined),
  });

  const removeBreak = useMutation({
    mutationFn: (breakId: string) => schedulesApi.removeBreak(schedule.id, breakId),
    onSuccess: () => {
      invalidate();
      toast.success(t('admin.breakRemoved'));
    },
    onError: (e) => toast.error(t('admin.deleteFailed'), e instanceof Error ? e.message : undefined),
  });

  return (
    <div className="rounded-xl border border-slate-200/90 dark:border-white/10 bg-slate-50/70 dark:bg-white/[0.02] p-3 transition-all hover:border-teal-500/30">
      <div className="flex items-center justify-between gap-1">
        <p className="min-w-0 truncate text-xs font-bold tabular-nums text-teal-700 dark:text-teal-300">
          {formatTime(schedule.start_time)} – {formatTime(schedule.end_time)}
        </p>
        <div className="flex shrink-0 gap-1">
          <button type="button" onClick={() => setBreakOpen(true)} className="inline-flex items-center rounded-lg px-2 py-0.5 text-[11px] font-bold text-teal-600 dark:text-teal-400 hover:bg-teal-50 dark:hover:bg-teal-950/40">
            {t('admin.addBreakPlus')}
          </button>
          <button type="button" onClick={() => setDeleting(true)} className="inline-flex items-center rounded-lg px-2 py-0.5 text-[11px] font-bold text-rose-600 dark:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/40">
            {t('admin.del')}
          </button>
        </div>
      </div>
      <p className="mt-0.5 text-[10px] text-slate-500 dark:text-slate-400">{t('admin.slotMinutesInfo', { minutes: schedule.slot_minutes })}{schedule.max_daily_appointments ? t('admin.maxPerDay', { max: schedule.max_daily_appointments }) : ''}</p>
      {schedule.breaks.length > 0 && (
        <ul className="mt-1.5 space-y-1 border-t border-dashed border-slate-200 dark:border-slate-800 pt-1.5">
          {schedule.breaks.map((b) => (
            <li key={b.id} className="flex items-center justify-between gap-1 text-[10px] text-slate-500 dark:text-slate-400">
              <span dir="auto" className="min-w-0">
                {t('admin.breakLabel', { from: formatTime(b.start_time), to: formatTime(b.end_time) })}
                {b.reason ? ` (${b.reason})` : ''}
              </span>
              <button
                type="button"
                onClick={() => setDeletingBreak(b.id)}
                className="inline-flex h-11 w-9 shrink-0 items-center justify-center text-sm text-red-500 hover:underline dark:text-red-400"
                aria-label={t('admin.deleteBreak')}
              >
                ×
              </button>
            </li>
          ))}
        </ul>
      )}
      {schedule.is_active === false && <p className="mt-1 text-[10px] font-medium text-red-500 dark:text-red-400">{t('admin.inactive')}</p>}

      <ConfirmDialog
        open={deleting}
        onClose={() => setDeleting(false)}
        title={t('admin.deleteScheduleTitle')}
        message={t('admin.deleteScheduleMsg')}
        confirmLabel={t('common.delete')}
        variant="danger"
        onConfirm={async () => {
          await removeSchedule.mutateAsync();
        }}
      />
      <ConfirmDialog
        open={deletingBreak !== null}
        onClose={() => setDeletingBreak(null)}
        title={t('admin.deleteBreakTitle')}
        message={t('admin.deleteBreakMsg')}
        confirmLabel={t('common.delete')}
        variant="danger"
        onConfirm={async () => {
          if (deletingBreak) await removeBreak.mutateAsync(deletingBreak);
        }}
      />
      <BreakDialog open={breakOpen} onClose={() => setBreakOpen(false)} scheduleId={schedule.id} onSaved={invalidate} doctorId={doctorId} />
    </div>
  );
}

function ScheduleDialog({
  open,
  onClose,
  doctorId,
  weekday,
}: {
  open: boolean;
  onClose: () => void;
  doctorId: string;
  weekday: number | null;
}) {
  const t = useT();
  const toast = useToast();
  const queryClient = useQueryClient();
  const [startTime, setStartTime] = useState('09:00');
  const [endTime, setEndTime] = useState('17:00');
  const [slotMinutes, setSlotMinutes] = useState('20');
  const [maxDaily, setMaxDaily] = useState('');
  const [error, setError] = useState<string | null>(null);

  const createMutation = useMutation({
    mutationFn: () =>
      schedulesApi.create({
        doctor_id: doctorId,
        weekday: weekday ?? undefined,
        start_time: startTime,
        end_time: endTime,
        slot_minutes: Number(slotMinutes) || 20,
        max_daily_appointments: maxDaily ? Number(maxDaily) : undefined,
      }),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['schedules'] });
      void queryClient.invalidateQueries({ queryKey: ['slots'] });
      toast.success(t('admin.scheduleAdded'));
      onClose();
    },
    onError: (e) => setError(e instanceof Error ? e.message : t('admin.saveFailed')),
  });

  return (
    <Dialog
      open={open}
      onClose={onClose}
      title={t('admin.addScheduleTitle', { day: weekday !== null && weekday !== undefined ? t(`common.weekday.${weekday}`) : '—' })}
      footer={
        <>
          <Button variant="secondary" onClick={onClose} disabled={createMutation.isPending}>
            {t('common.cancel')}
          </Button>
          <Button
            onClick={() => {
              setError(null);
              createMutation.mutate();
            }}
            loading={createMutation.isPending}
          >
            {t('common.save')}
          </Button>
        </>
      }
    >
      <div className="space-y-4">
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
          <Input label={t('admin.startTime')} type="time" required value={startTime} onChange={(e) => setStartTime(e.target.value)} />
          <Input label={t('admin.endTime')} type="time" required value={endTime} onChange={(e) => setEndTime(e.target.value)} />
        </div>
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
          <Input label={t('admin.slotMinutes')} type="number" min={5} max={120} value={slotMinutes} onChange={(e) => setSlotMinutes(e.target.value)} />
          <Input label={t('admin.maxDaily')} type="number" min={1} max={100} value={maxDaily} onChange={(e) => setMaxDaily(e.target.value)} hint={t('admin.optionalCap')} />
        </div>
        {error && <p className="text-xs text-red-600 dark:text-red-400">{error}</p>}
      </div>
    </Dialog>
  );
}

function BreakDialog({
  open,
  onClose,
  scheduleId,
  onSaved,
}: {
  open: boolean;
  onClose: () => void;
  scheduleId: string;
  onSaved: () => void;
  doctorId: string;
}) {
  const t = useT();
  const toast = useToast();
  const [startTime, setStartTime] = useState('12:00');
  const [endTime, setEndTime] = useState('13:00');
  const [reason, setReason] = useState('');
  const [error, setError] = useState<string | null>(null);

  const mutation = useMutation({
    mutationFn: () => schedulesApi.addBreak(scheduleId, { start_time: startTime, end_time: endTime, reason: reason || null }),
    onSuccess: () => {
      onSaved();
      toast.success(t('admin.breakAdded'));
      onClose();
    },
    onError: (e) => setError(e instanceof Error ? e.message : t('admin.saveFailed')),
  });

  return (
    <Dialog
      open={open}
      onClose={onClose}
      title={t('admin.addBreakTitle')}
      size="sm"
      footer={
        <>
          <Button variant="secondary" onClick={onClose} disabled={mutation.isPending}>
            {t('common.cancel')}
          </Button>
          <Button
            onClick={() => {
              setError(null);
              mutation.mutate();
            }}
            loading={mutation.isPending}
          >
            {t('admin.add')}
          </Button>
        </>
      }
    >
      <div className="space-y-4">
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
          <Input label={t('common.from')} type="time" required value={startTime} onChange={(e) => setStartTime(e.target.value)} />
          <Input label={t('common.to')} type="time" required value={endTime} onChange={(e) => setEndTime(e.target.value)} />
        </div>
        <Input label={t('common.reason')} value={reason} onChange={(e) => setReason(e.target.value)} placeholder={t('admin.reasonExample')} />
        {error && <p className="text-xs text-red-600 dark:text-red-400">{error}</p>}
      </div>
    </Dialog>
  );
}

function TimeOffSection({
  doctorId,
  items,
  loading,
  error,
  onRetry,
}: {
  doctorId: string;
  items: TimeOff[];
  loading: boolean;
  error?: Error | null;
  onRetry?: () => void;
}) {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const [adding, setAdding] = useState(false);
  return (
    <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl">
      <div className="flex items-center justify-between gap-3 border-b border-slate-100 dark:border-white/5 px-5 py-3.5">
        <h2 className="min-w-0 text-sm font-bold text-slate-900 dark:text-white">{t('admin.timeOff')}</h2>
        <Button size="sm" className="min-h-9 rounded-xl" variant="secondary" onClick={() => setAdding(true)}>
          {t('admin.addTimeOff')}
        </Button>
      </div>
      <div className="p-4">
        {loading ? (
          <Skeleton className="h-16" />
        ) : error ? (
          <ErrorState
            title={isAr ? 'تعذر تحميل الإجازات' : 'Failed to load time off'}
            description={error.message}
            onRetry={onRetry}
            retryLabel={t('common.retry')}
          />
        ) : items.length === 0 ? (
          <p className="py-3 text-center text-xs text-slate-400 dark:text-slate-500">{t('admin.noTimeOff')}</p>
        ) : (
          <ul className="divide-y divide-slate-100 dark:divide-slate-800">
            {items.map((t) => (
              <li key={t.id} className="flex flex-wrap items-center justify-between gap-x-3 gap-y-1 py-2.5 text-sm">
                <span className="text-slate-700 tabular-nums dark:text-slate-300">
                  {formatDate(t.date_from, lang)} → {formatDate(t.date_to, lang)}
                </span>
                <span className="flex min-w-0 items-center gap-2 text-xs text-slate-500 dark:text-slate-400">
                  {t.reason && <span dir="auto" className="min-w-0 truncate">{t.reason}</span>}
                  <span className="rounded bg-slate-100 px-1.5 py-0.5 font-medium text-slate-600 dark:bg-slate-800 dark:text-slate-400">{t.type}</span>
                </span>
              </li>
            ))}
          </ul>
        )}
      </div>
      <TimeOffDialog open={adding} onClose={() => setAdding(false)} doctorId={doctorId} />
    </div>
  );
}

function TimeOffDialog({ open, onClose, doctorId }: { open: boolean; onClose: () => void; doctorId: string }) {
  const t = useT();
  const toast = useToast();
  const queryClient = useQueryClient();
  const [dateFrom, setDateFrom] = useState('');
  const [dateTo, setDateTo] = useState('');
  const [type, setType] = useState<'VACATION' | 'BLOCKED'>('VACATION');
  const [reason, setReason] = useState('');
  const [error, setError] = useState<string | null>(null);

  const mutation = useMutation({
    mutationFn: () =>
      doctorsApi.createTimeOff(doctorId, { date_from: dateFrom, date_to: dateTo, type, reason: reason || null }),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['time-off'] });
      void queryClient.invalidateQueries({ queryKey: ['slots'] });
      toast.success(t('admin.timeOffAdded'));
      onClose();
    },
    onError: (e) => setError(e instanceof Error ? e.message : t('admin.saveFailed')),
  });

  return (
    <Dialog
      open={open}
      onClose={onClose}
      title={t('admin.addTimeOff')}
      footer={
        <>
          <Button variant="secondary" onClick={onClose} disabled={mutation.isPending}>
            {t('common.cancel')}
          </Button>
          <Button
            onClick={() => {
              setError(null);
              mutation.mutate();
            }}
            loading={mutation.isPending}
            disabled={!dateFrom || !dateTo}
          >
            {t('common.save')}
          </Button>
        </>
      }
    >
      <div className="space-y-4">
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
          <Input label={t('common.from')} type="date" required value={dateFrom} onChange={(e) => setDateFrom(e.target.value)} />
          <Input label={t('common.to')} type="date" required value={dateTo} onChange={(e) => setDateTo(e.target.value)} />
        </div>
        <Select label={t('common.type')} value={type} onChange={(e) => setType(e.target.value as 'VACATION' | 'BLOCKED')}>
          <option value="VACATION">{t('admin.vacation')}</option>
          <option value="BLOCKED">{t('admin.blocked')}</option>
        </Select>
        <Input label={t('common.reason')} value={reason} onChange={(e) => setReason(e.target.value)} />
        {error && <p className="text-xs text-red-600 dark:text-red-400">{error}</p>}
      </div>
    </Dialog>
  );
}
