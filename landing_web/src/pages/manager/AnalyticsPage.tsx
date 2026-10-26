import { useQuery } from '@tanstack/react-query';
import { useEffect, useState } from 'react';
import { analyticsApi } from '@/api/analytics';
import { PageHeader } from '@/components/PageHeader';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/Card';
import { Skeleton } from '@/components/ui/Skeleton';
import { Badge } from '@/components/ui/Badge';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { TBody, TD, TH, THead, TR, Table, TableRowCard } from '@/components/ui/Table';
import { aggregateLoadByDate } from './ManagerDashboard';
import {
  Bar,
  BarChart,
  CartesianGrid,
  Legend,
  Line,
  LineChart,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import { useAuth } from '@/auth/AuthContext';
import { departmentsApi } from '@/api/departments';
import { useT, useLang } from '@/i18n';
import { formatDateShort, localizeDepartment, localizeDoctorName } from '@/i18n/helpers';
import { formatPercent } from '@/lib/utils';
import { useChartTheme } from '@/theme/chartTheme';

/** True below the `sm` breakpoint — thins chart axis labels on phones. */
function useIsCompact(): boolean {
  const [compact, setCompact] = useState(
    () => typeof window !== 'undefined' && window.matchMedia('(max-width: 639px)').matches,
  );
  useEffect(() => {
    const mq = window.matchMedia('(max-width: 639px)');
    const onChange = (e: MediaQueryListEvent) => setCompact(e.matches);
    mq.addEventListener('change', onChange);
    return () => mq.removeEventListener('change', onChange);
  }, []);
  return compact;
}

export default function AnalyticsPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const compact = useIsCompact();
  const chart = useChartTheme();
  const { managedDepartmentId, hasRole, activeHospital } = useAuth();
  const isManager = hasRole('DEPARTMENT_MANAGER') && !hasRole('HOSPITAL_ADMIN', 'SYSTEM_ADMIN');

  const departmentsQuery = useQuery({
    queryKey: ['departments', 'analytics', activeHospital?.id],
    queryFn: () => departmentsApi.list(activeHospital?.id ?? ''),
    enabled: Boolean(managedDepartmentId && activeHospital?.id),
  });
  const managedDept = departmentsQuery.data?.find((d) => d.id === managedDepartmentId);

  const loadQuery = useQuery({
    queryKey: ['analytics', 'load', 'analytics-page', managedDepartmentId],
    queryFn: () =>
      analyticsApi.hospitalLoad({
        date_from: daysAgo(29),
        date_to: daysAgo(0),
        department_id: isManager && managedDepartmentId ? managedDepartmentId : undefined,
      }),
  });

  const waitingQuery = useQuery({
    queryKey: ['analytics', 'waiting', managedDepartmentId],
    queryFn: () =>
      analyticsApi.waitingTime({
        days: 14,
        department_id: isManager && managedDepartmentId ? managedDepartmentId : undefined,
      }),
  });

  const utilizationQuery = useQuery({
    queryKey: ['analytics', 'utilization', managedDepartmentId],
    queryFn: () => analyticsApi.utilization({ days: 14 }),
  });

  const loadByDate = aggregateLoadByDate(loadQuery.data ?? [], lang);
  const waiting = (waitingQuery.data ?? []).filter(
    (w) => !isManager || !managedDepartmentId || w.department_id === managedDepartmentId,
  );
  const utilization = (utilizationQuery.data ?? [])
    .filter((u) => !isManager || !managedDept || u.department_name === managedDept.name)
    .slice()
    .sort((a, b) => (b.utilization ?? 0) - (a.utilization ?? 0));

  return (
    <div className="space-y-6">
      <PageHeader title={t('nav.analytics')} description={t('manager.analyticsDesc')} />

      <Card className="rounded-2xl border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl shadow-xs overflow-hidden">
        <CardHeader className="border-b border-slate-100 dark:border-white/[0.06] pb-4">
          <CardTitle className="text-base font-bold text-slate-900 dark:text-white">
            {isManager
              ? isAr ? 'حجم مواعيد القسم اليومية (٣٠ يوماً)' : 'Daily department appointment volume (30 days)'
              : t('manager.dailyVolume30')}
          </CardTitle>
        </CardHeader>
        <CardContent className="pt-4">
          {loadQuery.isLoading ? (
            <Skeleton className="h-56 sm:h-72 rounded-xl" />
          ) : loadQuery.isError ? (
            <ErrorState
              title={isAr ? 'تعذر تحميل الحجم اليومي' : 'Could not load daily volume'}
              description={(loadQuery.error as Error)?.message}
              onRetry={() => loadQuery.refetch()}
              retryLabel={t('common.retry')}
              className="py-8"
            />
          ) : loadByDate.length === 0 ? (
            <EmptyState title={t('manager.noVolumeData')} />
          ) : (
            <div className="h-56 sm:h-72">
              <ResponsiveContainer width="100%" height="100%">
                <LineChart data={loadByDate}>
                  <CartesianGrid strokeDasharray="3 3" stroke={chart.grid} vertical={false} />
                  <XAxis dataKey="date" tick={chart.tick(10)} stroke={chart.axisLine} interval={compact ? 'preserveStartEnd' : undefined} />
                  <YAxis tick={chart.tick(11)} stroke={chart.axisLine} allowDecimals={false} width={compact ? 34 : 60} />
                  <Tooltip contentStyle={chart.tooltip.contentStyle} labelStyle={chart.tooltip.labelStyle} itemStyle={chart.tooltip.itemStyle} />
                  <Line type="monotone" dataKey="count" name={t('manager.legendAppointments')} stroke="#0d9488" strokeWidth={2} dot={false} />
                </LineChart>
              </ResponsiveContainer>
            </div>
          )}
        </CardContent>
      </Card>

      <Card className="rounded-2xl border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl shadow-xs overflow-hidden">
        <CardHeader className="border-b border-slate-100 dark:border-white/[0.06] pb-4">
          <CardTitle className="text-base font-bold text-slate-900 dark:text-white">
            {isManager
              ? isAr ? 'أزمنة الانتظار والتأخير بالقسم' : 'Department waiting & delay times'
              : t('manager.waitingByDept')}
          </CardTitle>
        </CardHeader>
        <CardContent className="pt-4">
          {waitingQuery.isLoading ? (
            <Skeleton className="h-56 sm:h-72 rounded-xl" />
          ) : waitingQuery.isError ? (
            <ErrorState
              title={isAr ? 'تعذر تحميل أزمنة الانتظار' : 'Could not load waiting times'}
              description={(waitingQuery.error as Error)?.message}
              onRetry={() => waitingQuery.refetch()}
              retryLabel={t('common.retry')}
              className="py-8"
            />
          ) : waiting.length === 0 ? (
            <EmptyState title={t('manager.noWaitingData')} />
          ) : (
            <div className="h-56 sm:h-72">
              <ResponsiveContainer width="100%" height="100%">
                <BarChart data={waiting.map((w) => ({ name: localizeDepartment(w.department_name, t), Wait: w.avg_wait_minutes ?? 0, Delay: w.avg_delay_minutes ?? 0 }))}>
                  <CartesianGrid strokeDasharray="3 3" stroke={chart.grid} vertical={false} />
                  <XAxis dataKey="name" tick={chart.tick(10)} stroke={chart.axisLine} interval={compact ? 'preserveStartEnd' : 0} angle={-15} textAnchor="end" height={60} />
                  <YAxis tick={chart.tick(11)} stroke={chart.axisLine} width={compact ? 34 : 60} />
                  <Tooltip contentStyle={chart.tooltip.contentStyle} labelStyle={chart.tooltip.labelStyle} itemStyle={chart.tooltip.itemStyle} />
                  <Legend />
                  <Bar dataKey="Wait" name={t('manager.legendWait')} fill="#0d9488" radius={[4, 4, 0, 0]} />
                  <Bar dataKey="Delay" name={t('manager.legendDelay')} fill="#f59e0b" radius={[4, 4, 0, 0]} />
                </BarChart>
              </ResponsiveContainer>
            </div>
          )}
        </CardContent>
      </Card>

      <Card className="rounded-2xl border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl shadow-xs overflow-hidden">
        <CardHeader className="border-b border-slate-100 dark:border-white/[0.06] pb-4">
          <CardTitle className="text-base font-bold text-slate-900 dark:text-white">
            {isManager
              ? isAr ? 'استغلال مواعيد أطباء القسم' : 'Department doctors slot utilization'
              : t('manager.doctorUtilization')}
          </CardTitle>
        </CardHeader>
        <CardContent className="p-0">
          {utilizationQuery.isLoading ? (
            <div className="space-y-2 p-5">
              {Array.from({ length: 5 }).map((_, i) => (
                <Skeleton key={i} className="h-10 rounded-xl" />
              ))}
            </div>
          ) : utilizationQuery.isError ? (
            <ErrorState
              title={isAr ? 'تعذر تحميل استغلال الأطباء' : 'Could not load doctor utilization'}
              description={(utilizationQuery.error as Error)?.message}
              onRetry={() => utilizationQuery.refetch()}
              retryLabel={t('common.retry')}
              className="py-8"
            />
          ) : utilization.length === 0 ? (
            <EmptyState title={t('manager.noUtilizationData')} />
          ) : (
            <>
              {/* Desktop table */}
              <div className="hidden md:block">
                <Table>
                  <THead>
                    <TR className="hover:bg-transparent">
                      <TH>{t('common.doctor')}</TH>
                      <TH>{t('common.department')}</TH>
                      <TH>{t('manager.thBooked')}</TH>
                      <TH>{t('manager.thCapacity')}</TH>
                      <TH>{t('manager.thUtilization')}</TH>
                    </TR>
                  </THead>
                  <TBody>
                    {utilization.map((u) => (
                      <TR key={u.doctor_id}>
                        <TD className="font-medium text-slate-800 dark:text-slate-200">{localizeDoctorName(u.doctor_name, lang)}</TD>
                        <TD className="text-xs">{localizeDepartment(u.department_name, t)}</TD>
                        <TD>{u.booked_slots}</TD>
                        <TD>{u.capacity_slots}</TD>
                        <TD>
                          <Badge variant={(u.utilization ?? 0) > 0.9 ? 'red' : (u.utilization ?? 0) > 0.7 ? 'amber' : 'green'}>
                            {formatPercent(u.utilization)}
                          </Badge>
                        </TD>
                      </TR>
                    ))}
                  </TBody>
                </Table>
              </div>
              {/* Mobile cards */}
              <div className="md:hidden space-y-2 p-4">
                {utilization.map((u) => {
                  const pct = u.utilization ?? 0;
                  return (
                    <TableRowCard
                      key={u.doctor_id}
                      title={localizeDoctorName(u.doctor_name, lang)}
                      subtitle={localizeDepartment(u.department_name, t)}
                      fields={[
                        { label: t('manager.thBooked'), value: String(u.booked_slots) },
                        { label: t('manager.thCapacity'), value: String(u.capacity_slots) },
                      ]}
                      badge={
                        <Badge variant={pct > 0.9 ? 'red' : pct > 0.7 ? 'amber' : 'green'}>
                          {t('manager.thUtilization')} {formatPercent(u.utilization)}
                        </Badge>
                      }
                    />
                  );
                })}
              </div>
            </>
          )}
        </CardContent>
      </Card>
    </div>
  );
}

function daysAgo(n: number): string {
  const d = new Date();
  d.setDate(d.getDate() - n);
  return d.toISOString().slice(0, 10);
}
