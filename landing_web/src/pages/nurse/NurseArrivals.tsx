import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { Link } from 'react-router-dom';
import { appointmentsApi } from '@/api/appointments';
import { queuesApi } from '@/api/queues';
import { AppointmentsTable } from '@/components/AppointmentsTable';
import { Can, FlowStrip, Kpi, Panel, QuickActions } from '@/components/dashboard/kit';
import { GreetingHero } from '@/components/GreetingHero';
import { Card, CardContent } from '@/components/ui/Card';
import { ErrorState } from '@/components/ui/ErrorState';
import { useToast } from '@/components/ui/Toast';
import {
  IconActivity,
  IconAlertCircle,
  IconCheck,
  IconClock,
  IconGlobe,
  IconRefresh,
  IconUserCheck,
  IconUsers,
} from '@/components/ui/icons';
import { useAuth } from '@/auth/AuthContext';
import { useOpsSnapshot } from '@/hooks/useOpsSnapshot';
import { useT, useLang } from '@/i18n';
import { localizeHospital } from '@/i18n/helpers';
import { cn, todayStr } from '@/lib/utils';
import type { Appointment } from '@/types/api';

type TabKey = 'all' | 'expected' | 'delayed' | 'waiting' | 'completed';

export default function NurseArrivals() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const { user, activeHospital } = useAuth();
  const today = todayStr();
  const [activeTab, setActiveTab] = useState<TabKey>('all');
  const toast = useToast();
  const queryClient = useQueryClient();

  const ops = useOpsSnapshot({ refetchMs: 20_000 });

  const todayQuery = useQuery({
    queryKey: ['appointments', 'nurse-today'],
    queryFn: () => appointmentsApi.list({ date: today, page_size: 100 }),
    refetchInterval: 25_000,
  });

  const allItems: Appointment[] = (todayQuery.data?.items ?? []).slice().sort((a, b) => {
    const timeA = String(a.start_time || '');
    const timeB = String(b.start_time || '');
    return timeA.localeCompare(timeB);
  });

  const nowTime = new Date().toTimeString().slice(0, 5); // "HH:MM"

  const isDelayed = (a: Appointment) => {
    if (a.status !== 'BOOKED' && a.status !== 'CONFIRMED') return false;
    const slotTime = String(a.start_time || '').slice(0, 5);
    return slotTime < nowTime;
  };

  const expectedList = allItems.filter((a) => a.status === 'BOOKED' || a.status === 'CONFIRMED');
  const delayedList = allItems.filter(isDelayed);
  const waitingList = allItems.filter((a) => a.status === 'ARRIVED' || a.status === 'WAITING');
  const completedList = allItems.filter((a) => a.status === 'COMPLETED' || a.status === 'IN_CONSULTATION');

  let displayedAppointments: Appointment[] = allItems;
  let emptyTitle = isAr ? 'لا توجد مواعيد اليوم' : 'No appointments today';
  let emptyDesc = isAr ? 'لم يتم العثور على أي حجز مسجل لهذا اليوم' : 'No appointments scheduled for today';

  if (activeTab === 'expected') {
    displayedAppointments = expectedList;
    emptyTitle = isAr ? 'لا يوجد مرضى متوقع وصولهم حالياً' : 'No expected arrivals';
    emptyDesc = isAr ? 'تم تسجيل حضور كافة المرضى المقيدين اليوم' : 'All expected patients have checked in';
  } else if (activeTab === 'delayed') {
    displayedAppointments = delayedList;
    emptyTitle = isAr ? 'لا يوجد مرضى متأخرون' : 'No delayed patients';
    emptyDesc = isAr ? 'كافة المواعيد الحالية في مواعيدها المحددة أو تم حضورها' : 'All patients are on time';
  } else if (activeTab === 'waiting') {
    displayedAppointments = waitingList;
    emptyTitle = isAr ? 'لا يوجد مرضى في صالة الانتظار' : 'No patients waiting';
    emptyDesc = isAr ? 'صالة الانتظار فارغة حالياً' : 'The waiting area is currently clear';
  } else if (activeTab === 'completed') {
    displayedAppointments = completedList;
    emptyTitle = isAr ? 'لم يكتمل فحص أي مريض بعد' : 'No completed visits yet';
    emptyDesc = isAr ? 'ستظهر المواعيد المكتملة هنا فور إنهاء الكشف' : 'Completed appointments will appear here';
  }

  const tabs: Array<{ key: TabKey; label: string; count: number; badgeColor?: string }> = [
    { key: 'all', label: isAr ? 'كافة مواعيد اليوم' : 'All Today', count: allItems.length },
    {
      key: 'expected',
      label: isAr ? 'متوقع وصولهم' : 'Expected',
      count: expectedList.length,
      badgeColor: 'bg-teal-500/15 text-teal-700 dark:text-teal-300',
    },
    {
      key: 'delayed',
      label: isAr ? 'متأخرون عن الموعد' : 'Delayed',
      count: delayedList.length,
      badgeColor: 'bg-amber-500/15 text-amber-700 dark:text-amber-300',
    },
    {
      key: 'waiting',
      label: isAr ? 'في صالة الانتظار' : 'In Waiting',
      count: waitingList.length,
      badgeColor: 'bg-blue-500/15 text-blue-700 dark:text-blue-300',
    },
    {
      key: 'completed',
      label: isAr ? 'تم الكشف' : 'Completed',
      count: completedList.length,
      badgeColor: 'bg-emerald-500/15 text-emerald-700 dark:text-emerald-300',
    },
  ];

  return (
    <div className="space-y-5 sm:space-y-6">
      <GreetingHero
        name={user?.full_name}
        roleKey="NURSE"
        roleIcon={<IconUserCheck size={12} />}
        scope={{
          label: localizeHospital(activeHospital?.name, t),
          tone: 'hospital',
          icon: <IconGlobe size={11} />,
        }}
        subtitle={
          isAr
            ? 'شاشة تدفق الحضور والفرز السريري: متابعة الوصولين، تنبيهات التأخير، وتجهيز المرضى لغرف الأطباء.'
            : 'Clinical arrivals & triage: track arrivals, delay alarms, and prepare patients for doctors.'
        }
        actions={
          <button
            type="button"
            onClick={() => void todayQuery.refetch()}
            disabled={todayQuery.isFetching}
            className="flex h-11 items-center gap-1.5 rounded-xl border border-slate-300/80 bg-white/70 px-4 text-xs font-bold text-slate-700 backdrop-blur-xl transition-all hover:bg-white active:scale-95 disabled:opacity-50 dark:border-white/10 dark:bg-slate-900/60 dark:text-slate-200 dark:hover:bg-slate-800"
          >
            <IconRefresh size={14} className={cn(todayQuery.isFetching && 'animate-spin')} />
            {isAr ? 'تحديث لحظي' : 'Refresh'}
          </button>
        }
      />

      {/* KPI Row */}
      <div className="grid grid-cols-1 gap-3 min-[520px]:grid-cols-2 xl:grid-cols-4">
        <Kpi
          label={isAr ? 'المتوقع وصولهم اليوم' : 'Expected arrivals today'}
          value={expectedList.length}
          hint={isAr ? `من إجمالي ${allItems.length} موعد` : `out of ${allItems.length} appointments`}
          icon={<IconClock size={20} />}
          tone="teal"
          loading={todayQuery.isLoading}
        />
        <Kpi
          label={isAr ? 'في صالة الانتظار' : 'In waiting area'}
          value={waitingList.length}
          hint={isAr ? 'جاهزون للدخول للطبيب' : 'ready for consultation'}
          icon={<IconUserCheck size={20} />}
          tone="violet"
          loading={todayQuery.isLoading}
        />
        <Kpi
          label={isAr ? 'متأخرون عن موعدهم' : 'Running late'}
          value={delayedList.length}
          hint={isAr ? 'تجاوزوا وقت الموعد' : 'passed appointment slot'}
          icon={<IconAlertCircle size={20} />}
          tone={delayedList.length > 0 ? 'rose' : 'emerald'}
          loading={todayQuery.isLoading}
        />
        <Kpi
          label={isAr ? 'تم إنهاء الفحص' : 'Completed visits'}
          value={completedList.length}
          hint={isAr ? 'أتموا الزيارة الطبية' : 'finished consultation'}
          icon={<IconCheck size={20} />}
          tone="emerald"
          loading={todayQuery.isLoading}
        />
      </div>

      {/* Flow Progress Strip */}
      <FlowStrip flow={ops.flow} loading={ops.loading} />

      {/* Delayed Alert Card when delayed patients exist */}
      {delayedList.length > 0 && (
        <div className="flex items-center justify-between gap-3 rounded-2xl border border-amber-500/30 bg-amber-500/10 p-3.5 backdrop-blur-xl text-amber-800 dark:text-amber-200">
          <div className="flex items-center gap-2.5">
            <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-lg bg-amber-500/20 text-amber-600 dark:text-amber-300">
              <IconAlertCircle size={18} />
            </span>
            <p className="text-xs font-bold">
              {isAr
                ? `يوجد ${delayedList.length} مريض متأخر عن موعده المحجوز. يرجى التواصل معهم أو تحديث حالة الحضور.`
                : `${delayedList.length} patients are running late. Check with the desk or follow up.`}
            </p>
          </div>
          <button
            type="button"
            onClick={() => setActiveTab('delayed')}
            className="shrink-0 text-xs font-black underline hover:no-underline"
          >
            {isAr ? 'عرض المتأخرين' : 'View Delayed'} →
          </button>
        </div>
      )}

      {/* Filter Tabs */}
      <div className="flex items-center gap-1.5 overflow-x-auto border-b border-slate-200/80 pb-2 dark:border-slate-800">
        {tabs.map((tab) => {
          const isActive = activeTab === tab.key;
          return (
            <button
              key={tab.key}
              type="button"
              onClick={() => setActiveTab(tab.key)}
              className={cn(
                'flex min-h-11 items-center gap-2 rounded-xl px-3.5 py-2 text-xs font-bold transition-all whitespace-nowrap',
                isActive
                  ? 'bg-teal-600 text-white shadow-sm dark:bg-teal-500 dark:text-slate-950'
                  : 'text-slate-600 hover:bg-slate-100 hover:text-slate-900 dark:text-slate-300 dark:hover:bg-slate-800/60 dark:hover:text-white',
              )}
            >
              <span>{tab.label}</span>
              <span
                className={cn(
                  'rounded-full px-1.5 py-0.5 text-[10px] font-black',
                  isActive
                    ? 'bg-white/20 text-white dark:bg-slate-950/20 dark:text-slate-950'
                    : tab.badgeColor || 'bg-slate-200/80 text-slate-600 dark:bg-slate-800 dark:text-slate-300',
                )}
              >
                {tab.count}
              </span>
            </button>
          );
        })}
      </div>

      {/* Main Grid: Arrivals Table + Quick Clinic Actions */}
      <div className="grid gap-5 xl:grid-cols-3">
        <div className="xl:col-span-2">
          <Panel
            title={
              activeTab === 'all'
                ? isAr
                  ? 'قائمة الحضور اليومية'
                  : 'Daily Arrivals Sheet'
                : tabs.find((t) => t.key === activeTab)?.label
            }
            subtitle={
              isAr
                ? 'تحقق من هوية المريض وسجل حضوره لتحديث أسبقيته في الطابور.'
                : 'Verify patient identity and check them in to activate queue priority.'
            }
          >
            {todayQuery.isError ? (
              <ErrorState
                title={isAr ? 'تعذر تحميل قائمة الحضور' : 'Could not load arrivals'}
                description={isAr ? 'حدث خطأ أثناء جلب مواعيد اليوم.' : 'Error loading schedule.'}
                onRetry={() => void todayQuery.refetch()}
                retryLabel={isAr ? 'إعادة المحاولة' : 'Retry'}
              />
            ) : (
              <div className="-mx-4 -mb-4 sm:-mx-5">
                <AppointmentsTable
                  appointments={displayedAppointments}
                  loading={todayQuery.isLoading}
                  showHospital={false}
                  showPatient
                  emptyTitle={emptyTitle}
                  emptyDescription={emptyDesc}
                />
              </div>
            )}
          </Panel>
        </div>

        {/* Quick Nursing Controls */}
        <div className="space-y-4">
          <Panel
            title={isAr ? 'إجراءات التمريض السريعة' : 'Nursing Quick Actions'}
            subtitle={isAr ? 'روابط مباشرة لغرف الفرز والطوابير' : 'Direct links for triage & queues'}
          >
            <QuickActions
              actions={[
                {
                  key: 'queue',
                  label: isAr ? 'لوحة الطابور والنداء' : 'Queue Calling Board',
                  icon: <IconActivity size={16} />,
                  to: '/queue',
                  perm: 'queue:read',
                  primary: true,
                },
                {
                  key: 'refresh',
                  label: isAr ? 'إعادة جلب المواعيد الآن' : 'Refresh Appointments Now',
                  icon: <IconRefresh size={16} />,
                  onClick: () => void todayQuery.refetch(),
                },
              ]}
            />
          </Panel>

          {/* Waiting in clinic queue */}
          <Panel
            title={isAr ? 'المرضى في صالة الانتظار' : 'Patients in Waiting Area'}
            subtitle={isAr ? 'مرتبون حسب أسبقية الحضور' : 'Ordered by check-in order'}
            action={
              <Link to="/queue" className="text-xs font-bold text-teal-600 hover:underline dark:text-teal-400">
                {isAr ? 'لوحة النداء' : 'Calling Board'} →
              </Link>
            }
          >
            {waitingList.length === 0 ? (
              <p className="py-6 text-center text-xs text-slate-400 dark:text-slate-500">
                {isAr ? 'لا يوجد مرضى في صالة الانتظار حالياً.' : 'No patients in waiting area.'}
              </p>
            ) : (
              <ul className="divide-y divide-slate-100 dark:divide-white/5">
                {waitingList.slice(0, 6).map((a) => (
                  <li key={a.id} className="flex items-center justify-between py-2.5 text-xs">
                    <div>
                      <p className="font-bold text-slate-800 dark:text-slate-100" dir="auto">
                        {a.patient?.name ?? 'مريض'}
                      </p>
                      <p className="text-[11px] text-slate-400">
                        {a.doctor?.name ? `د. ${a.doctor.name}` : ''} · {a.department?.name ?? ''}
                      </p>
                    </div>
                    <span className="rounded-full bg-blue-500/10 px-2 py-0.5 text-[10px] font-bold text-blue-700 dark:text-blue-300">
                      {String(a.start_time || '').slice(0, 5)}
                    </span>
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
