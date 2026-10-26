import { useQuery } from '@tanstack/react-query';
import { Link } from 'react-router-dom';
import { analyticsApi } from '@/api/analytics';
import { departmentsApi } from '@/api/departments';
import { AlertsPanel, ForecastPanel } from '@/components/dashboard/OpsPanels';
import { DeptCard, FlowStrip, Kpi, Panel, QuickActions } from '@/components/dashboard/kit';
import { LiveFlowPipeline } from '@/components/dashboard/LiveFlowPipeline';
import { CommandCenterFooter } from '@/components/dashboard/CommandCenterFooter';
import { GreetingHero } from '@/components/GreetingHero';
import {
  IconActivity, IconBarChart, IconClipboard, IconClock, IconSparkles, IconTrendingUp, IconUsers, IconAlertTriangle,
} from '@/components/ui/icons';
import { Skeleton } from '@/components/ui/Skeleton';
import { useAuth } from '@/auth/AuthContext';
import { useOpsSnapshot } from '@/hooks/useOpsSnapshot';
import { useT, useLang } from '@/i18n';
import { formatDateShort, localizeDepartment } from '@/i18n/helpers';
import { formatPercent } from '@/lib/utils';
import type { LoadPoint } from '@/types/api';

export function aggregateLoadByDate(points: LoadPoint[], lang: 'ar' | 'en' = 'en'): Array<{ date: string; count: number }> {
  const map = new Map<string, number>();
  for (const p of points) {
    map.set(p.date, (map.get(p.date) ?? 0) + p.count);
  }
  return Array.from(map.entries())
    .sort(([a], [b]) => a.localeCompare(b))
    .map(([date, count]) => ({ date: formatDateShort(date, lang), count }));
}

/** DEPARTMENT_MANAGER — command center scoped to the manager's own department. */
export default function ManagerDashboard() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const { user, managedDepartmentId, activeHospital } = useAuth();
  const ops = useOpsSnapshot({ departmentId: managedDepartmentId });

  const departmentsQuery = useQuery({
    queryKey: ['departments', 'scope', activeHospital?.id],
    queryFn: () => departmentsApi.list(activeHospital?.id ?? ''),
    enabled: Boolean(managedDepartmentId && activeHospital?.id),
  });
  const managedDept = departmentsQuery.data?.find((d) => d.id === managedDepartmentId);

  const waitingQuery = useQuery({
    queryKey: ['analytics', 'waiting-time', 'dept', managedDepartmentId],
    queryFn: () => analyticsApi.waitingTime({ department_id: managedDepartmentId ?? undefined, days: 30 }),
  });
  const utilQuery = useQuery({
    queryKey: ['analytics', 'utilization', 7],
    queryFn: () => analyticsApi.utilization({ days: 7 }),
  });
  const row = waitingQuery.data?.[0];
  const deptName = managedDept ? localizeDepartment(managedDept.name, t) : isAr ? 'قسمك' : 'Your department';
  const dept = ops.departments[0];
  const doctors = (utilQuery.data ?? [])
    .filter((u) => !managedDept || u.department_name === managedDept.name)
    .slice(0, 6);

  return (
    <div className="space-y-5 sm:space-y-6">
      <GreetingHero
        name={user?.full_name}
        roleKey="DEPARTMENT_MANAGER"
        roleIcon={<IconClipboard size={12} />}
        scope={{ label: deptName, tone: 'department', icon: <IconActivity size={11} /> }}
        subtitle={
          isAr
            ? 'مركز قيادة قسمك: الضغط الحالي، الاختناقات، التوقعات والتوصيات — في نطاق قسمك فقط.'
            : 'Your department command center: current load, bottlenecks, forecasts and recommendations — your department only.'
        }
        actions={
          <Link
            to="/analytics"
            className="flex h-11 items-center gap-1.5 rounded-xl bg-gradient-to-r from-teal-500 to-cyan-500 px-4 text-xs font-black text-white shadow-[0_4px_16px_rgba(20,184,166,0.35)] transition-all hover:brightness-105 active:scale-95"
          >
            <IconBarChart size={14} />
            {t('manager.detailedAnalytics')}
          </Link>
        }
      />

      <div className="grid grid-cols-1 gap-3 min-[520px]:grid-cols-2 xl:grid-cols-4">
        <Kpi label={isAr ? 'مواعيد القسم اليوم' : 'Department appointments today'} value={ops.flow.total}
          hint={isAr ? `${ops.flow.completed} أنهوا الكشف` : `${ops.flow.completed} completed`}
          icon={<IconUsers size={20} />} tone="blue" loading={ops.loading} />
        <Kpi label={isAr ? 'متوسط الانتظار الآن' : 'Current average wait'}
          value={dept?.avgWaitMin != null ? `${dept.avgWaitMin} ${isAr ? 'د' : 'min'}` : '—'}
          hint={row?.avg_wait_minutes != null ? (isAr ? `المعتاد ${Math.round(row.avg_wait_minutes)} د` : `usual ${Math.round(row.avg_wait_minutes)} min`) : undefined}
          icon={<IconClock size={20} />} tone="teal" loading={ops.loading} />
        <Kpi label={isAr ? 'في الانتظار' : 'Waiting now'} value={ops.flow.waiting}
          hint={isAr ? `${ops.flow.late} متأخرون عن موعدهم` : `${ops.flow.late} running late`}
          icon={<IconActivity size={20} />} tone="violet" loading={ops.loading} />
        <Kpi label={isAr ? 'نسبة الغياب (٣٠ يوم)' : 'No-show rate (30d)'}
          value={row?.no_show_rate != null ? formatPercent(row.no_show_rate) : '—'}
          icon={<IconAlertTriangle size={20} />} tone={(row?.no_show_rate ?? 0) >= 0.1 ? 'rose' : 'emerald'}
          loading={waitingQuery.isLoading} />
      </div>

      <div className="rounded-2xl border border-slate-200/80 bg-white/90 p-4 shadow-sm backdrop-blur-xl dark:border-white/[0.08] dark:bg-slate-900/60">
        <LiveFlowPipeline
          flow={ops.flow}
          departments={ops.departments}
          loading={ops.loading}
          departmentScope={{ id: managedDept?.id ?? managedDepartmentId ?? '', name: deptName }}
        />
      </div>

      <div className="grid gap-4 xl:grid-cols-3">
        <div className="space-y-4 xl:col-span-2">
          <ForecastPanel ops={ops} departmentId={managedDepartmentId} />
          <Panel
            title={isAr ? 'أطباء القسم' : 'Department doctors'}
            subtitle={isAr ? 'نسبة استغلال المواعيد آخر ٧ أيام' : 'Slot utilization, last 7 days'}
          >
            {utilQuery.isLoading ? (
              <Skeleton className="h-32" />
            ) : doctors.length === 0 ? (
              <p className="py-6 text-center text-xs text-slate-400">{isAr ? 'لا توجد بيانات استغلال بعد.' : 'No utilization data yet.'}</p>
            ) : (
              <ul className="space-y-3">
                {doctors.map((d) => {
                  const pct = Math.round((d.utilization ?? 0) * 100);
                  return (
                    <li key={d.doctor_id}>
                      <div className="mb-1 flex items-center justify-between text-xs">
                        <span className="truncate font-bold text-slate-800 dark:text-slate-100">{d.doctor_name}</span>
                        <span className="tabular-nums text-slate-500">{pct}% · {d.booked_slots}/{d.capacity_slots}</span>
                      </div>
                      <div className="h-1.5 overflow-hidden rounded-full bg-slate-100 dark:bg-white/10">
                        <div className={pct > 90 ? 'h-full bg-rose-500' : pct > 70 ? 'h-full bg-amber-500' : 'h-full bg-teal-500'} style={{ width: `${Math.min(100, pct)}%` }} />
                      </div>
                    </li>
                  );
                })}
              </ul>
            )}
          </Panel>
        </div>
        <div className="space-y-4">
          {dept && <DeptCard dept={dept} to="/bottlenecks" />}
          <AlertsPanel ops={ops} departmentId={managedDepartmentId} />
          <Panel title={isAr ? 'إجراءات سريعة' : 'Quick actions'}>
            <QuickActions
              actions={[
                { key: 'rec', label: isAr ? 'مراجعة التوصيات' : 'Review recommendations', icon: <IconSparkles size={15} />, to: '/recommendations', perm: 'recommendations:review', primary: true },
                { key: 'bn', label: t('nav.bottlenecks'), icon: <IconActivity size={15} />, to: '/bottlenecks', perm: 'analytics:read' },
                { key: 'fc', label: t('nav.forecast'), icon: <IconTrendingUp size={15} />, to: '/forecast', perm: 'ml:use' },
                { key: 'ns', label: t('nav.noShow'), icon: <IconAlertTriangle size={15} />, to: '/no-show', perm: 'ml:use' },
              ]}
            />
          </Panel>
        </div>
      </div>

      <CommandCenterFooter />
    </div>
  );
}
