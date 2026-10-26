import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { Link } from 'react-router-dom';
import { appointmentsApi } from '@/api/appointments';
import { queuesApi } from '@/api/queues';
import { AppointmentsTable } from '@/components/AppointmentsTable';
import { Can, FlowStrip, Kpi, Panel, QuickActions } from '@/components/dashboard/kit';
import { GreetingHero } from '@/components/GreetingHero';
import { QueueStatusBadge } from '@/components/StatusBadge';
import { Card, CardContent } from '@/components/ui/Card';
import { ErrorState } from '@/components/ui/ErrorState';
import { Input } from '@/components/ui/Input';
import { Skeleton } from '@/components/ui/Skeleton';
import { useToast } from '@/components/ui/Toast';
import { WalkInDialog } from '@/components/WalkInDialog';
import { BarcodeCheckInDialog } from '@/components/BarcodeCheckInDialog';
import {
  IconActivity,
  IconBarcode,
  IconCalendarPlus,
  IconCheck,
  IconClock,
  IconGlobe,
  IconLoader,
  IconSearch,
  IconUserCheck,
  IconUserPlus,
  IconUsers,
} from '@/components/ui/icons';
import { useAuth } from '@/auth/AuthContext';
import { useOpsSnapshot } from '@/hooks/useOpsSnapshot';
import { useT, useLang } from '@/i18n';
import { localizeDepartment, localizeHospital } from '@/i18n/helpers';
import { cn, todayStr } from '@/lib/utils';
import type { Appointment } from '@/types/api';

export default function ReceptionistToday() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const { user, activeHospital } = useAuth();
  const toast = useToast();
  const queryClient = useQueryClient();
  const [walkInOpen, setWalkInOpen] = useState(false);
  const [barcodeOpen, setBarcodeOpen] = useState(false);
  const [search, setSearch] = useState('');

  const ops = useOpsSnapshot({ refetchMs: 20_000 });

  const todayQuery = useQuery({
    queryKey: ['appointments', 'reception-today'],
    queryFn: () => appointmentsApi.list({ date: todayStr(), page_size: 100 }),
    refetchInterval: 30_000,
  });

  const queuesQuery = useQuery({
    queryKey: ['queues', 'reception-today'],
    queryFn: () => queuesApi.list({}),
    refetchInterval: 20_000,
  });

  const todayItems: Appointment[] = todayQuery.data?.items ?? [];

  // Client-side instant filter over appointments
  const searching = search.trim().length > 0;
  const needle = search.trim().toLowerCase();
  const filteredAppointments = searching
    ? todayItems.filter((a) => {
        const haystack = [
          a.patient?.name,
          a.patient?.phone,
          a.doctor?.name,
          a.department?.name,
        ]
          .filter(Boolean)
          .join(' ')
          .toLowerCase();
        return haystack.includes(needle);
      })
    : todayItems;

  // Flatten active queue entries
  const queueEntries = (queuesQuery.data ?? []).flatMap((q) =>
    q.entries.map((e) => ({ ...e, queue: q })),
  );
  const nowServing = queueEntries
    .filter((e) => e.status === 'CALLED' || e.status === 'IN_SERVICE')
    .slice(0, 5);
  const waitingEntries = queueEntries
    .filter((e) => e.status === 'WAITING')
    .slice(0, 6);

  // Call Next mutation
  const callNextMutation = useMutation({
    mutationFn: () => queuesApi.callNext(),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['queues'] });
      void queryClient.invalidateQueries({ queryKey: ['ops'] });
      toast.success(isAr ? 'تم استدعاء المريض التالي في الطابور.' : 'Next patient in queue called.');
    },
    onError: (err: any) => {
      toast.error(isAr ? 'تعذر استدعاء المريض' : 'Call failed', err?.message);
    },
  });

  return (
    <div className="space-y-5 sm:space-y-6">
      <GreetingHero
        name={user?.full_name}
        roleKey="RECEPTIONIST"
        roleIcon={<IconUserCheck size={12} />}
        scope={{
          label: localizeHospital(activeHospital?.name, t),
          tone: 'hospital',
          icon: <IconGlobe size={11} />,
        }}
        subtitle={
          isAr
            ? 'مكتب الاستقبال الذكي: تسجيل حضور فوري، إنشاء زيارات مفاجئة، وتنسيق الطوابير لحظياً.'
            : 'Smart Reception Desk: instant check-in, walk-in creation, and real-time queue orchestration.'
        }
        actions={
          <>
            <Can perm="checkin:perform">
              <button
                type="button"
                onClick={() => setBarcodeOpen(true)}
                className="flex h-11 items-center gap-1.5 rounded-xl border border-indigo-200 bg-indigo-50 px-4 text-xs font-black text-indigo-700 transition-all hover:bg-indigo-100 active:scale-95 dark:border-indigo-400/25 dark:bg-indigo-500/10 dark:text-indigo-200 dark:hover:bg-indigo-500/20"
              >
                <IconBarcode size={15} /> {isAr ? 'مسح باركود' : 'Scan barcode'}
              </button>
            </Can>
            <Can perm="walkin:create">
              <button
                type="button"
                onClick={() => setWalkInOpen(true)}
                className="flex h-11 items-center gap-1.5 rounded-xl bg-gradient-to-r from-teal-500 to-cyan-500 px-4 text-xs font-black text-white shadow-[0_4px_16px_rgba(20,184,166,0.35)] transition-all hover:brightness-105 active:scale-95"
              >
                <IconUserPlus size={14} /> {t('reception.walkInBtn')}
              </button>
            </Can>
            <Can perm="appointments:create">
              <Link
                to="/appointments/new"
                className="flex h-11 items-center gap-1.5 rounded-xl border border-slate-300/80 bg-white/70 px-4 text-xs font-bold text-slate-700 backdrop-blur-xl transition-all hover:bg-white active:scale-95 dark:border-white/10 dark:bg-slate-900/60 dark:text-slate-200 dark:hover:bg-slate-800"
              >
                <IconCalendarPlus size={14} /> {t('nav.newAppointment')}
              </Link>
            </Can>
          </>
        }
      />

      {/* KPI Row */}
      <div className="grid grid-cols-1 gap-3 min-[520px]:grid-cols-2 xl:grid-cols-4">
        <Kpi
          label={isAr ? 'إجمالي مواعيد اليوم' : "Today's appointments"}
          value={ops.flow.total}
          hint={isAr ? `${ops.flow.completed} تم إنهاء الكشف` : `${ops.flow.completed} seen / completed`}
          icon={<IconUsers size={20} />}
          tone="blue"
          loading={ops.loading}
        />
        <Kpi
          label={isAr ? 'في الانتظار بالطابور' : 'Waiting in queue'}
          value={ops.flow.waiting}
          hint={isAr ? 'ينتظرون الدخول للطبيب' : 'waiting for doctor'}
          icon={<IconActivity size={20} />}
          tone="violet"
          loading={ops.loading}
        />
        <Kpi
          label={isAr ? 'متأخرون عن الموعد' : 'Running late'}
          value={ops.flow.late}
          hint={isAr ? 'فات وقت الموعد ولم يحضروا' : 'slot passed, not arrived'}
          icon={<IconClock size={20} />}
          tone={ops.flow.late > 0 ? 'rose' : 'emerald'}
          loading={ops.loading}
        />
        <Kpi
          label={isAr ? 'متوسط الانتظار' : 'Average wait'}
          value={ops.avgWaitMin != null ? `${ops.avgWaitMin} ${isAr ? 'د' : 'min'}` : '—'}
          hint={isAr ? 'من الحضور حتى الدخول' : 'from check-in to entry'}
          icon={<IconUserCheck size={20} />}
          tone="teal"
          loading={ops.loading}
        />
      </div>

      {/* Patient Flow Progress Strip */}
      <FlowStrip flow={ops.flow} loading={ops.loading} />

      {/* Instant Search Bar */}
      <Card className="rounded-2xl border-slate-200/80 dark:border-slate-800/90 shadow-xs">
        <CardContent className="p-3 sm:p-4">
          <Input
            type="search"
            inputMode="search"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder={
              isAr
                ? 'ابحث عن مريض بالاسم أو رقم الهاتف أو اسم الطبيب أو القسم للتسجيل الفوري...'
                : 'Search patient by name, phone, doctor or department for instant check-in...'
            }
            aria-label={isAr ? 'البحث في مواعيد اليوم' : "Search today's appointments"}
            leading={<IconSearch size={18} className="text-teal-500" />}
          />
        </CardContent>
      </Card>

      {/* Main Grid: Schedule vs. Live Desk Controls */}
      <div className="grid gap-5 xl:grid-cols-3">
        {/* Appointments Table (col-span-2) */}
        <div className="xl:col-span-2">
          <Panel
            title={
              searching
                ? isAr
                  ? `نتائج البحث (${filteredAppointments.length})`
                  : `Search Results (${filteredAppointments.length})`
                : isAr
                ? 'جدول مواعيد اليوم ومكتب الحضور'
                : "Today's Schedule & Check-In Desk"
            }
            subtitle={
              isAr
                ? 'سجّل حضور المريض بلمسة واحدة لتحويله فورياً إلى شاشة الطبيب والطابور.'
                : 'Check in arriving patients with one tap to route them directly to the doctor.'
            }
          >
            {todayQuery.isError ? (
              <ErrorState
                title={isAr ? 'تعذر تحميل مواعيد اليوم' : "Could not load today's appointments"}
                description={isAr ? 'حدث خطأ أثناء جلب جدول اليوم. أعد المحاولة.' : 'Failed loading appointments.'}
                onRetry={() => void todayQuery.refetch()}
                retryLabel={isAr ? 'إعادة المحاولة' : 'Retry'}
              />
            ) : (
              <div className="-mx-4 -mb-4 sm:-mx-5">
                <AppointmentsTable
                  appointments={filteredAppointments}
                  loading={todayQuery.isLoading}
                  showHospital={false}
                  showPatient
                  emptyTitle={
                    searching
                      ? isAr
                        ? 'لا توجد نتائج مطابقة'
                        : 'No matching results'
                      : t('doctor.noAppointmentsToday')
                  }
                  emptyDescription={
                    searching
                      ? isAr
                        ? `لا يوجد موعد اليوم يطابق "${search.trim()}". جرّب اسماً أو رقماً آخر.`
                        : `No appointment today matches "${search.trim()}".`
                      : t('reception.bookedWillAppear')
                  }
                />
              </div>
            )}
          </Panel>
        </div>

        {/* Live Desk Controls (col-span-1) */}
        <div className="space-y-4">
          <Panel
            title={isAr ? 'إجراءات مكتب الاستقبال' : 'Desk Quick Actions'}
            subtitle={isAr ? 'أدوات سريعة لإدارة الزوار والمواعيد' : 'Fast tools for visitor flow'}
          >
            <QuickActions
              actions={[
                {
                  key: 'barcode',
                  label: isAr ? 'مسح باركود وتسجيل حضور' : 'Scan Barcode & Check In',
                  icon: <IconBarcode size={16} />,
                  onClick: () => setBarcodeOpen(true),
                  perm: 'checkin:perform',
                },
                {
                  key: 'walkin',
                  label: isAr ? 'تسجيل كشف فوري (ووك إن)' : 'Register Walk-In Visit',
                  icon: <IconUserPlus size={16} />,
                  onClick: () => setWalkInOpen(true),
                  perm: 'walkin:create',
                  primary: true,
                },
                {
                  key: 'new-app',
                  label: isAr ? 'حجز موعد مسبق جديد' : 'Book New Appointment',
                  icon: <IconCalendarPlus size={16} />,
                  to: '/appointments/new',
                  perm: 'appointments:create',
                },
                {
                  key: 'queue-board',
                  label: isAr ? 'شاشة الطابور العامة' : 'Open Full Queue Board',
                  icon: <IconActivity size={16} />,
                  to: '/queue',
                  perm: 'queue:read',
                },
              ]}
            />
          </Panel>

          {/* Currently Serving in Queues */}
          <Panel
            title={isAr ? 'قيد الكشف حالياً' : 'Currently in Service'}
            subtitle={isAr ? 'المرضى داخل غرف الأطباء الآن' : 'Patients inside consultation rooms'}
            action={
              <Link to="/queue" className="text-xs font-bold text-teal-600 hover:underline dark:text-teal-400">
                {isAr ? 'لوحة الطابور' : 'Full Board'} →
              </Link>
            }
          >
            {queuesQuery.isLoading ? (
              <div className="space-y-2">
                {Array.from({ length: 3 }).map((_, i) => (
                  <Skeleton key={i} className="h-12 rounded-xl" />
                ))}
              </div>
            ) : nowServing.length === 0 ? (
              <p className="py-5 text-center text-xs text-slate-400 dark:text-slate-500">
                {isAr ? 'لا يوجد مرضى داخل الكشف حالياً.' : 'No patients currently in consultation.'}
              </p>
            ) : (
              <ul className="space-y-2.5">
                {nowServing.map((e) => (
                  <li
                    key={e.id}
                    className="flex items-center gap-3 rounded-xl border border-slate-100 bg-slate-50/70 p-2.5 dark:border-white/5 dark:bg-white/[0.02]"
                  >
                    <span className="flex h-9 w-11 shrink-0 items-center justify-center rounded-lg bg-slate-800 text-xs font-black text-white dark:bg-slate-700">
                      #{String(e.ticket_number).padStart(2, '0')}
                    </span>
                    <div className="min-w-0 flex-1">
                      <p className="truncate text-xs font-bold text-slate-800 dark:text-slate-100" dir="auto">
                        {e.patient?.name ?? t('queue.walkIn')}
                      </p>
                      <p className="truncate text-[11px] text-slate-400">
                        {e.queue.department ? localizeDepartment(e.queue.department.name, t) : '—'}
                      </p>
                    </div>
                    <QueueStatusBadge status={e.status} />
                  </li>
                ))}
              </ul>
            )}
          </Panel>

          {/* Upcoming in Queue waiting */}
          <Panel
            title={isAr ? 'التالي في الانتظار' : 'Next in Queue Waiting'}
            action={
              <Can perm="queue:manage">
                <button
                  type="button"
                  disabled={callNextMutation.isPending || waitingEntries.length === 0}
                  onClick={() => callNextMutation.mutate()}
                  className="flex h-8 items-center gap-1 rounded-lg bg-teal-500/10 px-2.5 text-[11px] font-bold text-teal-700 hover:bg-teal-500/20 active:scale-95 disabled:opacity-40 dark:text-teal-300"
                >
                  {callNextMutation.isPending && <IconLoader size={12} className="animate-spin" />}
                  {isAr ? 'استدعاء التالي' : 'Call Next'}
                </button>
              </Can>
            }
          >
            {queuesQuery.isLoading ? (
              <div className="space-y-2">
                {Array.from({ length: 3 }).map((_, i) => (
                  <Skeleton key={i} className="h-10 rounded-xl" />
                ))}
              </div>
            ) : waitingEntries.length === 0 ? (
              <p className="py-4 text-center text-xs text-slate-400 dark:text-slate-500">
                {isAr ? 'صالة الانتظار فارغة حالياً.' : 'Waiting room is currently clear.'}
              </p>
            ) : (
              <ul className="divide-y divide-slate-100 dark:divide-white/5">
                {waitingEntries.map((e) => (
                  <li key={e.id} className="flex items-center justify-between py-2 text-xs">
                    <div className="flex items-center gap-2">
                      <span className="font-mono font-bold text-teal-600 dark:text-teal-400">
                        #{String(e.ticket_number).padStart(2, '0')}
                      </span>
                      <span className="font-semibold text-slate-700 dark:text-slate-200" dir="auto">
                        {e.patient?.name ?? t('queue.walkIn')}
                      </span>
                    </div>
                    <span className="text-[11px] text-slate-400">
                      {e.queue.department ? localizeDepartment(e.queue.department.name, t) : '—'}
                    </span>
                  </li>
                ))}
              </ul>
            )}
          </Panel>
        </div>
      </div>

      <WalkInDialog open={walkInOpen} onClose={() => setWalkInOpen(false)} />
      <BarcodeCheckInDialog open={barcodeOpen} onClose={() => setBarcodeOpen(false)} />
    </div>
  );
}
