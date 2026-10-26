import { useQuery } from '@tanstack/react-query';
import { Link } from 'react-router-dom';
import { appointmentsApi } from '@/api/appointments';
import { queuesApi } from '@/api/queues';
import { PageHeader } from '@/components/PageHeader';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/Card';
import { ErrorState } from '@/components/ui/ErrorState';
import { OperationalSummary } from '@/components/ui/OperationalSummary';
import { Skeleton } from '@/components/ui/Skeleton';
import { AppointmentStatusBadge } from '@/components/StatusBadge';
import { useDoctorScope } from './DoctorDashboard';
import { useT, useLang } from '@/i18n';
import { APPOINTMENT_STATUSES, type AppointmentStatus } from '@/types/api';
import { addDaysStr, todayStr } from '@/lib/utils';

export default function DoctorStats() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const scope = useDoctorScope();
  const today = todayStr();

  const weekQuery = useQuery({
    queryKey: ['appointments', 'doctor-stats', scope],
    queryFn: () => appointmentsApi.list({ ...scope, date_from: today, date_to: addDaysStr(today, 7), page_size: 100 }),
  });

  const queueQuery = useQuery({
    queryKey: ['queues', 'doctor-stats'],
    queryFn: () => queuesApi.list({}),
  });

  const items = weekQuery.data?.items ?? [];
  const totalToday = items.filter((a) => a.date === today && a.status !== 'CANCELLED').length;

  const byStatus = APPOINTMENT_STATUSES.map((s: AppointmentStatus) => ({
    status: s,
    count: items.filter((a) => a.status === s).length,
  })).filter((row) => row.count > 0);

  const maxCount = Math.max(1, ...byStatus.map((r) => r.count));
  const completed = items.filter((a) => a.status === 'COMPLETED').length;
  const noShows = items.filter((a) => a.status === 'NO_SHOW').length;
  const utilisation = totalToday > 0 ? Math.round(((totalToday - noShows) / totalToday) * 100) : 0;

  const waiting = (queueQuery.data ?? []).reduce(
    (acc, q) => acc + q.entries.filter((e) => e.status === 'WAITING').length,
    0,
  );

  return (
    <div className="space-y-6">
      <PageHeader title={t('nav.myStats')} description={t('doctor.statsDesc')} />

      {/* KPIs: consolidated summary on phones, stat-card grid from md up */}
      <OperationalSummary
        title={isAr ? 'ملخص هذا الأسبوع' : 'This Week at a Glance'}
        metrics={[
          { label: t('doctor.appointmentsToday'), value: weekQuery.isError ? '—' : totalToday, loading: weekQuery.isLoading, tone: 'info' },
          { label: t('doctor.completed7d'), value: weekQuery.isError ? '—' : completed, loading: weekQuery.isLoading, tone: 'good' },
          { label: t('doctor.noShows7d'), value: weekQuery.isError ? '—' : noShows, loading: weekQuery.isLoading, tone: noShows > 0 ? 'critical' : 'default' },
          { label: t('doctor.attendanceRate'), value: weekQuery.isError ? '—' : `${utilisation}%`, loading: weekQuery.isLoading, tone: utilisation >= 80 ? 'good' : 'warning' },
        ]}
        extraMetrics={[
          { label: t('doctor.patientsWaiting'), value: queueQuery.isError ? '—' : waiting, loading: queueQuery.isLoading, tone: waiting > 0 ? 'warning' : 'good' },
        ]}
        action={
          <Link to="/queue" className="ms-auto text-xs font-bold text-teal-600 hover:underline dark:text-teal-400">
            {isAr ? 'شاشة الطابور →' : 'Queue Board →'}
          </Link>
        }
      />
      <div className="hidden md:grid gap-4 grid-cols-2 lg:grid-cols-4">
        <MiniStat label={t('doctor.appointmentsToday')} value={totalToday} loading={weekQuery.isLoading} />
        <MiniStat label={t('doctor.completed7d')} value={completed} loading={weekQuery.isLoading} />
        <MiniStat label={t('doctor.noShows7d')} value={noShows} loading={weekQuery.isLoading} />
        <MiniStat label={t('doctor.attendanceRate')} value={`${utilisation}%`} loading={weekQuery.isLoading} />
      </div>

      <div className="grid gap-4 md:grid-cols-2">
        <Card>
          <CardHeader>
            <CardTitle>{t('doctor.weekByStatus')}</CardTitle>
          </CardHeader>
          <CardContent>
            {weekQuery.isLoading ? (
              <Skeleton className="h-40" />
            ) : weekQuery.isError ? (
              <ErrorState
                title={isAr ? 'تعذر تحميل إحصائيات الأسبوع' : 'Could not load weekly stats'}
                description={isAr ? 'حدث خطأ أثناء جلب مواعيد الأسبوع. أعد المحاولة.' : 'Something went wrong while loading this week\'s appointments. Please try again.'}
                onRetry={() => weekQuery.refetch()}
                retryLabel={isAr ? 'إعادة المحاولة' : 'Retry'}
                className="py-8"
              />
            ) : byStatus.length === 0 ? (
              <p className="py-6 text-center text-xs text-slate-400 dark:text-slate-500">{t('doctor.noAppointmentsWeek')}</p>
            ) : (
              <ul className="space-y-2.5">
                {byStatus.map((row) => (
                  <li key={row.status} className="flex flex-wrap items-center gap-2 sm:gap-3">
                    <div className="w-28 shrink-0 sm:w-36">
                      <AppointmentStatusBadge status={row.status} />
                    </div>
                    <div className="h-2.5 min-w-[72px] flex-1 overflow-hidden rounded-full bg-slate-100 dark:bg-slate-800">
                      <div
                        className="h-full rounded-full bg-gradient-to-r from-teal-500 to-cyan-500"
                        style={{ width: `${(row.count / maxCount) * 100}%` }}
                      />
                    </div>
                    <span className="w-8 text-end text-xs font-bold text-slate-700 dark:text-slate-300 font-mono">{row.count}</span>
                  </li>
                ))}
              </ul>
            )}
          </CardContent>
        </Card>

        <Card className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl">
          <CardHeader>
            <CardTitle>{t('doctor.liveQueue')}</CardTitle>
          </CardHeader>
          <CardContent className="text-center py-6">
            {queueQuery.isError ? (
              <>
                <p className="text-3xl font-bold text-slate-300 dark:text-slate-600">—</p>
                <p className="mt-1 text-xs font-semibold text-red-500 dark:text-red-400">
                  {isAr ? 'تعذر تحميل الطابور المباشر' : 'Could not load the live queue'}
                </p>
                <button
                  type="button"
                  onClick={() => queueQuery.refetch()}
                  className="mt-3 inline-flex min-h-10 items-center gap-1.5 rounded-xl border border-teal-500/30 bg-teal-500/10 px-4 text-xs font-bold text-teal-700 transition-all active:scale-95 dark:text-teal-300"
                >
                  {isAr ? 'إعادة المحاولة ↻' : 'Retry ↻'}
                </button>
              </>
            ) : (
              <>
                <p className="text-4xl font-black text-teal-600 dark:text-teal-400 font-mono">{waiting}</p>
                <p className="mt-1 text-xs font-bold text-slate-700 dark:text-slate-300">{t('doctor.patientsWaiting')}</p>
                <p className="mt-3 text-xs text-slate-400 dark:text-slate-500">{t('doctor.updatesLive')}</p>
              </>
            )}
          </CardContent>
        </Card>
      </div>
    </div>
  );
}

function MiniStat({ label, value, loading }: { label: string; value: number | string; loading?: boolean }) {
  return (
    <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl">
      {loading ? <Skeleton className="h-8 w-14" /> : <p className="text-2xl font-black text-slate-900 dark:text-white font-mono">{value}</p>}
      <p className="mt-1 text-xs font-semibold text-slate-500 dark:text-slate-400">{label}</p>
    </div>
  );
}
