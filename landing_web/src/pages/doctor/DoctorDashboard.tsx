import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { appointmentsApi } from '@/api/appointments';
import { queuesApi } from '@/api/queues';
import { AppointmentsTable } from '@/components/AppointmentsTable';
import { Can, FlowStrip, Kpi, Panel, QuickActions } from '@/components/dashboard/kit';
import { GreetingHero } from '@/components/GreetingHero';
import { QueueStatusBadge } from '@/components/StatusBadge';
import { Card, CardContent } from '@/components/ui/Card';
import { ErrorState } from '@/components/ui/ErrorState';
import { Skeleton } from '@/components/ui/Skeleton';
import { useToast } from '@/components/ui/Toast';
import {
  IconActivity,
  IconBarChart,
  IconCheck,
  IconClock,
  IconGlobe,
  IconList,
  IconLoader,
  IconStethoscope,
  IconUsers,
} from '@/components/ui/icons';
import { useAuth } from '@/auth/AuthContext';
import { useT, useLang } from '@/i18n';
import { localizeHospital } from '@/i18n/helpers';
import { cn, todayStr } from '@/lib/utils';
import type { Appointment, AppointmentListParams } from '@/types/api';

/** Scope params for "my" appointments: doctor_id when known, else mine=true. */
export function useDoctorScope(): AppointmentListParams {
  const { doctorProfileId } = useAuth();
  return doctorProfileId ? { doctor_id: doctorProfileId } : { mine: true };
}

export default function DoctorDashboard() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const { user, activeHospital } = useAuth();
  const toast = useToast();
  const queryClient = useQueryClient();
  const today = todayStr();
  const scope: AppointmentListParams = useDoctorScope();

  const [activeTab, setActiveTab] = useState<'today' | 'upcoming'>('today');

  const todayQuery = useQuery({
    queryKey: ['appointments', 'doctor-today', scope, activeHospital?.id],
    queryFn: () => appointmentsApi.list({ ...scope, date: today, page_size: 100 }),
    refetchInterval: 20_000,
  });

  const upcomingQuery = useQuery({
    queryKey: ['appointments', 'doctor-upcoming', scope, activeHospital?.id],
    queryFn: () => appointmentsApi.list({ ...scope, page_size: 50 }),
    refetchInterval: 30_000,
  });

  const queueQuery = useQuery({
    queryKey: ['queues', 'doctor-peek', activeHospital?.id],
    queryFn: () => queuesApi.list({}),
    refetchInterval: 15_000,
  });

  const todayItems: Appointment[] = todayQuery.data?.items ?? [];
  const upcomingItems: Appointment[] = upcomingQuery.data?.items ?? [];

  // If today is empty, automatically provide access to upcoming appointments
  const displayItems = activeTab === 'today' && todayItems.length > 0 ? todayItems : (activeTab === 'today' && todayItems.length === 0 && upcomingItems.length > 0 ? upcomingItems : (activeTab === 'upcoming' ? upcomingItems : todayItems));
  const isShowingUpcomingFallback = activeTab === 'today' && todayItems.length === 0 && upcomingItems.length > 0;

  const waitingToday = todayItems.length > 0
    ? todayItems.filter((a) => a.status === 'ARRIVED' || a.status === 'WAITING').length
    : upcomingItems.filter((a) => a.status === 'ARRIVED' || a.status === 'WAITING').length;
  const inConsultationToday = todayItems.length > 0
    ? todayItems.filter((a) => a.status === 'IN_CONSULTATION').length
    : upcomingItems.filter((a) => a.status === 'IN_CONSULTATION').length;
  const completedToday = todayItems.length > 0
    ? todayItems.filter((a) => a.status === 'COMPLETED').length
    : upcomingItems.filter((a) => a.status === 'COMPLETED').length;
  const totalToday = todayItems.length > 0 ? todayItems.length : upcomingItems.length;

  // Flatten active queue entries
  const queueEntries = (queueQuery.data ?? []).flatMap((q) =>
    q.entries.map((e) => ({ ...e, queue: q })),
  );

  const waitingEntries = queueEntries.filter((e) => e.status === 'WAITING');
  const inServiceEntries = queueEntries.filter((e) => e.status === 'CALLED' || e.status === 'IN_SERVICE');

  const nextWaitingEntry = useMemo(() => {
    return waitingEntries[0] ?? null;
  }, [waitingEntries]);

  const currentPatientEntry = useMemo(() => {
    return inServiceEntries[0] ?? null;
  }, [inServiceEntries]);

  // Call Next Mutation
  const callMutation = useMutation({
    mutationFn: (entryId: string) => queuesApi.callEntry(entryId),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['queues'] });
      void queryClient.invalidateQueries({ queryKey: ['appointments'] });
      toast.success(
        isAr ? 'تم استدعاء المريض بنجاح!' : 'Next patient called successfully!',
        nextWaitingEntry?.patient?.name
          ? `${nextWaitingEntry.patient.name} · ${isAr ? `تذكرة #${nextWaitingEntry.ticket_number}` : `Ticket #${nextWaitingEntry.ticket_number}`}`
          : undefined,
      );
    },
    onError: (e: any) => {
      toast.error(isAr ? 'تعذر استدعاء المريض' : 'Call failed', e?.message);
    },
  });

  // Complete consultation mutation
  const completeMutation = useMutation({
    mutationFn: (entryId: string) => queuesApi.completeEntry(entryId),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['queues'] });
      void queryClient.invalidateQueries({ queryKey: ['appointments'] });
      toast.success(isAr ? 'تم إنهاء الكشف بنجاح.' : 'Consultation marked as completed.');
    },
    onError: (e: any) => {
      toast.error(isAr ? 'تعذر إنهاء الكشف' : 'Failed to complete', e?.message);
    },
  });

  return (
    <div className="space-y-5 sm:space-y-6">
      <GreetingHero
        name={user?.full_name}
        roleKey="DOCTOR"
        roleIcon={<IconStethoscope size={12} />}
        scope={{
          label: localizeHospital(activeHospital?.name, t),
          tone: 'hospital',
          icon: <IconGlobe size={11} />,
        }}
        subtitle={
          isAr
            ? 'لوحة العيادة السريرية: المريض الحالي، استدعاء الطابور، وجدول كشوفات اليوم.'
            : "Clinical Operations: current patient, queue caller, and today's schedule."
        }
        actions={
          <>
            <button
              type="button"
              disabled={!nextWaitingEntry || callMutation.isPending}
              onClick={() => {
                if (nextWaitingEntry) callMutation.mutate(nextWaitingEntry.id);
              }}
              className="flex h-11 items-center gap-1.5 rounded-xl bg-gradient-to-r from-teal-500 to-cyan-500 px-4 text-xs font-black text-white shadow-[0_4px_16px_rgba(20,184,166,0.35)] transition-all hover:brightness-105 active:scale-95 disabled:opacity-40 disabled:pointer-events-none"
            >
              {callMutation.isPending && <IconLoader size={13} className="animate-spin" />}
              📢 {isAr ? 'استدعاء المريض التالي' : 'Call Next Patient'}
            </button>
            <Link
              to="/queue"
              className="flex h-11 items-center gap-1.5 rounded-xl border border-slate-300/80 bg-white/70 px-4 text-xs font-bold text-slate-700 backdrop-blur-xl transition-all hover:bg-white active:scale-95 dark:border-white/10 dark:bg-slate-900/60 dark:text-slate-200 dark:hover:bg-slate-800"
            >
              <IconActivity size={14} /> {t('nav.queueBoard')}
            </Link>
          </>
        }
      />

      {/* Hero Active Patient / Next Caller Banner */}
      <div className="relative overflow-hidden rounded-3xl border border-teal-500/30 bg-gradient-to-r from-teal-500/10 via-cyan-500/5 to-blue-500/10 p-5 sm:p-6 backdrop-blur-xl shadow-sm">
        <div className="flex flex-col md:flex-row md:items-center justify-between gap-5">
          <div className="flex items-center gap-4">
            <span className="flex h-14 w-14 shrink-0 items-center justify-center rounded-2xl bg-teal-500/20 text-teal-600 dark:text-teal-400 border border-teal-500/30">
              <IconActivity size={28} className={cn(currentPatientEntry && 'animate-pulse')} />
            </span>
            <div>
              <div className="flex flex-wrap items-center gap-2">
                {currentPatientEntry ? (
                  <span className="rounded-full bg-emerald-500/15 border border-emerald-500/30 px-3 py-0.5 text-xs font-black text-emerald-700 dark:text-emerald-300">
                    ● {isAr ? 'المريض الحالي داخل العيادة' : 'Patient in Consultation'}
                  </span>
                ) : (
                  <span className="rounded-full bg-slate-500/10 border border-slate-500/20 px-3 py-0.5 text-xs font-bold text-slate-600 dark:text-slate-300">
                    {isAr ? 'العيادة جاهزة للمريض التالي' : 'Clinic Ready'}
                  </span>
                )}
                {waitingEntries.length > 0 && (
                  <span className="rounded-full bg-amber-500/15 border border-amber-500/30 px-2.5 py-0.5 text-xs font-bold text-amber-700 dark:text-amber-300">
                    {isAr ? `${waitingEntries.length} في صالة الانتظار` : `${waitingEntries.length} waiting`}
                  </span>
                )}
              </div>

              {currentPatientEntry ? (
                <div className="mt-1">
                  <h3 className="text-base sm:text-lg font-black text-slate-900 dark:text-white" dir="auto">
                    {currentPatientEntry.patient?.name ?? 'مريض'} · {isAr ? `تذكرة #${currentPatientEntry.ticket_number}` : `Ticket #${currentPatientEntry.ticket_number}`}
                  </h3>
                  <p className="text-xs text-slate-500 dark:text-slate-400 mt-0.5">
                    {isAr
                      ? `وقت الدخول: ${String(currentPatientEntry.service_start || currentPatientEntry.called_time || '').slice(11, 16) || 'الآن'}`
                      : `Entry time: ${String(currentPatientEntry.service_start || currentPatientEntry.called_time || '').slice(11, 16) || 'now'}`}
                  </p>
                </div>
              ) : nextWaitingEntry ? (
                <div className="mt-1">
                  <h3 className="text-sm sm:text-base font-bold text-slate-800 dark:text-slate-200" dir="auto">
                    {isAr ? 'المريض التالي المرشح:' : 'Next patient ready:'}{' '}
                    <span className="font-extrabold text-teal-600 dark:text-teal-400">
                      {nextWaitingEntry.patient?.name ?? 'مريض'} (#{nextWaitingEntry.ticket_number})
                    </span>
                  </h3>
                  <p className="text-xs text-slate-500 dark:text-slate-400">
                    {isAr ? 'اضغط على زر الاستدعاء لمناداة المريض ودخوله العيادة.' : 'Press call button to call patient into room.'}
                  </p>
                </div>
              ) : (
                <p className="mt-1 text-xs sm:text-sm font-semibold text-slate-600 dark:text-slate-400">
                  {isAr
                    ? 'لا يوجد مرضى في قائمة الانتظار حالياً. ستظهر الأسماء فور تسجيل حضورهم بالاستقبال.'
                    : 'No patients waiting in queue right now. Names appear as they check in.'}
                </p>
              )}
            </div>
          </div>

          {/* Quick action buttons */}
          <div className="flex flex-wrap items-center gap-2">
            {currentPatientEntry && (
              <button
                type="button"
                disabled={completeMutation.isPending}
                onClick={() => completeMutation.mutate(currentPatientEntry.id)}
                className="flex h-11 items-center gap-1.5 rounded-xl bg-emerald-600 px-4 text-xs font-bold text-white shadow-sm transition-all hover:bg-emerald-700 active:scale-95 disabled:opacity-50"
              >
                {completeMutation.isPending && <IconLoader size={13} className="animate-spin" />}
                <IconCheck size={14} /> {isAr ? 'إنهاء الكشف الحالي' : 'Finish Consultation'}
              </button>
            )}

            {nextWaitingEntry && (
              <button
                type="button"
                disabled={callMutation.isPending}
                onClick={() => callMutation.mutate(nextWaitingEntry.id)}
                className="flex h-11 items-center gap-1.5 rounded-xl bg-gradient-to-r from-teal-500 to-cyan-500 px-4 text-xs font-black text-white shadow-[0_4px_16px_rgba(20,184,166,0.35)] transition-all hover:brightness-105 active:scale-95 disabled:opacity-50"
              >
                {callMutation.isPending && <IconLoader size={13} className="animate-spin" />}
                📢 {isAr ? 'استدعاء المريض' : 'Call Patient'}
              </button>
            )}
          </div>
        </div>
      </div>

      {/* Clinical KPI Row */}
      <div className="grid grid-cols-1 gap-3 min-[520px]:grid-cols-2 xl:grid-cols-4">
        <Kpi
          label={isAr ? 'إجمالي مواعيدي اليوم' : 'My appointments today'}
          value={totalToday}
          hint={isAr ? `${completedToday} تم إنهاء كشفهم` : `${completedToday} completed`}
          icon={<IconUsers size={20} />}
          tone="blue"
          loading={todayQuery.isLoading}
        />
        <Kpi
          label={isAr ? 'في الانتظار بالعيادة' : 'Waiting outside'}
          value={waitingToday}
          hint={isAr ? 'حضروا وجاهزون للكشف' : 'checked-in and waiting'}
          icon={<IconClock size={20} />}
          tone={waitingToday > 0 ? 'amber' : 'teal'}
          loading={todayQuery.isLoading}
        />
        <Kpi
          label={isAr ? 'قيد الكشف الآن' : 'In consultation'}
          value={inConsultationToday}
          hint={isAr ? 'داخل غرفة الفحص' : 'inside examination room'}
          icon={<IconActivity size={20} />}
          tone="violet"
          loading={todayQuery.isLoading}
        />
        <Kpi
          label={isAr ? 'تم إنهاء كشفهم' : 'Seen / completed'}
          value={completedToday}
          hint={isAr ? 'أتموا الاستشارة بنجاح' : 'consultation finished'}
          icon={<IconCheck size={20} />}
          tone="emerald"
          loading={todayQuery.isLoading}
        />
      </div>

      {/* Main Grid: My Schedule vs. Clinic Queue & Links */}
      <div className="grid gap-5 xl:grid-cols-3">
        {/* Schedule Table (col-span-2) */}
        <div className="xl:col-span-2">
          <Panel
            title={
              <div className="flex flex-wrap items-center justify-between gap-3 w-full">
                <span>{isAr ? (activeTab === 'today' && !isShowingUpcomingFallback ? 'جدول مواعيدي اليوم' : 'المواعيد القادمة بالعيادة') : (activeTab === 'today' && !isShowingUpcomingFallback ? "My Schedule Today" : "Upcoming Clinic Schedule")}</span>
                <div className="flex items-center gap-1.5 rounded-xl bg-slate-100 dark:bg-slate-800/80 p-1 text-xs">
                  <button
                    type="button"
                    onClick={() => setActiveTab('today')}
                    className={cn(
                      'rounded-lg px-2.5 py-1 font-bold transition-all',
                      activeTab === 'today'
                        ? 'bg-white dark:bg-slate-900 text-teal-700 dark:text-teal-300 shadow-xs'
                        : 'text-slate-500 hover:text-slate-800 dark:hover:text-slate-200',
                    )}
                  >
                    {isAr ? `اليوم (${todayItems.length})` : `Today (${todayItems.length})`}
                  </button>
                  <button
                    type="button"
                    onClick={() => setActiveTab('upcoming')}
                    className={cn(
                      'rounded-lg px-2.5 py-1 font-bold transition-all',
                      activeTab === 'upcoming'
                        ? 'bg-white dark:bg-slate-900 text-teal-700 dark:text-teal-300 shadow-xs'
                        : 'text-slate-500 hover:text-slate-800 dark:hover:text-slate-200',
                    )}
                  >
                    {isAr ? `القادمة (${upcomingItems.length})` : `Upcoming (${upcomingItems.length})`}
                  </button>
                </div>
              </div>
            }
            subtitle={
              isShowingUpcomingFallback
                ? (isAr ? `تم تحويل العرض تلقائياً لأقرب مواعيد قادمة (${upcomingItems.length} موعد) لعدم وجود حجوزات لليوم.` : `Showing upcoming appointments (${upcomingItems.length}) as today is clear.`)
                : (isAr ? 'استعراض مواعيد المرضى المحجوزة، الحالات، وأوقات الزيارة.' : 'Booked patients, statuses, and visit slot times.')
            }
          >
            {todayQuery.isError && upcomingQuery.isError ? (
              <ErrorState
                title={isAr ? 'تعذر تحميل الجدول' : "Could not load schedule"}
                description={isAr ? 'حدث خطأ أثناء جلب مواعيد الطبيب.' : 'Error loading schedule.'}
                onRetry={() => {
                  void todayQuery.refetch();
                  void upcomingQuery.refetch();
                }}
                retryLabel={isAr ? 'إعادة المحاولة' : 'Retry'}
              />
            ) : (
              <div className="-mx-4 -mb-4 sm:-mx-5">
                <AppointmentsTable
                  appointments={displayItems}
                  loading={todayQuery.isLoading || upcomingQuery.isLoading}
                  showHospital={false}
                  showPatient
                  emptyTitle={t('doctor.noAppointmentsToday')}
                  emptyDescription={t('doctor.scheduleClear')}
                />
              </div>
            )}
          </Panel>
        </div>

        {/* Quick Links & Clinical Tools (col-span-1) */}
        <div className="space-y-4">
          <Panel
            title={isAr ? 'أدوات العيادة' : 'Clinical Quick Actions'}
            subtitle={isAr ? 'روابط سريعة لملفات وإحصاءات الطبيب' : 'Fast links for schedules and stats'}
          >
            <QuickActions
              actions={[
                {
                  key: 'upcoming',
                  label: isAr ? 'المواعيد القادمة للأيام المقبلة' : 'Upcoming Schedule',
                  icon: <IconList size={16} />,
                  to: '/upcoming',
                  primary: true,
                },
                {
                  key: 'stats',
                  label: isAr ? 'إحصاءاتي وأدائي السريري' : 'My Clinical Performance',
                  icon: <IconBarChart size={16} />,
                  to: '/stats',
                },
                {
                  key: 'queue',
                  label: isAr ? 'لوحة الطابور والمناداة' : 'Open Queue Board',
                  icon: <IconActivity size={16} />,
                  to: '/queue',
                },
              ]}
            />
          </Panel>

          {/* Queue Line for this Doctor */}
          <Panel
            title={isAr ? 'طابور المرضى بالعيادة' : 'Clinic Queue Line'}
            subtitle={isAr ? 'قائمة المنتظرين حسب أسبقية الحضور' : 'Waiting line by arrival'}
            action={
              <Link to="/queue" className="text-xs font-bold text-teal-600 hover:underline dark:text-teal-400">
                {isAr ? 'لوحة الطابور' : 'Queue Board'} →
              </Link>
            }
          >
            {queueQuery.isLoading ? (
              <div className="space-y-2">
                {Array.from({ length: 3 }).map((_, i) => (
                  <Skeleton key={i} className="h-10 rounded-xl" />
                ))}
              </div>
            ) : waitingEntries.length === 0 ? (
              <p className="py-6 text-center text-xs text-slate-400 dark:text-slate-500">
                {isAr ? 'لا يوجد مرضى في طابور الانتظار حالياً.' : 'No patients waiting in queue.'}
              </p>
            ) : (
              <ul className="divide-y divide-slate-100 dark:divide-white/5">
                {waitingEntries.slice(0, 6).map((e) => (
                  <li key={e.id} className="flex items-center justify-between py-2.5 text-xs">
                    <div className="flex items-center gap-2">
                      <span className="flex h-7 w-9 shrink-0 items-center justify-center rounded-md bg-teal-500/10 font-mono font-bold text-teal-700 dark:text-teal-300">
                        #{String(e.ticket_number).padStart(2, '0')}
                      </span>
                      <span className="font-semibold text-slate-800 dark:text-slate-100" dir="auto">
                        {e.patient?.name ?? t('queue.walkIn')}
                      </span>
                    </div>
                    <button
                      type="button"
                      disabled={callMutation.isPending}
                      onClick={() => callMutation.mutate(e.id)}
                      className="rounded-lg bg-teal-500/10 px-2 py-1 text-[11px] font-bold text-teal-700 hover:bg-teal-500/20 active:scale-95 dark:text-teal-300"
                    >
                      {isAr ? 'استدعاء' : 'Call'}
                    </button>
                  </li>
                ))}
              </ul>
            )}
          </Panel>
        </div>
      </div>
    </div>
  );
}
