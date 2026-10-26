import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { appointmentsApi } from '@/api/appointments';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import { Dialog } from '@/components/ui/Dialog';
import { Input } from '@/components/ui/Input';
import { EmptyState } from '@/components/ui/EmptyState';
import { TBody, TD, TH, THead, TR, Table } from '@/components/ui/Table';
import { useToast } from '@/components/ui/Toast';
import { AppointmentStatusBadge } from '@/components/StatusBadge';
import { SlotPicker } from '@/components/SlotPicker';
import { useAuth } from '@/auth/AuthContext';
import { useT, useLang } from '@/i18n';
import { bookingSourceLabel, formatDate, localizeDepartment, localizeDoctorName, localizeHospital } from '@/i18n/helpers';
import { getFriendlyErrorMessage } from '@/lib/apiErrors';
import { cn, formatTime, todayStr } from '@/lib/utils';
import { downloadIcsFile } from '@/lib/calendar';
import { IconCalendar, IconClock, IconMapPin, IconStethoscope, IconTrash, IconX } from '@/components/ui/icons';
import type { Appointment } from '@/types/api';

export interface AppointmentsTableProps {
  appointments: Appointment[];
  loading?: boolean;
  showPatient?: boolean;
  showDepartment?: boolean;
  showHospital?: boolean;
  emptyTitle?: string;
  emptyDescription?: string;
  className?: string;
}

type DialogState =
  | { kind: 'none' }
  | { kind: 'cancel'; appointment: Appointment }
  | { kind: 'checkin'; appointment: Appointment }
  | { kind: 'reschedule'; appointment: Appointment };

export function AppointmentsTable({
  appointments,
  loading = false,
  showPatient = true,
  showDepartment = true,
  showHospital = false,
  emptyTitle,
  emptyDescription,
  className,
}: AppointmentsTableProps) {
  const { hasRole } = useAuth();
  const t = useT();
  const { lang } = useLang();
  const toast = useToast();
  const queryClient = useQueryClient();
  const [dialog, setDialog] = useState<DialogState>({ kind: 'none' });
  const [selectedIds, setSelectedIds] = useState<Set<string>>(new Set());
  const [bulkCancelOpen, setBulkCancelOpen] = useState(false);
  const [bulkCancelMode, setBulkCancelMode] = useState<'selected' | 'all'>('selected');

  const toggleSelectAll = () => {
    if (selectedIds.size === cancellableAppointments.length) {
      setSelectedIds(new Set());
    } else {
      setSelectedIds(new Set(cancellableAppointments.map((a) => a.id)));
    }
  };

  const toggleSelectOne = (id: string) => {
    setSelectedIds((prev) => {
      const next = new Set(prev);
      if (next.has(id)) {
        next.delete(id);
      } else {
        next.add(id);
      }
      return next;
    });
  };

  const isPatient = hasRole('PATIENT');
  const isReceptionist = hasRole('RECEPTIONIST');
  const isNurse = hasRole('NURSE');
  const isDoctor = hasRole('DOCTOR');

  const invalidate = () => {
    void queryClient.invalidateQueries({ queryKey: ['appointments'] });
    void queryClient.invalidateQueries({ queryKey: ['queues'] });
  };

  const confirmMutation = useMutation({
    mutationFn: (id: string) => appointmentsApi.confirm(id),
    onSuccess: () => {
      invalidate();
      toast.success(t('common.appointmentConfirmed'));
    },
    onError: (e) => toast.error(t('common.confirmFailed'), getFriendlyErrorMessage(e, lang as 'ar' | 'en')),
  });

  const checkInMutation = useMutation({
    mutationFn: ({ id, force }: { id: string; force: boolean }) => appointmentsApi.checkIn(id, force),
    onSuccess: () => {
      invalidate();
      toast.success(t('common.checkedIn'), t('common.checkedInDesc'));
    },
    onError: (e) => toast.error(t('queue.checkinFailed'), getFriendlyErrorMessage(e, lang as 'ar' | 'en')),
  });

  const noShowMutation = useMutation({
    mutationFn: (id: string) => appointmentsApi.noShow(id),
    onSuccess: () => {
      invalidate();
      toast.success(t('common.markedNoShow'));
    },
    onError: (e) => toast.error(t('common.noShowFailed'), getFriendlyErrorMessage(e, lang as 'ar' | 'en')),
  });

  const startMutation = useMutation({
    mutationFn: (id: string) => appointmentsApi.start(id),
    onSuccess: () => {
      invalidate();
      toast.success(t('common.consultationStarted'));
    },
    onError: (e) => toast.error(t('common.startFailed'), getFriendlyErrorMessage(e, lang as 'ar' | 'en')),
  });

  const completeMutation = useMutation({
    mutationFn: (id: string) => appointmentsApi.complete(id),
    onSuccess: () => {
      invalidate();
      toast.success(t('common.appointmentCompleted'));
    },
    onError: (e) => toast.error(t('common.completeFailed'), getFriendlyErrorMessage(e, lang as 'ar' | 'en')),
  });

  const cancelMutation = useMutation({
    mutationFn: ({ id, reason }: { id: string; reason: string }) => appointmentsApi.cancel(id, reason),
    onSuccess: () => {
      invalidate();
      toast.success(t('common.appointmentCancelled'));
    },
    onError: (e) => toast.error(t('common.cancelFailed'), getFriendlyErrorMessage(e, lang as 'ar' | 'en')),
  });

  const bulkCancelMutation = useMutation({
    mutationFn: ({ appointment_ids, all_mine, reason }: { appointment_ids?: string[]; all_mine?: boolean; reason?: string }) =>
      appointmentsApi.bulkCancel({ appointment_ids, all_mine, reason }),
    onSuccess: (res) => {
      invalidate();
      setSelectedIds(new Set());
      setBulkCancelOpen(false);
      toast.success(
        lang === 'ar'
          ? `تم إلغاء ${res.cancelled_count} مواعيد بنجاح`
          : `Successfully cancelled ${res.cancelled_count} appointments`
      );
    },
    onError: (e) =>
      toast.error(
        lang === 'ar' ? 'فشل إلغاء المواعيد' : 'Failed to cancel appointments',
        getFriendlyErrorMessage(e, lang as 'ar' | 'en')
      ),
  });

  const cancellableAppointments = appointments.filter(
    (a) =>
      (a.status === 'BOOKED' || a.status === 'CONFIRMED' || a.status === 'ARRIVED' || a.status === 'WAITING') &&
      (isReceptionist || isPatient)
  );

  const today = todayStr();

  // Urgency: booked/confirmed appointment whose slot time already passed today.
  // Rendered as an always-visible tag (never hover-only) on cards and rows alike.
  const nowTime = new Date().toTimeString().slice(0, 5);
  const isLate = (a: Appointment) =>
    a.date === today &&
    (a.status === 'BOOKED' || a.status === 'CONFIRMED') &&
    String(a.start_time || '').slice(0, 5) < nowTime;
  const lateTag = (a: Appointment) =>
    isLate(a) ? (
      <span
        className="inline-flex shrink-0 items-center gap-1 rounded-full bg-amber-50 px-2 py-0.5 text-[10px] font-black uppercase tracking-wide text-amber-700 ring-1 ring-inset ring-amber-200/80 dark:bg-amber-500/15 dark:text-amber-300 dark:ring-amber-500/30"
        title={lang === 'ar' ? 'تجاوز وقت الموعد' : 'Past the scheduled time'}
      >
        <IconClock size={10} />
        {lang === 'ar' ? 'متأخر' : 'Late'}
      </span>
    ) : null;

  const busy = confirmMutation.isPending || checkInMutation.isPending || noShowMutation.isPending || startMutation.isPending || completeMutation.isPending || bulkCancelMutation.isPending;

  const renderActions = (a: Appointment) => {
    const actions: React.ReactNode[] = [];
    const isActiveStatus = a.status === 'BOOKED' || a.status === 'CONFIRMED';
    const canCancel = (a.status === 'BOOKED' || a.status === 'CONFIRMED' || a.status === 'ARRIVED' || a.status === 'WAITING') && (isReceptionist || isPatient);
    const isToday = a.date === today;
    let canCheckIn = isToday;
    if (!canCheckIn && isPatient && a.date) {
      try {
        const apptDt = new Date(`${a.date}T${a.start_time || '00:00:00'}`);
        const diffHours = (apptDt.getTime() - Date.now()) / (1000 * 60 * 60);
        canCheckIn = diffHours <= 48 && diffHours >= -2;
      } catch {
        canCheckIn = false;
      }
    }

    if (a.status === 'BOOKED' && (isPatient || isReceptionist)) {
      actions.push(
        <Button key="confirm" size="sm" variant="subtle" disabled={busy} onClick={() => confirmMutation.mutate(a.id)}>
          {t('common.confirm')}
        </Button>,
      );
    }
    if (isActiveStatus && (isPatient || isReceptionist || isNurse) && canCheckIn) {
      actions.push(
        <Button key="checkin" size="sm" variant="primary" onClick={() => setDialog({ kind: 'checkin', appointment: a })}>
          {t('queue.checkinTitle')}
        </Button>,
      );
    }
    if (isPatient && isActiveStatus) {
      actions.push(
        <Button key="resched" size="sm" variant="secondary" onClick={() => setDialog({ kind: 'reschedule', appointment: a })}>
          {t('queue.rescheduleConfirm')}
        </Button>,
      );
    }
    if (canCancel) {
      actions.push(
        <Button key="cancel" size="sm" variant="secondary" onClick={() => setDialog({ kind: 'cancel', appointment: a })}>
          {t('common.cancel')}
        </Button>,
      );
    }
    if (isPatient && (a.status === 'BOOKED' || a.status === 'CONFIRMED' || a.status === 'ARRIVED')) {
      actions.push(
        <Button
          key="calendar"
          size="sm"
          variant="secondary"
          className="text-teal-600 dark:text-teal-400 hover:text-teal-700"
          onClick={() =>
            downloadIcsFile({
              id: a.id,
              doctorName: a.doctor?.name,
              departmentName: a.department?.name,
              hospitalName: a.hospital?.name,
              date: a.date,
              startTime: a.start_time,
              endTime: a.end_time,
            })
          }
        >
          <IconCalendar size={13} /> {lang === 'ar' ? 'إضافة للتقويم' : 'Add to Calendar'}
        </Button>,
      );
    }
    if (isActiveStatus && (isReceptionist || isNurse || isDoctor)) {
      actions.push(
        <Button key="noshow" size="sm" variant="ghost" disabled={busy} onClick={() => noShowMutation.mutate(a.id)}>
          {t('status.NO_SHOW')}
        </Button>,
      );
    }
    if (isDoctor && (a.status === 'ARRIVED' || a.status === 'WAITING')) {
      actions.push(
        <Button key="start" size="sm" variant="primary" disabled={busy} onClick={() => startMutation.mutate(a.id)}>
          {t('common.start')}
        </Button>,
      );
    }
    if (isDoctor && a.status === 'IN_CONSULTATION') {
      actions.push(
        <Button key="complete" size="sm" variant="primary" disabled={busy} onClick={() => completeMutation.mutate(a.id)}>
          {t('common.complete')}
        </Button>,
      );
    }
    return actions;
  };

  if (loading) {
    return (
      <div className="space-y-2 p-4">
        {Array.from({ length: 4 }).map((_, i) => (
          <div key={i} className="h-10 animate-pulse rounded-lg bg-slate-100 dark:bg-slate-800" />
        ))}
      </div>
    );
  }

  if (appointments.length === 0) {
    return (
      <EmptyState
        title={emptyTitle ?? t('common.noAppointments')}
        description={emptyDescription ?? t('common.nothingScheduled')}
        className={className}
      />
    );
  }

  return (
    <>
      {/* Bulk actions bar if user can cancel */}
      {cancellableAppointments.length > 0 && (
        <div className="flex flex-wrap items-center justify-between gap-3 rounded-2xl border border-slate-200/90 dark:border-white/10 bg-slate-50/80 dark:bg-slate-900/60 p-3 text-xs mb-3 shadow-xs">
          <div className="flex items-center gap-2">
            <input
              type="checkbox"
              id="select-all-cancellable"
              checked={selectedIds.size > 0 && selectedIds.size === cancellableAppointments.length}
              onChange={toggleSelectAll}
              className="h-4 w-4 rounded border-slate-300 dark:border-slate-700 text-teal-600 focus:ring-teal-500 cursor-pointer"
            />
            <label htmlFor="select-all-cancellable" className="font-bold text-slate-800 dark:text-slate-200 cursor-pointer select-none">
              {lang === 'ar'
                ? `تم تحديد ${selectedIds.size} من أصل ${cancellableAppointments.length} موعد قابل للإلغاء`
                : `${selectedIds.size} of ${cancellableAppointments.length} cancellable selected`}
            </label>
          </div>
          <div className="flex items-center gap-2">
            <Button
              size="sm"
              variant="secondary"
              disabled={selectedIds.size === 0 || busy}
              onClick={() => {
                setBulkCancelMode('selected');
                setBulkCancelOpen(true);
              }}
              className="text-xs"
            >
              <IconX size={13} className="text-rose-500 me-1" />
              {lang === 'ar'
                ? `إلغاء المحددة (${selectedIds.size})`
                : `Cancel Selected (${selectedIds.size})`}
            </Button>
            <Button
              size="sm"
              variant="ghost"
              disabled={cancellableAppointments.length === 0 || busy}
              onClick={() => {
                setBulkCancelMode('all');
                setBulkCancelOpen(true);
              }}
              className="text-xs text-rose-600 hover:text-rose-700 hover:bg-rose-50 dark:text-rose-400 dark:hover:bg-rose-950/40"
            >
              <IconTrash size={13} className="me-1" />
              {lang === 'ar'
                ? `إلغاء كل المواعيد (${cancellableAppointments.length})`
                : `Cancel All (${cancellableAppointments.length})`}
            </Button>
          </div>
        </div>
      )}

      {/* Mobile Card List (< md) */}
      <div className={cn('space-y-3 md:hidden', className)}>
        {appointments.map((a) => {
          const canCancel = (a.status === 'BOOKED' || a.status === 'CONFIRMED' || a.status === 'ARRIVED' || a.status === 'WAITING') && (isReceptionist || isPatient);
          return (
            <div
              key={a.id}
              className={cn(
                'rounded-3xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-slate-900/90 p-4 shadow-xs backdrop-blur-xl space-y-3 transition-all hover:border-teal-500/40',
                selectedIds.has(a.id) && 'ring-2 ring-teal-500/40 border-teal-500/60 bg-teal-50/20 dark:bg-teal-950/20'
              )}
            >
              {/* Header: Date, Time & Status Badge */}
              <div className="flex items-start justify-between gap-2">
                <div className="flex items-center gap-2.5">
                  {canCancel && (
                    <input
                      type="checkbox"
                      checked={selectedIds.has(a.id)}
                      onChange={() => toggleSelectOne(a.id)}
                      aria-label={lang === 'ar' ? `تحديد موعد ${a.date}` : `Select appointment ${a.date}`}
                      className="h-4 w-4 rounded border-slate-300 dark:border-slate-700 text-teal-600 focus:ring-teal-500 cursor-pointer shrink-0"
                    />
                  )}
                  <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-teal-50 dark:bg-teal-950/60 text-teal-600 dark:text-teal-400 border border-teal-100 dark:border-teal-800/40">
                    <IconCalendar size={18} />
                  </div>
                  <div>
                    <div className="text-sm font-black text-slate-900 dark:text-white">
                      {formatDate(a.date, lang)}
                    </div>
                    <div className="text-xs font-bold text-teal-600 dark:text-teal-400 font-mono">
                      {formatTime(a.start_time)} – {formatTime(a.end_time)}
                    </div>
                  </div>
                </div>
                <div className="flex flex-col items-end gap-1">
                  <AppointmentStatusBadge status={a.status} />
                  {lateTag(a)}
                  {a.booking_source && (
                    <Badge variant="gray">{bookingSourceLabel(t, a.booking_source)}</Badge>
                  )}
                </div>
              </div>

              {/* Perforated ticket line */}
              <div className="border-t border-dashed border-slate-200 dark:border-white/10 my-2" />

              {/* Doctor & Location Info */}
              <div className="space-y-1.5 text-xs">
                <div className="flex items-center justify-between">
                  <div className="flex items-center gap-2 min-w-0">
                    <IconStethoscope size={14} className="text-teal-500 shrink-0" />
                    <span className="font-black text-slate-800 dark:text-slate-100 truncate">
                      {a.doctor ? localizeDoctorName(a.doctor.name, lang) : '—'}
                    </span>
                  </div>
                  {a.department && (
                    <span className="text-[11px] text-teal-600 dark:text-teal-400 font-bold shrink-0">
                      {localizeDepartment(a.department.name, t)}
                    </span>
                  )}
                </div>

                {a.hospital && (
                  <div className="flex items-center gap-2 text-slate-500 dark:text-slate-400 text-[11px]">
                    <IconMapPin size={13} className="text-rose-500 shrink-0" />
                    <span className="truncate">{localizeHospital(a.hospital.name, t)}</span>
                  </div>
                )}

                {showPatient && a.patient && (
                  <div className="flex items-center justify-between gap-2 border-t border-slate-100 pt-1.5 text-[11px] dark:border-white/5">
                    <span className="shrink-0 text-slate-400">{t('common.patient')}:</span>
                    <span className="min-w-0 truncate text-end font-semibold text-slate-700 dark:text-slate-300" dir="auto">
                      {a.patient.name}
                      {a.patient.phone ? ` · ${a.patient.phone}` : ''}
                    </span>
                  </div>
                )}
              </div>

              {/* Actions on mobile */}
              {renderActions(a).length > 0 && (
                <div className="flex flex-wrap items-center gap-2 border-t border-slate-100 pt-2 [&>button]:min-h-11 dark:border-white/10">
                  {renderActions(a)}
                </div>
              )}
            </div>
          );
        })}
      </div>

      {/* Desktop Table (>= md) */}
      <div className="hidden md:block">
        <Table className={className}>
          <THead>
            <TR className="hover:bg-transparent">
              {cancellableAppointments.length > 0 && (
                <TH className="w-10">
                  <input
                    type="checkbox"
                    checked={selectedIds.size > 0 && selectedIds.size === cancellableAppointments.length}
                    onChange={toggleSelectAll}
                    aria-label={lang === 'ar' ? 'تحديد الكل' : 'Select all'}
                    className="h-4 w-4 rounded border-slate-300 dark:border-slate-700 text-teal-600 focus:ring-teal-500 cursor-pointer"
                  />
                </TH>
              )}
              <TH>{t('common.when')}</TH>
              {showHospital && <TH>{t('common.hospital')}</TH>}
              {showPatient && <TH>{t('common.patient')}</TH>}
              <TH>{t('common.doctor')}</TH>
              {showDepartment && <TH>{t('common.department')}</TH>}
              <TH>{t('common.status')}</TH>
              <TH className="text-end">{t('common.actions')}</TH>
            </TR>
          </THead>
          <TBody>
            {appointments.map((a) => {
              const canCancel = (a.status === 'BOOKED' || a.status === 'CONFIRMED' || a.status === 'ARRIVED' || a.status === 'WAITING') && (isReceptionist || isPatient);
              return (
                <TR key={a.id} className={selectedIds.has(a.id) ? 'bg-teal-50/50 dark:bg-teal-950/20' : undefined}>
                  {cancellableAppointments.length > 0 && (
                    <TD className="w-10">
                      {canCancel ? (
                        <input
                          type="checkbox"
                          checked={selectedIds.has(a.id)}
                          onChange={() => toggleSelectOne(a.id)}
                          aria-label={lang === 'ar' ? `تحديد موعد ${a.date}` : `Select appointment ${a.date}`}
                          className="h-4 w-4 rounded border-slate-300 dark:border-slate-700 text-teal-600 focus:ring-teal-500 cursor-pointer"
                        />
                      ) : null}
                    </TD>
                  )}
                  <TD>
                    <div className="font-medium text-slate-800 dark:text-slate-100">{formatDate(a.date, lang)}</div>
                    <div className="text-xs text-slate-500 dark:text-slate-400">
                      {formatTime(a.start_time)} – {formatTime(a.end_time)}
                    </div>
                  </TD>
                  {showHospital && <TD className="text-xs">{a.hospital ? localizeHospital(a.hospital.name, t) : '—'}</TD>}
                  {showPatient && (
                    <TD>
                      <div className="font-medium text-slate-800 dark:text-slate-100">{a.patient?.name ?? '—'}</div>
                      <div className="text-xs text-slate-500 dark:text-slate-400">{a.patient?.phone ?? ''}</div>
                    </TD>
                  )}
                  <TD className="text-xs">{a.doctor ? localizeDoctorName(a.doctor.name, lang) : '—'}</TD>
                  {showDepartment && <TD className="text-xs">{a.department ? localizeDepartment(a.department.name, t) : '—'}</TD>}
                  <TD>
                    <div className="flex flex-col items-start gap-1">
                      <AppointmentStatusBadge status={a.status} />
                      {lateTag(a)}
                      {a.booking_source && (
                        <Badge variant="gray">{bookingSourceLabel(t, a.booking_source)}</Badge>
                      )}
                    </div>
                  </TD>
                  <TD className={cn('text-end')}>
                    <div className="flex flex-wrap justify-end gap-1.5">{renderActions(a)}</div>
                  </TD>
                </TR>
              );
            })}
          </TBody>
        </Table>
      </div>

      <ConfirmDialog
        open={dialog.kind === 'cancel'}
        onClose={() => setDialog({ kind: 'none' })}
        title={t('queue.cancelAppointment')}
        message={
          dialog.kind === 'cancel' ? (
            <span>
              {t('queue.cancelAppointmentMsg', {
                patient: dialog.appointment.patient?.name ?? t('queue.cancelThisPatient'),
                date: formatDate(dialog.appointment.date, lang),
                time: formatTime(dialog.appointment.start_time),
              })}
            </span>
          ) : null
        }
        confirmLabel={t('queue.cancelAppointment')}
        variant="danger"
        withNote
        noteLabel={t('common.reason')}
        onConfirm={async (note?: string) => {
          if (dialog.kind !== 'cancel') return;
          await cancelMutation.mutateAsync({ id: dialog.appointment.id, reason: note || '' });
        }}
      />

      <ConfirmDialog
        open={bulkCancelOpen}
        onClose={() => setBulkCancelOpen(false)}
        title={
          bulkCancelMode === 'all'
            ? (lang === 'ar' ? 'إلغاء جميع المواعيد دفعة واحدة' : 'Cancel All Appointments')
            : (lang === 'ar' ? `إلغاء ${selectedIds.size} مواعيد محددة` : `Cancel ${selectedIds.size} Selected Appointments`)
        }
        message={
          bulkCancelMode === 'all'
            ? (lang === 'ar'
                ? `هل أنت متأكد من رغبتك في إلغاء جميع مواعيدك (${cancellableAppointments.length} موعد) دفعة واحدة؟ لا يمكن التراجع عن هذا الإجراء.`
                : `Are you sure you want to cancel all your booked appointments (${cancellableAppointments.length} appointments) at once? This action cannot be undone.`)
            : (lang === 'ar'
                ? `هل أنت متأكد من رغبتك في إلغاء ${selectedIds.size} مواعيد تم اختيارها؟`
                : `Are you sure you want to cancel the ${selectedIds.size} selected appointments?`)
        }
        confirmLabel={lang === 'ar' ? 'نعم، قم بالإلغاء الآن' : 'Yes, Cancel Now'}
        variant="danger"
        withNote
        noteLabel={t('common.reason')}
        onConfirm={async (note?: string) => {
          await bulkCancelMutation.mutateAsync({
            appointment_ids: bulkCancelMode === 'selected' ? Array.from(selectedIds) : undefined,
            all_mine: bulkCancelMode === 'all' && isPatient ? true : undefined,
            reason: note || '',
          });
        }}
      />

      <CheckInDialog
        key={dialog.kind === 'checkin' ? dialog.appointment.id : 'checkin-closed'}
        open={dialog.kind === 'checkin'}
        appointment={dialog.kind === 'checkin' ? dialog.appointment : null}
        onClose={() => setDialog({ kind: 'none' })}
        onConfirm={async (force) => {
          if (dialog.kind !== 'checkin') return;
          await checkInMutation.mutateAsync({ id: dialog.appointment.id, force });
        }}
      />

      <RescheduleDialog
        key={dialog.kind === 'reschedule' ? dialog.appointment.id : 'resched-closed'}
        open={dialog.kind === 'reschedule'}
        appointment={dialog.kind === 'reschedule' ? dialog.appointment : null}
        onClose={() => setDialog({ kind: 'none' })}
        onDone={() => {
          invalidate();
          toast.success(t('common.appointmentRescheduled'));
        }}
      />
    </>
  );
}

function CheckInDialog({
  open,
  appointment,
  onClose,
  onConfirm,
}: {
  open: boolean;
  appointment: Appointment | null;
  onClose: () => void;
  onConfirm: (force: boolean) => Promise<void>;
}) {
  const { hasRole } = useAuth();
  const t = useT();
  const { lang } = useLang();
  const [force, setForce] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const canForce = hasRole('RECEPTIONIST', 'NURSE');

  const submit = async () => {
    setLoading(true);
    setError(null);
    try {
      await onConfirm(force);
    } catch (err) {
      setError(err instanceof Error ? err.message : t('queue.checkinFailed'));
    } finally {
      setLoading(false);
    }
  };

  return (
    <Dialog
      open={open}
      onClose={onClose}
      title={t('queue.checkinTitle')}
      description={appointment ? `${appointment.patient?.name ?? t('common.patient')} — ${formatDate(appointment.date, lang)} ${formatTime(appointment.start_time)}` : undefined}
      size="sm"
      footer={
        <>
          <Button variant="secondary" onClick={onClose} disabled={loading}>
            {t('common.cancel')}
          </Button>
          <Button onClick={submit} loading={loading}>
            {t('queue.checkinTitle')}
          </Button>
        </>
      }
    >
      <p className="text-sm text-slate-600 dark:text-slate-400">{t('queue.checkinNotice')}</p>
      {canForce && (
        <label className="mt-3 flex items-center gap-2 text-sm text-slate-700 dark:text-slate-300">
          <input
            type="checkbox"
            checked={force}
            onChange={(e) => setForce(e.target.checked)}
            className="h-4 w-4 rounded border-slate-300 dark:border-slate-700 text-primary-600 focus:ring-primary-500"
          />
          {t('queue.forceCheckin')}
        </label>
      )}
      {error && <p className="mt-3 text-xs text-red-600 dark:text-red-400">{error}</p>}
    </Dialog>
  );
}

function RescheduleDialog({
  open,
  appointment,
  onClose,
  onDone,
}: {
  open: boolean;
  appointment: Appointment | null;
  onClose: () => void;
  onDone: () => void;
}) {
  const t = useT();
  const { lang } = useLang();
  const toast = useToast();
  const [date, setDate] = useState(() => appointment?.date ?? todayStr());
  const [slot, setSlot] = useState<string | null>(null);
  const [loading, setLoading] = useState(false);

  const doctorId = appointment?.doctor?.id ?? '';

  const submit = async () => {
    if (!appointment || !slot) return;
    setLoading(true);
    try {
      await appointmentsApi.reschedule(appointment.id, date, slot);
      onDone();
      onClose();
    } catch (err) {
      toast.error(t('queue.rescheduleFailed'), getFriendlyErrorMessage(err, lang as 'ar' | 'en'));
    } finally {
      setLoading(false);
    }
  };

  return (
    <Dialog
      open={open}
      onClose={onClose}
      title={t('queue.rescheduleTitle')}
      description={t('queue.rescheduleDescription')}
      footer={
        <>
          <Button variant="secondary" onClick={onClose} disabled={loading}>
            {t('common.cancel')}
          </Button>
          <Button onClick={submit} loading={loading} disabled={!slot}>
            {t('queue.rescheduleConfirm')}
          </Button>
        </>
      }
    >
      <div className="space-y-4">
        <Input
          label={t('queue.newDate')}
          type="date"
          value={date}
          min={todayStr()}
          onChange={(e) => {
            setDate(e.target.value);
            setSlot(null);
          }}
        />
        {doctorId ? (
          <div>
            <p className="mb-2 text-xs font-medium text-slate-700 dark:text-slate-300">{t('queue.availableSlots')}</p>
            <SlotPicker doctorId={doctorId} date={date} value={slot} onChange={setSlot} />
          </div>
        ) : (
          <p className="text-xs text-slate-500 dark:text-slate-400">{t('queue.noDoctor')}</p>
        )}
      </div>
    </Dialog>
  );
}
