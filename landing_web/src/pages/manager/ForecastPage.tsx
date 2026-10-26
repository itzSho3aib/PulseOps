import { useQuery } from '@tanstack/react-query';
import { useEffect, useState } from 'react';
import { departmentsApi } from '@/api/departments';
import { mlApi } from '@/api/ml';
import { PageHeader } from '@/components/PageHeader';
import { Badge } from '@/components/ui/Badge';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/Card';
import { ErrorState } from '@/components/ui/ErrorState';
import { Select } from '@/components/ui/Input';
import { Skeleton } from '@/components/ui/Skeleton';
import { useAuth } from '@/auth/AuthContext';
import { useT, useLang } from '@/i18n';
import { formatDateShort, localizeDepartment } from '@/i18n/helpers';
import { useChartTheme } from '@/theme/chartTheme';
import {
  Bar,
  BarChart,
  CartesianGrid,
  Legend,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';

/** True below the `sm` breakpoint — thins chart axis labels and legends on phones. */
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

export default function ForecastPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const compact = useIsCompact();
  const chart = useChartTheme();
  const { activeHospital, managedDepartmentId, hasRole } = useAuth();
  const isManager = hasRole('DEPARTMENT_MANAGER') && !hasRole('HOSPITAL_ADMIN', 'SYSTEM_ADMIN');
  const [days, setDays] = useState(7);
  const [departmentId, setDepartmentId] = useState(isManager && managedDepartmentId ? managedDepartmentId : '');

  useEffect(() => {
    if (isManager && managedDepartmentId) {
      setDepartmentId(managedDepartmentId);
    }
  }, [isManager, managedDepartmentId]);

  const departmentsQuery = useQuery({
    queryKey: ['departments', 'forecast', activeHospital?.id],
    queryFn: () => departmentsApi.list(activeHospital?.id ?? ''),
    enabled: Boolean(activeHospital?.id),
  });

  const effectiveDeptId = isManager && managedDepartmentId ? managedDepartmentId : departmentId;

  const forecastQuery = useQuery({
    queryKey: ['ml', 'demand', days, effectiveDeptId],
    queryFn: () => mlApi.demand({ days, department_id: effectiveDeptId || undefined }),
  });

  const forecast = forecastQuery.data;

  // Flatten days × hours into rows the chart can consume.
  const chartData = (forecast?.forecast ?? []).map((day) => {
    const row: Record<string, string | number> = { date: formatDateShort(day.date, lang) };
    for (const h of day.hours) row[`h${h.hour}`] = h.expected_patients;
    return row;
  });

  const hourKeys = (forecast?.forecast ?? []).flatMap((d) => d.hours.map((h) => h.hour));
  const uniqueHours = Array.from(new Set(hourKeys)).sort((a, b) => a - b);
  const totalsByHour = uniqueHours.map((h) => ({
    hour: `${String(h).padStart(2, '0')}:00`,
    expected: (forecast?.forecast ?? []).reduce(
      (acc, d) => acc + (d.hours.find((x) => x.hour === h)?.expected_patients ?? 0),
      0,
    ),
  }));

  const forecastError = forecastQuery.isError ? (forecastQuery.error as Error)?.message : undefined;

  return (
    <div className="space-y-6">
      <PageHeader
        title={t('nav.forecast')}
        description={t('manager.forecastDesc')}
      />

      <div className="flex flex-wrap items-end gap-3">
        <div className="w-full sm:w-40">
          <Select label={t('manager.horizon')} value={String(days)} onChange={(e) => setDays(Number(e.target.value))}>
            <option value="3">{t('manager.days3')}</option>
            <option value="7">{t('manager.days7')}</option>
            <option value="14">{t('manager.days14')}</option>
          </Select>
        </div>
        {isManager ? (
          <div className="w-full sm:w-64">
            <label className="mb-1 block text-xs font-semibold text-slate-700 dark:text-slate-300">
              {t('common.department')}
            </label>
            <div className="flex h-10 items-center justify-between rounded-xl border border-teal-500/30 bg-teal-500/10 px-3 text-xs font-bold text-teal-800 dark:text-teal-200">
              <span className="truncate">
                {departmentsQuery.data?.find((d) => d.id === managedDepartmentId)
                  ? localizeDepartment(departmentsQuery.data.find((d) => d.id === managedDepartmentId)!.name, t)
                  : isAr
                  ? 'قسمك المُدار'
                  : 'Your department'}
              </span>
              <span className="shrink-0 rounded bg-teal-500/20 px-1.5 py-0.5 text-[10px] font-mono">
                {isAr ? 'نطاق القسم' : 'Scoped'}
              </span>
            </div>
          </div>
        ) : (
          <div className="w-full sm:w-64">
            <Select
              label={t('common.department')}
              value={departmentId}
              onChange={(e) => setDepartmentId(e.target.value)}
              placeholder={t('queue.allDepartments')}
            >
              {(departmentsQuery.data ?? []).map((d) => (
                <option key={d.id} value={d.id}>
                  {localizeDepartment(d.name, t)}
                </option>
              ))}
            </Select>
          </div>
        )}
        {forecast?.method ? <Badge variant="gray">{forecast.method}</Badge> : null}
      </div>

      <Card className="rounded-2xl border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl shadow-xs overflow-hidden">
        <CardHeader className="border-b border-slate-100 dark:border-white/[0.06] pb-4">
          <CardTitle className="text-base font-bold text-slate-900 dark:text-white">{t('manager.expectedPerHour')}</CardTitle>
        </CardHeader>
        <CardContent className="pt-4">
          {forecastQuery.isLoading ? (
            <Skeleton className="h-56 sm:h-72 rounded-xl" />
          ) : forecastQuery.isError ? (
            <ErrorState
              title={isAr ? 'التنبؤ غير متاح' : 'Forecast unavailable'}
              description={forecastError}
              onRetry={() => forecastQuery.refetch()}
              retryLabel={t('common.retry')}
              className="py-8"
            />
          ) : totalsByHour.length === 0 ? (
            <p className="py-10 text-center text-xs text-slate-400 dark:text-slate-500">{t('manager.noForecastData')}</p>
          ) : (
            <div className="h-56 sm:h-72">
              <ResponsiveContainer width="100%" height="100%">
                <BarChart data={totalsByHour}>
                  <CartesianGrid strokeDasharray="3 3" stroke={chart.grid} vertical={false} />
                  <XAxis dataKey="hour" tick={chart.tick(10)} interval={compact ? 'equidistantPreserveStart' : undefined} />
                  <YAxis tick={chart.tick(11)} allowDecimals={false} width={compact ? 34 : 60} />
                  <Tooltip contentStyle={chart.tooltip.contentStyle} labelStyle={chart.tooltip.labelStyle} itemStyle={chart.tooltip.itemStyle} />
                  <Legend />
                  <Bar dataKey="expected" name={t('manager.expectedPatients')} fill="#0d9488" radius={[4, 4, 0, 0]} />
                </BarChart>
              </ResponsiveContainer>
            </div>
          )}
        </CardContent>
      </Card>

      <Card className="rounded-2xl border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl shadow-xs overflow-hidden">
        <CardHeader className="border-b border-slate-100 dark:border-white/[0.06] pb-4">
          <CardTitle className="text-base font-bold text-slate-900 dark:text-white">{t('manager.dayByDay')}</CardTitle>
        </CardHeader>
        <CardContent className="pt-4">
          {forecastQuery.isLoading ? (
            <Skeleton className="h-64 sm:h-80 rounded-xl" />
          ) : forecastQuery.isError ? (
            <ErrorState
              title={isAr ? 'التنبؤ غير متاح' : 'Forecast unavailable'}
              description={forecastError}
              onRetry={() => forecastQuery.refetch()}
              retryLabel={t('common.retry')}
              className="py-8"
            />
          ) : chartData.length === 0 ? (
            <p className="py-10 text-center text-xs text-slate-400 dark:text-slate-500">{t('manager.noData')}</p>
          ) : (
            <div className="h-64 sm:h-80">
              <ResponsiveContainer width="100%" height="100%">
                <BarChart data={chartData}>
                  <CartesianGrid strokeDasharray="3 3" stroke={chart.grid} vertical={false} />
                  <XAxis dataKey="date" tick={chart.tick(10)} interval={compact ? 'preserveStartEnd' : undefined} />
                  <YAxis tick={chart.tick(11)} allowDecimals={false} width={compact ? 34 : 60} />
                  <Tooltip contentStyle={chart.tooltip.contentStyle} labelStyle={chart.tooltip.labelStyle} itemStyle={chart.tooltip.itemStyle} />
                  {/* Dense hour-by-hour legend is hidden on phones to save vertical space. */}
                  {!(compact && uniqueHours.length > 6) && <Legend />}
                  {uniqueHours.map((h, i) => (
                    <Bar key={h} dataKey={`h${h}`} name={`${String(h).padStart(2, '0')}:00`} stackId="a" fill={STACK_COLORS[i % STACK_COLORS.length]} />
                  ))}
                </BarChart>
              </ResponsiveContainer>
            </div>
          )}
        </CardContent>
      </Card>
    </div>
  );
}

const STACK_COLORS = ['#0f766e', '#14b8a6', '#2dd4bf', '#5eead4', '#99f6e4', '#0d9488', '#134e4a', '#042f2e', '#7ff5e3', '#b7f7ea', '#64d2c1', '#3fb8a8'];
