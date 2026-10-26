import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useEffect, useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { appointmentsApi } from '@/api/appointments';
import { queuesApi } from '@/api/queues';
import { QueueStateBadge, QueueStatusBadge } from '@/components/StatusBadge';
import { PageHeader } from '@/components/PageHeader';
import { Alert } from '@/components/ui/Alert';
import { Button } from '@/components/ui/Button';
import { Card, CardContent } from '@/components/ui/Card';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { Skeleton } from '@/components/ui/Skeleton';
import { useToast } from '@/components/ui/Toast';
import {
  IconActivity,
  IconCalendar,
  IconCheck,
  IconClock,
  IconMapPin,
  IconPulse,
  IconRefresh,
  IconUser,
  IconUserCheck,
} from '@/components/ui/icons';
import { useT, useLang } from '@/i18n';
import { formatDate, localizeDepartment, localizeDoctorFullName, localizeDoctorName, localizeHospital } from '@/i18n/helpers';
import { getDoctorAvatar } from '@/lib/doctorAvatars';
import { cn, formatTime, relativeTime, todayStr } from '@/lib/utils';
import { playNotificationSound } from '@/lib/webNotifications';
import { getFriendlyErrorMessage } from '@/lib/apiErrors';
import type { Appointment, QueueEntry } from '@/types/api';

export default function QueueStatus() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const toast = useToast();
  const queryClient = useQueryClient();
  const today = todayStr();

  // 1. Patient's active queue entry
  const queueQuery = useQuery({
    queryKey: ['queues', 'mine'],
    queryFn: () => queuesApi.mine(),
    refetchInterval: 15_000,
  });

  // 2. Patient's appointments today
  const todayApptsQuery = useQuery({
    queryKey: ['appointments', 'patient', 'queue-page-today', today],
    queryFn: () => appointmentsApi.list({ mine: true, date: today, page_size: 10 }),
    refetchInterval: 20_000,
  });

  // 3. Upcoming future appointments
  const upcomingApptsQuery = useQuery({
    queryKey: ['appointments', 'patient', 'queue-page-upcoming', today],
    queryFn: () => appointmentsApi.list({ mine: true, date_from: today, page_size: 10 }),
    refetchInterval: 30_000,
  });

  const rawData: any = queueQuery.data;
  const entry: QueueEntry | null = Array.isArray(rawData)
    ? (rawData[0]?.entries?.[0] ?? rawData[0] ?? null)
    : (rawData?.entries?.[0] ?? rawData ?? null);
  const queue = Array.isArray(rawData) ? rawData[0] : (rawData?.entries ? rawData : null);

  // Check-in mutation: allows patient to self check-in with 1-click
  const checkInMutation = useMutation({
    mutationFn: (appointmentId: string) => appointmentsApi.checkIn(appointmentId),
    onSuccess: (data: any) => {
      playNotificationSound('chime');
      void queryClient.invalidateQueries({ queryKey: ['queues', 'mine'] });
      void queryClient.invalidateQueries({ queryKey: ['appointments'] });
      const ticketNum = data?.queue_entry?.ticket_number;
      toast.success(
        isAr ? 'تم تسجيل حضورك بنجاح! 🎉' : 'Checked In Successfully! 🎉',
        isAr
          ? `أنت الآن في طابور العيادة${ticketNum ? ` برقم تذكرة #${ticketNum}` : ''}. يمكنك متابعة دورك لحظياً.`
          : `You are now in the clinic queue${ticketNum ? ` (Ticket #${ticketNum})` : ''}.`
      );
    },
    onError: (err: any) => {
      const msg = getFriendlyErrorMessage(err, isAr ? 'ar' : 'en');
      toast.error(isAr ? 'تعذر تسجيل الحضور' : 'Check-in Failed', msg);
    },
  });

  // Find all active upcoming appointments, sorted strictly by date ascending and start_time ascending
  const sortedUpcomingAppts: Appointment[] = useMemo(() => {
    const all = [
      ...(todayApptsQuery.data?.items ?? []),
      ...(upcomingApptsQuery.data?.items ?? []),
    ];
    const map = new Map<string, Appointment>();
    for (const appt of all) {
      if (appt.status === 'BOOKED' || appt.status === 'CONFIRMED') {
        map.set(appt.id, appt);
      }
    }
    return Array.from(map.values()).sort((a, b) => {
      const dateCmp = (a.date || '').localeCompare(b.date || '');
      if (dateCmp !== 0) return dateCmp;
      return (a.start_time || '').localeCompare(b.start_time || '');
    });
  }, [todayApptsQuery.data?.items, upcomingApptsQuery.data?.items]);

  // The nearest active appointment is always the first one in the sorted list
  const nearestAppt: Appointment | null = sortedUpcomingAppts[0] ?? null;
  const isTodayAppt = nearestAppt?.date === today;

  // Eligible for check-in: today OR within 48 hours in advance
  const isCheckInEligible = useMemo(() => {
    if (!nearestAppt || !nearestAppt.date) return false;
    if (nearestAppt.date === today) return true;
    try {
      const apptDt = new Date(`${nearestAppt.date}T${nearestAppt.start_time || '00:00:00'}`);
      const diffHours = (apptDt.getTime() - Date.now()) / (1000 * 60 * 60);
      return diffHours <= 48 && diffHours >= -2;
    } catch {
      return false;
    }
  }, [nearestAppt, today]);

  // Live countdown timer: updates every 10 seconds for the remaining time until appointment
  const [nowTimestamp, setNowTimestamp] = useState<number>(() => Date.now());
  useEffect(() => {
    const timer = setInterval(() => setNowTimestamp(Date.now()), 10_000);
    return () => clearInterval(timer);
  }, []);

  const liveRemainingMinutes = useMemo(() => {
    if (!entry) return null;
    if (entry.appointment_time) {
      const apptDate = entry.appointment_date || entry.date || today;
      try {
        const tStr = entry.appointment_time.length === 5 ? `${entry.appointment_time}:00` : entry.appointment_time;
        const target = new Date(`${apptDate}T${tStr}`);
        const diffMs = target.getTime() - nowTimestamp;
        const diffMins = Math.round(diffMs / (1000 * 60));
        return diffMins > 0 ? diffMins : 0;
      } catch {
        return entry.time_until_appointment_minutes ?? null;
      }
    }
    return entry.time_until_appointment_minutes ?? null;
  }, [entry, nowTimestamp, today]);

  // Dynamic elapsed waiting time since arrival (الوقت المنقضي في الانتظار منذ الحضور)
  const liveElapsedWaitMinutes = useMemo(() => {
    if (!entry || !entry.arrival_time) return 0;
    try {
      const arrMs = new Date(entry.arrival_time).getTime();
      const elapsedMs = Math.max(0, nowTimestamp - arrMs);
      return Math.floor(elapsedMs / 60000);
    } catch {
      return entry.waiting_elapsed_minutes ?? 0;
    }
  }, [entry, nowTimestamp]);

  // Dynamic estimated wait time that decrements live and adjusts to clinic status
  const liveEstimatedWaitMinutes = useMemo(() => {
    if (!entry) return null;
    if (entry.status === 'CALLED' || entry.status === 'IN_SERVICE') return 0;
    if (entry.estimated_wait_status === 'ESTIMATING') return null;

    // Case A: Scheduled appointment is in the future
    if (entry.queue_state_label === 'BEFORE_APPOINTMENT' || (entry.is_future_appointment && liveRemainingMinutes !== null && liveRemainingMinutes > 0)) {
      const baseRemaining = liveRemainingMinutes ?? entry.time_until_appointment_minutes ?? 0;
      const delay = entry.doctor_delay_minutes ?? 0;
      return Math.max(1, baseRemaining + delay);
    }

    // Case B: Doctor delay for future slot
    if (entry.queue_state_label === 'DOCTOR_DELAYED' && entry.is_future_appointment && liveRemainingMinutes !== null && liveRemainingMinutes > 0) {
      const delay = entry.doctor_delay_minutes ?? 0;
      return Math.max(1, liveRemainingMinutes + delay);
    }

    // Case C: Active waiting in clinic (slot reached/passed or walk-in)
    const serverWait = entry.estimated_wait_minutes;
    if (serverWait === null || serverWait === undefined) return null;

    if (entry.people_ahead === 0 || entry.position === 1) {
      return Math.min(serverWait, 2);
    }

    const fetchMs = queueQuery.dataUpdatedAt || nowTimestamp;
    const elapsedMinsSinceFetch = Math.max(0, Math.floor((nowTimestamp - fetchMs) / 60000));
    const dynamicWait = serverWait - elapsedMinsSinceFetch;
    return Math.max(1, dynamicWait);
  }, [entry, liveRemainingMinutes, nowTimestamp, queueQuery.dataUpdatedAt]);

  // Active step index in queue
  let activeStep = 0;
  if (entry) {
    if (entry.status === 'WAITING') activeStep = 1;
    else if (entry.status === 'CALLED') activeStep = 1;
    else if (entry.status === 'IN_SERVICE') activeStep = 2;
    else if (entry.status === 'DONE' || entry.status === 'SKIPPED') activeStep = 3;
  }

  let step2Title = isAr ? 'في الانتظار' : 'Waiting in line';
  let step2Desc = entry ? (isAr ? `الترتيب #${entry.position}` : `Position #${entry.position}`) : '—';
  if (entry?.status === 'CALLED') {
    step2Title = isAr ? 'حان دورك الآن!' : 'Called Now!';
    step2Desc = isAr ? 'تفضل بالدخول لغرفة الكشف' : 'Proceed to consultation room';
  } else if (entry?.queue_state_label === 'BEFORE_APPOINTMENT') {
    step2Title = isAr ? 'موعدك لم يحن بعد' : 'Waiting for slot';
    step2Desc = entry.appointment_time
      ? (isAr ? `الموعد ${formatTime(entry.appointment_time, lang)}` : `At ${entry.appointment_time}`)
      : step2Desc;
  } else if (entry?.queue_state_label === 'DOCTOR_DELAYED') {
    step2Title = isAr ? 'الطبيب متأخر عن الجدول' : 'Doctor delayed';
    step2Desc = entry.doctor_delay_minutes
      ? (isAr ? `تأخير تقريبي +${entry.doctor_delay_minutes} دقيقة` : `Delay ~${entry.doctor_delay_minutes}m`)
      : step2Desc;
  }

  const steps = [
    { title: isAr ? 'تسجيل الحضور' : 'Check-in', desc: isAr ? 'تم تأكيد التواجد' : 'Confirmed' },
    { title: step2Title, desc: step2Desc },
    { title: isAr ? 'الكشف الطبي' : 'In Consultation', desc: isAr ? 'مع الطبيب' : 'With Doctor' },
    { title: isAr ? 'اكتمال الزيارة' : 'Completed', desc: isAr ? 'طباعة التقرير' : 'Report' },
  ];

  const handleRefresh = async () => {
    await Promise.all([
      queueQuery.refetch(),
      todayApptsQuery.refetch(),
      upcomingApptsQuery.refetch(),
    ]);
  };

  return (
    <div className="mx-auto max-w-3xl space-y-6 animate-fade-in pb-16">
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
        <PageHeader
          title={isAr ? 'تتبع الدور المباشر في العيادة' : t('nav.queueStatus')}
          description={isAr ? 'متابعة لحظية لدورك والوقت التقديري المتبقي دون الحاجة للانتظار في الممرات' : t('patient.queueStatusDesc')}
        />
        <Button
          size="sm"
          variant="secondary"
          onClick={handleRefresh}
          disabled={queueQuery.isFetching || todayApptsQuery.isFetching}
          className="self-start sm:self-auto min-h-11 rounded-xl gap-2 text-xs"
        >
          <IconRefresh size={14} className={cn((queueQuery.isFetching || todayApptsQuery.isFetching) && 'animate-spin')} />
          {isAr ? 'تحديث لحظي' : 'Refresh'}
        </Button>
      </div>

      {queueQuery.isLoading || todayApptsQuery.isLoading ? (
        <Skeleton className="h-96 w-full rounded-3xl" />
      ) : entry ? (
        // -------------------------------------------------------------
        // ACTIVE QUEUE TICKET VIEW (Patient is checked in)
        // -------------------------------------------------------------
        <div className="space-y-6">
          {/* Main Glowing Ticket Hero Card */}
          <div className="relative overflow-hidden rounded-3xl border border-teal-500/25 bg-gradient-to-br from-teal-500/10 via-cyan-500/5 to-primary-600/10 p-6 sm:p-8 backdrop-blur-2xl shadow-xl dark:shadow-[0_20px_60px_rgba(0,0,0,0.6)]">
            <div className="absolute -top-24 -end-24 w-72 h-72 rounded-full bg-teal-500/15 blur-3xl pointer-events-none" />
            <div className="absolute -bottom-24 -start-24 w-72 h-72 rounded-full bg-cyan-500/15 blur-3xl pointer-events-none" />

            <div className="relative z-10 flex flex-col items-center text-center">
              {/* Live Beacon */}
              <div className="inline-flex items-center gap-2 rounded-full border border-teal-500/30 bg-teal-500/10 px-4 py-1.5 text-xs font-semibold text-teal-700 dark:text-teal-300 mb-4 shadow-sm">
                <span className="beacon-dot text-emerald-500" />
                <span>{isAr ? 'تحديث حي ومباشر' : 'Live Syncing'}</span>
              </div>

              {/* Department & Date */}
              <h2 className="text-sm sm:text-base font-semibold text-slate-600 dark:text-slate-300">
                {(entry.department || queue?.department)
                  ? localizeDepartment((entry.department || queue?.department)!.name, t)
                  : (isAr ? 'العيادة التخصصية' : t('patient.queue'))}
                <span className="mx-2 opacity-40">·</span>
                {formatDate(entry.date || queue?.date || new Date().toISOString(), lang)}
              </h2>

              {/* Massive Ticket Badge */}
              <div className="mt-4 mb-3 flex flex-col items-center">
                <span className="text-xs uppercase tracking-widest font-bold text-teal-700 dark:text-teal-300 bg-teal-500/10 dark:bg-teal-500/20 px-3.5 py-1 rounded-full">
                  {isAr ? 'رقم التذكرة في العيادة' : 'Clinic Ticket Number'}
                </span>
                <div className="relative mt-2 flex h-28 w-28 sm:h-32 sm:w-32 items-center justify-center rounded-3xl bg-gradient-to-tr from-teal-600 to-cyan-500 text-white font-extrabold text-5xl sm:text-6xl shadow-2xl shadow-teal-500/40 ring-4 ring-white/20 dark:ring-teal-400/30">
                  {String(entry.ticket_number).padStart(2, '0')}
                </div>
              </div>

              {/* Status Badge */}
              <div className="mt-2">
                <QueueStateBadge label={entry.queue_state_label} status={entry.status} isAr={isAr} />
              </div>

              {/* High-priority dynamic status alerts */}
              {entry.status === 'CALLED' && (
                <div className="mt-5 w-full max-w-md animate-bounce">
                  <Alert variant="success" title={isAr ? '🔔 حان دورك الآن! يمكنك الدخول' : t('patient.yourTurn')}>
                    {isAr ? 'يرجى التوجه إلى غرفة الكشف فوراً، الطبيب بانتظارك حالياً.' : t('patient.proceedToRoom')}
                  </Alert>
                </div>
              )}
              {entry.status === 'IN_SERVICE' && (
                <div className="mt-5 w-full max-w-md">
                  <Alert variant="info" title={isAr ? 'أنت داخل الكشف الطبي حالياً' : t('patient.beingSeen')}>
                    {isAr ? 'جلسة الكشف جارية حالياً مع الطبيب. نرجو لك الشفاء العاجل والسلامة.' : t('patient.consultationInProgress')}
                  </Alert>
                </div>
              )}
              {entry.queue_state_label === 'BEFORE_APPOINTMENT' && entry.status === 'WAITING' && (
                <div className="mt-5 w-full max-w-md">
                  <Alert variant="info" title={isAr ? '🕒 موعد حجزك لم يحن بعد' : 'Scheduled Appointment in Future'}>
                    {isAr
                      ? `تم تأكيد تسجيل حضورك بنجاح. موعد الكشف المحدد في حجزك هو ${formatTime(entry.appointment_time, lang)}${liveRemainingMinutes !== null ? ` (متبقٍ عليه ${liveRemainingMinutes} دقيقة)` : ''}. سيبدأ استقبالك عند حلول الموعد.`
                      : `Check-in confirmed. Your scheduled appointment is at ${formatTime(entry.appointment_time, lang)}${liveRemainingMinutes !== null ? ` (${liveRemainingMinutes} mins remaining)` : ''}.`}
                  </Alert>
                </div>
              )}
              {entry.queue_state_label === 'DOCTOR_DELAYED' && entry.status === 'WAITING' && (
                <div className="mt-5 w-full max-w-md">
                  <Alert variant="warning" title={isAr ? '⚠️ تنبيه: تأخير تقديري في جدول العيادة' : 'Clinic Running Behind Schedule'}>
                    {isAr
                      ? `الطبيب متأخر عن الجدول بحوالي ${entry.doctor_delay_minutes || 10} دقيقة بسبب فحص الحالات السابقة. وقت الدخول التقديري المحدّث هو بعد ${liveEstimatedWaitMinutes ?? entry.estimated_wait_minutes} دقيقة تقريباً.`
                      : `The doctor is running approximately ${entry.doctor_delay_minutes} minutes behind schedule. Estimated wait is ${liveEstimatedWaitMinutes ?? entry.estimated_wait_minutes} mins.`}
                  </Alert>
                </div>
              )}

              {/* Status explanation note */}
              {entry.wait_explanation && !['CALLED', 'IN_SERVICE'].includes(entry.status) && (
                <p className="mt-3 text-xs font-semibold text-slate-700 dark:text-slate-300 max-w-lg mx-auto bg-white/70 dark:bg-slate-900/70 py-1.5 px-4 rounded-xl border border-teal-500/20 shadow-sm">
                  {entry.wait_explanation}
                </p>
              )}

              {/* Live Metric Stats Grid: Separating Queue Position, Appointment Time, and Expected Wait */}
              <div className="mt-6 grid w-full grid-cols-2 md:grid-cols-4 gap-3 text-start">
                {/* 1. Queue Position */}
                <div className="rounded-2xl border border-white/60 dark:border-slate-800 bg-white/70 dark:bg-slate-900/60 p-3.5 backdrop-blur-md">
                  <div className="flex items-center gap-1.5 text-[11px] font-semibold text-slate-500 dark:text-slate-400">
                    <IconUserCheck size={14} className="text-teal-500" />
                    <span>{isAr ? 'ترتيبك في الدور' : t('patient.position')}</span>
                  </div>
                  <div className="mt-1 text-2xl font-black text-slate-800 dark:text-slate-100">
                    {isAr ? `الرقم ${entry.position}` : `#${entry.position}`}
                  </div>
                  <span className="text-[10px] text-slate-400">
                    {entry.people_ahead !== undefined && entry.people_ahead !== null
                      ? (entry.people_ahead === 0
                          ? (isAr ? 'أنت التالي في طابور الطبيب!' : 'Next up in line!')
                          : (isAr ? `يسبقك ${entry.people_ahead} في طابور الطبيب` : `${entry.people_ahead} ahead in doctor line`))
                      : (entry.position === 1
                          ? (isAr ? 'أنت التالي في طابور الطبيب!' : 'Next up in line!')
                          : (isAr ? `يسبقك ${entry.position - 1} مرضى` : `${entry.position - 1} ahead`))}
                  </span>
                </div>

                {/* 2. Scheduled Slot & Remaining Countdown (Dedicated Section) */}
                <div className="rounded-2xl border border-white/60 dark:border-slate-800 bg-white/70 dark:bg-slate-900/60 p-3.5 backdrop-blur-md">
                  <div className="flex items-center gap-1.5 text-[11px] font-semibold text-slate-500 dark:text-slate-400">
                    <IconCalendar size={14} className="text-cyan-500" />
                    <span>{isAr ? 'موعد الحجز المحدد' : 'Scheduled Slot'}</span>
                  </div>
                  <div className="mt-1 text-2xl font-black text-cyan-600 dark:text-cyan-400 truncate">
                    {entry.appointment_time ? formatTime(entry.appointment_time, lang) : (isAr ? 'كشف فوري' : 'Walk-in')}
                  </div>
                  <span className="text-[10px] text-slate-400">
                    {liveRemainingMinutes !== null && liveRemainingMinutes > 0
                      ? (isAr ? `⏳ متبقٍ للموعد: ${liveRemainingMinutes} دقيقة` : `⏳ In ${liveRemainingMinutes} mins`)
                      : liveRemainingMinutes === 0 && entry.is_future_appointment
                      ? (isAr ? '🔔 حان موعد الحجز المحدد' : '🔔 Slot time reached')
                      : entry.appointment_time
                      ? (isAr ? `موعد اليوم (${formatTime(entry.appointment_time, lang)})` : `Today slot (${formatTime(entry.appointment_time, lang)})`)
                      : (isAr ? 'حضور مباشر بدون حجز' : 'Walk-in registration')}
                  </span>
                </div>

                {/* 3. Estimated Wait Time (Dedicated Section) */}
                <div className="rounded-2xl border border-white/60 dark:border-slate-800 bg-white/70 dark:bg-slate-900/60 p-3.5 backdrop-blur-md">
                  <div className="flex items-center gap-1.5 text-[11px] font-semibold text-slate-500 dark:text-slate-400">
                    <IconClock size={14} className="text-amber-500" />
                    <span>{isAr ? 'وقت الانتظار المتوقع' : t('patient.estWait')}</span>
                  </div>
                  <div className="mt-1 text-2xl font-black text-amber-600 dark:text-amber-400">
                    {entry.status === 'CALLED'
                      ? (isAr ? 'ادخل الآن' : 'Enter Now')
                      : entry.status === 'IN_SERVICE'
                      ? (isAr ? 'داخل الكشف' : 'In Room')
                      : entry.estimated_wait_status === 'ESTIMATING'
                      ? (isAr ? 'قيد التحديث' : 'Updating')
                      : liveEstimatedWaitMinutes !== null
                      ? (liveEstimatedWaitMinutes <= 1 && (entry.people_ahead === 0 || entry.position === 1)
                          ? (isAr ? 'الاستدعاء وشيك' : 'Calling Soon')
                          : `${liveEstimatedWaitMinutes} ${isAr ? 'دقيقة' : 'mins'}`)
                      : '—'}
                  </div>
                  <span className="text-[10px] text-slate-400">
                    {entry.estimated_wait_status === 'ESTIMATING'
                      ? (isAr ? 'سيتم تحديث وقت الانتظار قريباً' : 'Wait estimate updating soon')
                      : (liveEstimatedWaitMinutes ?? 0) <= 1 && (entry.people_ahead === 0 || entry.position === 1)
                      ? (isAr ? 'أنت التالي في الطابور · يرجى الاستعداد' : 'Next in line · Please be ready')
                      : entry.doctor_delay_minutes && entry.doctor_delay_minutes > 0
                      ? (isAr ? `تأخير متوقع: +${entry.doctor_delay_minutes} دقيقة` : `Delay: +${entry.doctor_delay_minutes}m`)
                      : entry.avg_service_minutes
                      ? (isAr ? `متوسط الكشف: ${entry.avg_service_minutes} دقيقة` : `Avg: ${entry.avg_service_minutes}m/visit`)
                      : (isAr ? 'تقدير متجدد لحظياً' : 'Live dynamic estimate')}
                  </span>
                </div>

                {/* 4. Doctor & Clinic */}
                <div className="rounded-2xl border border-white/60 dark:border-slate-800 bg-white/70 dark:bg-slate-900/60 p-3.5 backdrop-blur-md">
                  <div className="flex items-center gap-1.5 text-[11px] font-semibold text-slate-500 dark:text-slate-400">
                    <IconUser size={14} className="text-purple-500" />
                    <span>{isAr ? 'الطبيب المعالج' : t('common.doctor')}</span>
                  </div>
                  <div className="mt-1 text-xs font-bold text-slate-800 dark:text-slate-100 truncate">
                    {entry.doctor?.name ? localizeDoctorName(entry.doctor.name, lang) : (isAr ? 'طبيب النوبة' : 'Duty Doctor')}
                  </div>
                  <span className="text-[10px] text-slate-400 truncate block">
                    {isAr
                      ? `وقت الحضور: ${formatTime(entry.arrival_time, lang)} (${liveElapsedWaitMinutes} د في الانتظار)`
                      : `Arrived: ${formatTime(entry.arrival_time, lang)} (${liveElapsedWaitMinutes}m waiting)`}
                  </span>
                </div>
              </div>
            </div>
          </div>

          {/* Stepper Card */}
          <div className="rounded-3xl border border-slate-200/80 dark:border-slate-800 bg-white/80 dark:bg-slate-900/80 p-6 backdrop-blur-xl shadow-sm">
            <h3 className="text-sm font-bold text-slate-800 dark:text-slate-100 mb-6">
              {isAr ? 'مراحل زيارتك الطبية' : 'Visit Progress'}
            </h3>
            <div className="grid grid-cols-2 md:grid-cols-4 gap-4 relative">
              {steps.map((st, i) => {
                const isPassed = i < activeStep;
                const isCurrent = i === activeStep;
                return (
                  <div key={st.title} className="flex flex-col items-center text-center relative z-10">
                    <div
                      className={cn(
                        'flex h-11 w-11 items-center justify-center rounded-2xl text-xs font-bold transition-all duration-300 shadow-sm',
                        isPassed && 'bg-emerald-500 text-white shadow-emerald-500/20',
                        isCurrent && 'bg-teal-600 text-white ring-4 ring-teal-500/20 shadow-lg shadow-teal-500/30 scale-105 animate-pulse',
                        !isPassed && !isCurrent && 'bg-slate-100 dark:bg-slate-800 text-slate-400',
                      )}
                    >
                      {isPassed ? <IconCheck size={16} /> : i + 1}
                    </div>
                    <span className={cn('mt-2 text-xs font-bold', isCurrent ? 'text-teal-600 dark:text-teal-400' : 'text-slate-700 dark:text-slate-300')}>
                      {st.title}
                    </span>
                    <span className="text-[11px] text-slate-400 mt-0.5">{st.desc}</span>
                  </div>
                );
              })}
            </div>
          </div>
        </div>
      ) : nearestAppt ? (
        // -------------------------------------------------------------
        // PATIENT HAS AN UPCOMING APPOINTMENT (Self Check-in Portal)
        // -------------------------------------------------------------
        <div className="space-y-6">
          <div className="relative overflow-hidden rounded-3xl border-2 border-teal-500/30 bg-gradient-to-br from-teal-500/15 via-slate-900/80 to-cyan-500/10 p-6 sm:p-8 backdrop-blur-2xl shadow-2xl">
            <div className="flex flex-col md:flex-row md:items-center justify-between gap-6">
              <div className="space-y-4 flex-1">
                <div className="inline-flex items-center gap-2 rounded-full border border-teal-500/40 bg-teal-500/15 px-3.5 py-1 text-xs font-black text-teal-700 dark:text-teal-300">
                  <span className={cn('h-2 w-2 rounded-full animate-ping', isTodayAppt ? 'bg-emerald-400' : 'bg-teal-400')} />
                  <span>
                    {isTodayAppt
                      ? (isAr ? 'لديك موعد كشف مؤكد لليوم' : 'You Have an Appointment Today')
                      : (isAr ? `أقرب موعد قادم (${formatDate(nearestAppt.date, lang)})` : `Nearest Upcoming Appointment (${formatDate(nearestAppt.date, lang)})`)}
                  </span>
                </div>

                <div className="flex items-center gap-4">
                  <img
                    src={getDoctorAvatar(nearestAppt.doctor?.name)}
                    alt={nearestAppt.doctor?.name || 'Doctor'}
                    className="h-16 w-16 rounded-2xl object-cover ring-2 ring-teal-500/40 shadow-md shrink-0"
                  />
                  <div>
                    <h3 className="text-lg sm:text-xl font-black text-slate-900 dark:text-white">
                      {nearestAppt.doctor
                        ? localizeDoctorFullName(nearestAppt.doctor.title, nearestAppt.doctor.name, lang)
                        : (isAr ? 'طبيب متخصص' : 'Specialist Doctor')}
                    </h3>
                    <p className="text-xs sm:text-sm font-semibold text-teal-600 dark:text-teal-400 mt-0.5">
                      {nearestAppt.department
                        ? localizeDepartment(nearestAppt.department.name, t)
                        : (isAr ? 'العيادة التخصصية' : 'Clinic')}
                    </p>
                    <p className="text-xs text-slate-500 dark:text-slate-400 flex items-center gap-1.5 mt-1">
                      <IconMapPin size={13} className="text-rose-500 shrink-0" />
                      <span>{nearestAppt.hospital ? localizeHospital(nearestAppt.hospital.name, t) : ''}</span>
                    </p>
                  </div>
                </div>

                {/* Appointment timing card */}
                <div className="inline-flex flex-wrap items-center gap-3 rounded-2xl border border-teal-500/20 bg-white/70 dark:bg-slate-950/60 p-3 text-xs text-slate-800 dark:text-slate-200">
                  <div className="flex items-center gap-1.5 font-bold">
                    <IconCalendar size={15} className="text-teal-500" />
                    <span>{formatDate(nearestAppt.date, lang)}</span>
                  </div>
                  <span>•</span>
                  <div className="flex items-center gap-1.5 font-bold text-teal-600 dark:text-teal-300">
                    <IconClock size={15} className="text-cyan-500" />
                    <span>{formatTime(nearestAppt.start_time, lang)}</span>
                  </div>
                </div>

                <p className="text-xs text-slate-600 dark:text-slate-300 leading-relaxed max-w-xl">
                  {isCheckInEligible
                    ? (isAr
                        ? 'لا تحتاج إلى الوقوف أمام موظف الاستقبال أو الانتظار في الممرات! يمكنك الآن تأكيد حضورك إلكترونياً بنقرة واحدة لتحصل على رقم تذكرتك وتبدأ بمتابعة دورك التنازلي دون الحاجة للانتظار.'
                        : 'No need to wait at the reception desk! You can now self check-in with one click to get your queue ticket and track your turn in real-time from anywhere.')
                    : (isAr
                        ? `تأكيد الحضور الذاتي وسحب التذكرة يفتح تلقائياً قبل الموعد بـ 48 ساعة (${formatDate(nearestAppt.date, lang)}). سنقوم بتنبيهك بإشعار عندما يحين موعد التحرك!`
                        : `Queue tracking and online check-in will open 48 hours before the appointment day (${formatDate(nearestAppt.date, lang)}). We'll notify you when it's time to head to the hospital!`)}
                </p>
              </div>

              {/* Big Action Check-in Button */}
              <div className="flex flex-col items-center justify-center shrink-0 border-t md:border-t-0 md:border-s border-teal-500/20 pt-4 md:pt-0 md:ps-6">
                {isCheckInEligible ? (
                  <>
                    <Button
                      size="lg"
                      loading={checkInMutation.isPending}
                      onClick={() => checkInMutation.mutate(nearestAppt.id)}
                      className="rounded-2xl text-xs sm:text-sm font-black py-4 px-6 sm:px-8 bg-gradient-to-r from-teal-500 to-cyan-500 hover:from-teal-400 hover:to-cyan-400 text-slate-950 shadow-glow active:scale-95 transition-all w-full sm:w-auto flex items-center justify-center gap-2 cursor-pointer"
                    >
                      <IconUserCheck size={18} />
                      <span>
                        {isTodayAppt
                          ? (isAr ? 'تسجيل حضوري واستلام رقم التذكرة ⚡' : 'Self Check-in & Get Ticket ⚡')
                          : (isAr ? 'تأكيد الحضور واستلام رقم التذكرة ⚡' : 'Confirm Attendance & Get Ticket ⚡')}
                      </span>
                    </Button>
                    <span className="text-[11px] text-teal-600 dark:text-teal-400 font-semibold mt-2.5 text-center">
                      {isAr ? 'سحب تذكرة فورية في طابور العيادة' : 'Instant ticket in live queue'}
                    </span>
                  </>
                ) : (
                  <div className="flex flex-col items-center gap-2.5">
                    <Button size="sm" variant="secondary" disabled className="rounded-xl opacity-75">
                      <IconClock size={14} className="me-1.5" />
                      {isAr ? 'تأكيد الحضور يفتح قبل الموعد بـ 48 ساعة' : 'Check-in opens 48h before'}
                    </Button>
                    <Link to="/appointments">
                      <Button size="sm" variant="subtle" className="rounded-xl text-xs">
                        <IconCalendar size={13} className="me-1.5" />
                        {t('nav.myAppointments')}
                      </Button>
                    </Link>
                  </div>
                )}
              </div>
            </div>

            {/* If patient has multiple appointments, show notice about the next one */}
            {sortedUpcomingAppts.length > 1 && (
              <div className="mt-5 pt-4 border-t border-teal-500/20 flex flex-wrap items-center justify-between gap-3 text-xs">
                <div className="text-slate-600 dark:text-slate-400 flex items-center gap-1.5">
                  <IconCalendar size={14} className="text-teal-500 shrink-0" />
                  <span>
                    {isAr
                      ? `لديك أيضاً موعد لاحق: ${sortedUpcomingAppts[1].doctor?.name ? localizeDoctorName(sortedUpcomingAppts[1].doctor.name, lang) : (isAr ? 'طبيب' : 'Doctor')} (${formatDate(sortedUpcomingAppts[1].date, lang)})`
                      : `You also have another appointment on ${formatDate(sortedUpcomingAppts[1].date, lang)}`}
                  </span>
                </div>
                <Link to="/appointments" className="text-teal-600 dark:text-teal-400 font-bold hover:underline">
                  {isAr ? 'عرض كل المواعيد ←' : 'View all appointments →'}
                </Link>
              </div>
            )}
          </div>
        </div>
      ) : queueQuery.isError || todayApptsQuery.isError ? (
        // -------------------------------------------------------------
        // QUERY FAILED — explicit retryable error (never a false "empty")
        // -------------------------------------------------------------
        <ErrorState
          title={isAr ? 'تعذر تحميل حالة الطابور' : 'Could not load queue status'}
          description={isAr ? 'حدث خطأ أثناء جلب بيانات الطابور أو مواعيدك. تحقق من اتصالك وأعد المحاولة.' : 'Something went wrong while loading your live queue or appointments. Check your connection and try again.'}
          onRetry={() => void handleRefresh()}
          retryLabel={isAr ? 'إعادة المحاولة' : 'Retry'}
          className="rounded-3xl border border-slate-200/80 dark:border-slate-800 bg-white/70 dark:bg-slate-900/60 backdrop-blur-xl"
        />
      ) : (
        // -------------------------------------------------------------
        // NO APPOINTMENTS AT ALL
        // -------------------------------------------------------------
        <Card className="rounded-3xl border-slate-200/80 dark:border-slate-800 bg-white/70 dark:bg-slate-900/60 backdrop-blur-xl">
          <CardContent className="py-12">
            <EmptyState
              title={isAr ? 'لا يوجد لديك مواعيد أو طابور انتظار حالياً' : t('patient.notInQueue')}
              description={
                isAr
                  ? 'قم بحجز موعد مع طبيبك في أي عيادة، وسيظهر لك تتبع الطابور وتسجيل الحضور المباشر هنا فوراً.'
                  : t('patient.notInQueueDesc')
              }
              action={
                <div className="flex flex-wrap items-center justify-center gap-3">
                  <Link to="/book">
                    <Button size="sm" variant="primary" className="rounded-xl">
                      <IconPulse size={14} className="me-1.5" />
                      {isAr ? 'حجز موعد الآن' : t('patient.bookNew')}
                    </Button>
                  </Link>
                  <Link to="/appointments">
                    <Button size="sm" variant="secondary" className="rounded-xl">
                      <IconCalendar size={14} className="me-1.5" />
                      {t('nav.myAppointments')}
                    </Button>
                  </Link>
                </div>
              }
            />
          </CardContent>
        </Card>
      )}

      {/* Guidelines Footer */}
      <div className="flex flex-col sm:flex-row items-center justify-between gap-3 rounded-2xl border border-slate-200/60 dark:border-slate-800/80 bg-slate-50/70 dark:bg-slate-900/50 p-4 text-xs text-slate-500 dark:text-slate-400">
        <div className="flex items-center gap-2 text-center sm:text-start">
          <IconPulse size={16} className="shrink-0 text-teal-500" />
          <span>
            {isAr
              ? 'يتم تحديث الترتيب والوقت التقديري تلقائياً بحسب سرعة إنهاء الكشف الطبي في العيادة.'
              : 'Queue estimates update in real-time according to consultation pace.'}
          </span>
        </div>
        <Link to="/assistant">
          <Button size="sm" variant="ghost" className="rounded-xl text-teal-600 dark:text-teal-400 text-xs shrink-0">
            {isAr ? 'اسأل المساعد الذكي' : 'Ask AI Assistant'}
          </Button>
        </Link>
      </div>
    </div>
  );
}
