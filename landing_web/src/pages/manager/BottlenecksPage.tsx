import { useQuery } from '@tanstack/react-query';
import { analyticsApi } from '@/api/analytics';
import { PageHeader } from '@/components/PageHeader';
import { Badge } from '@/components/ui/Badge';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/Card';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { Skeleton } from '@/components/ui/Skeleton';
import { TableRowCard } from '@/components/ui/Table';
import { useAuth } from '@/auth/AuthContext';
import { useT, useLang } from '@/i18n';
import { formatDateTime, localizeDepartment } from '@/i18n/helpers';
import { formatPercent } from '@/lib/utils';

export default function BottlenecksPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const { managedDepartmentId, hasRole } = useAuth();
  const isManager = hasRole('DEPARTMENT_MANAGER') && !hasRole('HOSPITAL_ADMIN', 'SYSTEM_ADMIN');

  const reportQuery = useQuery({
    queryKey: ['analytics', 'bottlenecks', managedDepartmentId],
    queryFn: () => analyticsApi.bottlenecks(),
  });

  const report = reportQuery.data;
  // Most findings first so the critical bottleneck leads the page (mobile especially).
  const bottlenecks = (report ? [...report.bottlenecks] : [])
    .filter((b) => !isManager || !managedDepartmentId || b.department_id === managedDepartmentId)
    .sort((a, b) => b.findings.length - a.findings.length);

  const allDepts = (report?.all_departments ?? []).filter(
    (d) => !isManager || !managedDepartmentId || d.department_id === managedDepartmentId,
  );

  return (
    <div className="space-y-6">
      <PageHeader
        title={t('nav.bottlenecks')}
        description={t('manager.bottlenecksDesc')}
        actions={report ? <Badge variant="gray">{t('manager.generated', { time: formatDateTime(report.generated_at, lang) })}</Badge> : undefined}
      />

      {reportQuery.isLoading ? (
        <div className="grid gap-4 md:grid-cols-2">
          <Skeleton className="h-48" />
          <Skeleton className="h-48" />
        </div>
      ) : reportQuery.isError ? (
        <Card>
          <ErrorState
            title={isAr ? 'تعذر تحميل تقرير الاختناقات' : 'Could not load the bottleneck report'}
            description={(reportQuery.error as Error)?.message}
            onRetry={() => reportQuery.refetch()}
            retryLabel={t('common.retry')}
            className="py-8"
          />
        </Card>
      ) : !report || bottlenecks.length === 0 ? (
        <Card>
          <CardContent>
            <EmptyState
              title={t('manager.noBottlenecks')}
              description={t('manager.withinExpected')}
            />
          </CardContent>
        </Card>
      ) : (
        <>
          <div className="grid gap-4 md:grid-cols-2">
            {bottlenecks.map((b) => (
              <Card key={b.department_id} className="rounded-2xl border-s-4 border-s-amber-500 border-y border-e border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl shadow-xs overflow-hidden">
                <CardHeader className="border-b border-slate-100 dark:border-white/[0.06] pb-3">
                  <CardTitle className="flex items-center justify-between gap-2 text-base font-bold text-slate-900 dark:text-white">
                    <span className="min-w-0 break-words">{localizeDepartment(b.department_name, t)}</span>
                    <Badge variant="amber" className="shrink-0">{t('manager.findings', { count: b.findings.length })}</Badge>
                  </CardTitle>
                </CardHeader>
                <CardContent className="pt-4">
                  <dl className="mb-3 grid grid-cols-2 gap-2 sm:grid-cols-3">
                    {Object.entries(b.metrics).map(([key, value]) => (
                      <div key={key} className="rounded-xl bg-slate-50 dark:bg-white/[0.03] px-3 py-2 border border-slate-100 dark:border-white/[0.04]">
                        <dt className="text-[10px] font-bold uppercase tracking-wider text-slate-400 dark:text-slate-500">
                          {key.replaceAll('_', ' ')}
                        </dt>
                        <dd className="mt-0.5 text-sm font-black text-slate-800 dark:text-slate-200">
                          {typeof value === 'number' ? Number.isInteger(value) ? value : value.toFixed(1) : String(value)}
                        </dd>
                      </div>
                    ))}
                  </dl>
                  <ul className="space-y-2 mt-4">
                    {b.findings.map((f, i) => (
                      <li key={i} className="flex items-start gap-2.5 rounded-xl bg-amber-500/5 dark:bg-amber-500/10 p-2.5 text-xs text-slate-700 dark:text-slate-300 border border-amber-500/15">
                        <span className="mt-1 h-2 w-2 shrink-0 rounded-full bg-amber-500 ring-2 ring-amber-500/30" aria-hidden="true" />
                        <span>{f}</span>
                      </li>
                    ))}
                  </ul>
                </CardContent>
              </Card>
            ))}
          </div>

          {allDepts.length > 0 && (
            <Card className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl shadow-xs overflow-hidden">
              <CardHeader className="border-b border-slate-100 dark:border-white/[0.06] pb-4">
                <CardTitle className="text-base font-bold text-slate-900 dark:text-white">
                  {isManager
                    ? isAr
                      ? 'مؤشرات أزمنة الانتظار والأداء للقسم'
                      : 'Department waiting times & performance metrics'
                    : t('manager.allDepartmentsWaiting', { days: report.window_days })}
                </CardTitle>
              </CardHeader>
              <CardContent className="p-0">
                {/* Desktop table */}
                <div className="hidden md:block">
                  <div className="overflow-x-auto">
                    <table className="w-full min-w-[640px] text-start text-sm">
                      <thead className="bg-slate-50 dark:bg-slate-900/60">
                        <tr>
                          {[
                            t('common.department'),
                            t('manager.thAppointments'),
                            t('manager.thAvgWait'),
                            t('manager.thAvgDelay'),
                            t('manager.thAvgConsult'),
                            t('manager.thNoShow'),
                          ].map((h) => (
                            <th key={h} className="px-4 py-2.5 text-xs font-semibold uppercase tracking-wide text-slate-500 dark:text-slate-400">
                              {h}
                            </th>
                          ))}
                        </tr>
                      </thead>
                      <tbody className="divide-y divide-slate-100 dark:divide-slate-800">
                        {allDepts.map((d) => (
                          <tr key={d.department_id} className="hover:bg-slate-50 dark:hover:bg-slate-800/70">
                            <td className="px-4 py-3 font-medium text-slate-800 dark:text-slate-200">{localizeDepartment(d.department_name, t)}</td>
                            <td className="px-4 py-3">{d.appointments}</td>
                            <td className="px-4 py-3">{d.avg_wait_minutes != null ? `${d.avg_wait_minutes.toFixed(1)}m` : '—'}</td>
                            <td className="px-4 py-3">{d.avg_delay_minutes != null ? `${d.avg_delay_minutes.toFixed(1)}m` : '—'}</td>
                            <td className="px-4 py-3">{d.avg_consultation_minutes != null ? `${d.avg_consultation_minutes.toFixed(1)}m` : '—'}</td>
                            <td className="px-4 py-3">{d.no_show_rate != null ? formatPercent(d.no_show_rate) : '—'}</td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                </div>
                {/* Mobile cards */}
                <div className="md:hidden space-y-2 p-4">
                  {allDepts.map((d) => (
                    <TableRowCard
                      key={d.department_id}
                      title={localizeDepartment(d.department_name, t)}
                      fields={[
                        { label: t('manager.thAppointments'), value: String(d.appointments) },
                        { label: t('manager.thAvgWait'), value: d.avg_wait_minutes != null ? `${d.avg_wait_minutes.toFixed(1)}m` : '—' },
                        { label: t('manager.thAvgDelay'), value: d.avg_delay_minutes != null ? `${d.avg_delay_minutes.toFixed(1)}m` : '—' },
                        { label: t('manager.thAvgConsult'), value: d.avg_consultation_minutes != null ? `${d.avg_consultation_minutes.toFixed(1)}m` : '—' },
                        { label: t('manager.thNoShow'), value: d.no_show_rate != null ? formatPercent(d.no_show_rate) : '—' },
                      ]}
                    />
                  ))}
                </div>
              </CardContent>
            </Card>
          )}
        </>
      )}
    </div>
  );
}
