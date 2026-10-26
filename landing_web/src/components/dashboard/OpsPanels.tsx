import { useQuery } from '@tanstack/react-query';
import { useMemo } from 'react';
import { Link } from 'react-router-dom';
import { CartesianGrid, Line, LineChart, ReferenceLine, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts';
import { mlApi } from '@/api/ml';
import { recommendationsApi } from '@/api/recommendations';
import { useAuth } from '@/auth/AuthContext';
import { DeptCard, InsightList, Panel, type InsightItem } from '@/components/dashboard/kit';
import { Skeleton } from '@/components/ui/Skeleton';
import type { OpsSnapshot } from '@/hooks/useOpsSnapshot';
import { useLang, useT } from '@/i18n';
import { localizeDepartment } from '@/i18n/helpers';
import { useChartTheme } from '@/theme/chartTheme';

export function DepartmentsPanel({ ops, to = '/bottlenecks', limit = 6 }: { ops: OpsSnapshot; to?: string; limit?: number }) {
  const { lang } = useLang();
  const ar = lang === 'ar';
  const depts = ops.departments.slice(0, limit);
  return (
    <Panel
      title={ar ? 'أقسام المستشفى' : 'Hospital departments'}
      subtitle={ar ? 'حالة التشغيل الحية وعدد المنتظرين في كل قسم' : 'Live operational status and queue counts'}
    >
      {ops.loading ? (
        <div className="grid grid-cols-2 gap-3 lg:grid-cols-3">
          {Array.from({ length: 3 }).map((_, i) => <Skeleton key={i} className="h-40 rounded-2xl" />)}
        </div>
      ) : depts.length === 0 ? (
        <p className="py-8 text-center text-xs text-slate-400">{ar ? 'لا توجد حركة في الأقسام اليوم.' : 'No department activity today.'}</p>
      ) : (
        <div className="grid grid-cols-1 gap-3 min-[480px]:grid-cols-2 xl:grid-cols-3">
          {depts.map((d) => <DeptCard key={d.id} dept={d} to={to} />)}
        </div>
      )}
    </Panel>
  );
}

/** Rule-based alerts from live data + pending recommendations (when permitted). */
export function AlertsPanel({ ops, departmentId }: { ops: OpsSnapshot; departmentId?: string | null }) {
  const t = useT();
  const { lang } = useLang();
  const ar = lang === 'ar';
  const { hasPermission } = useAuth();
  const canSeeRecs = hasPermission('recommendations:read');

  const recsQuery = useQuery({
    queryKey: ['recommendations', 'pending-peek', departmentId ?? 'all'],
    queryFn: () => recommendationsApi.list({ status: 'PENDING', page_size: 3, department_id: departmentId ?? undefined }),
    enabled: canSeeRecs,
  });

  const items = useMemo<InsightItem[]>(() => {
    const out: InsightItem[] = [];
    const depts = departmentId ? ops.departments.filter((d) => d.id === departmentId) : ops.departments;
    for (const d of depts) {
      const name = localizeDepartment(d.name, t) || d.name;
      if (d.level === 'high') {
        out.push({
          id: `hi-${d.id}`, tone: 'critical',
          title: ar ? `ضغط عالي في ${name}` : `High load in ${name}`,
          text: ar
            ? `${d.waiting} مريض في الانتظار${d.avgWaitMin != null ? ` ومتوسط الانتظار ${d.avgWaitMin} دقيقة` : ''}. فكّر في تحويل جزء من الفريق للقسم.`
            : `${d.waiting} patients waiting${d.avgWaitMin != null ? `, average wait ${d.avgWaitMin} min` : ''}. Consider reassigning staff.`,
          to: '/bottlenecks',
        });
      } else if (d.level === 'elevated') {
        out.push({
          id: `el-${d.id}`, tone: 'warning',
          title: ar ? `${name}: الانتظار في ازدياد` : `${name}: wait times rising`,
          text: ar ? `${d.waiting} في الانتظار حالياً.` : `${d.waiting} waiting right now.`,
          to: '/bottlenecks',
        });
      }
      if (d.total >= 6 && d.noShow / d.total >= 0.2) {
        out.push({
          id: `ns-${d.id}`, tone: 'warning',
          title: ar ? `غياب مرتفع في ${name}` : `High no-shows in ${name}`,
          text: ar ? `${d.noShow} من ${d.total} موعد لم يحضروا اليوم.` : `${d.noShow} of ${d.total} appointments missed today.`,
        });
      }
    }
    if (ops.flow.late > 0) {
      out.push({
        id: 'late', tone: ops.flow.late >= 8 ? 'warning' : 'info',
        title: ar ? `${ops.flow.late} مريض متأخرون عن موعدهم` : `${ops.flow.late} patients running late`,
        text: ar ? 'لم يسجلوا حضورهم رغم مرور وقت الموعد.' : 'Slot time passed without check-in.',
      });
    }
    for (const r of recsQuery.data?.items ?? []) {
      out.push({ id: `rec-${r.id}`, tone: 'info', title: r.title, text: r.description, to: '/recommendations' });
    }
    return out.slice(0, 6);
  }, [ops.departments, ops.flow.late, recsQuery.data, ar, t]);

  return (
    <Panel
      title={ar ? 'التنبيهات والتوصيات' : 'Alerts & recommendations'}
      action={
        canSeeRecs ? (
          <Link to="/recommendations" className="text-xs font-bold text-teal-600 hover:underline dark:text-teal-400">
            {ar ? 'عرض الكل' : 'View all'}
          </Link>
        ) : undefined
      }
    >
      {ops.loading ? (
        <div className="space-y-3">{Array.from({ length: 3 }).map((_, i) => <Skeleton key={i} className="h-14" />)}</div>
      ) : (
        <InsightList items={items} empty={ar ? 'كل شيء مستقر الآن، ولا توجد تنبيهات.' : 'All calm right now — no alerts.'} />
      )}
    </Panel>
  );
}

/** Actual arrivals so far today vs. the demand forecast for the rest of the day. */
export function ForecastPanel({ ops, departmentId }: { ops: OpsSnapshot; departmentId?: string | null }) {
  const { lang } = useLang();
  const ar = lang === 'ar';
  const chart = useChartTheme();
  const { hasPermission } = useAuth();
  const canForecast = hasPermission('ml:use');
  const nowHour = new Date().getHours();

  const demandQuery = useQuery({
    queryKey: ['ml', 'demand', 1, departmentId ?? 'all'],
    queryFn: () => mlApi.demand({ days: 1, department_id: departmentId ?? undefined }),
    enabled: canForecast,
  });

  const data = useMemo(() => {
    const forecast = demandQuery.data?.forecast?.[0]?.hours ?? [];
    const fByHour = new Map(forecast.map((h) => [h.hour, Math.round(h.expected_patients)]));
    const rows: Array<{ label: string; actual: number | null; forecast: number | null }> = [];
    for (let h = 8; h <= 21; h++) {
      const hour12 = h % 12 === 0 ? 12 : h % 12;
      const label = `${hour12}${h < 12 ? (ar ? 'ص' : 'AM') : ar ? 'م' : 'PM'}`;
      rows.push({
        label,
        actual: h <= nowHour ? ops.hourly[h] ?? 0 : null,
        forecast: h >= nowHour ? (fByHour.get(h) ?? (h === nowHour ? ops.hourly[h] ?? 0 : null)) : null,
      });
    }
    return rows;
  }, [demandQuery.data, ops.hourly, nowHour, ar]);

  const peak = data.reduce((m, r) => Math.max(m, r.forecast ?? 0), 0);

  return (
    <Panel
      title={ar ? 'تدفق المرضى والتوقعات' : 'Patient flow forecast'}
      subtitle={
        canForecast
          ? ar ? 'الوصول الفعلي حتى الآن والمتوقع لباقي اليوم' : 'Actual arrivals so far and expected for the rest of today'
          : ar ? 'الوصول الفعلي على مدار اليوم' : 'Actual arrivals through the day'
      }
      action={
        canForecast && peak > 0 ? (
          <span className="rounded-full bg-teal-500/10 px-2.5 py-1 text-[11px] font-black text-teal-700 dark:text-teal-300">
            {ar ? `ذروة متوقعة ${peak}` : `Expected peak ${peak}`}
          </span>
        ) : undefined
      }
    >
      {ops.loading ? (
        <Skeleton className="h-52" />
      ) : (
        <div className="h-52 sm:h-60" dir="ltr">
          <ResponsiveContainer width="100%" height="100%">
            <LineChart data={data} margin={{ top: 8, right: 8, left: -18, bottom: 0 }}>
              <CartesianGrid strokeDasharray="3 3" stroke={chart.grid} vertical={false} />
              <XAxis dataKey="label" tick={chart.tick(10)} stroke={chart.axisLine} interval="preserveStartEnd" height={24} />
              <YAxis tick={chart.tick(10)} stroke={chart.axisLine} allowDecimals={false} width={36} />
              <Tooltip contentStyle={chart.tooltip.contentStyle} labelStyle={chart.tooltip.labelStyle} itemStyle={chart.tooltip.itemStyle} />
              <ReferenceLine x={data.find((r) => r.actual != null && r.forecast != null)?.label} stroke="#14b8a6" strokeDasharray="2 4" />
              <Line type="monotone" dataKey="actual" name={ar ? 'فعلي' : 'Actual'} stroke="#0d9488" strokeWidth={2.4} dot={{ r: 2.5 }} connectNulls />
              {canForecast && (
                <Line type="monotone" dataKey="forecast" name={ar ? 'متوقع' : 'Forecast'} stroke="#06b6d4" strokeWidth={2.2} strokeDasharray="5 4" dot={false} connectNulls />
              )}
            </LineChart>
          </ResponsiveContainer>
        </div>
      )}
    </Panel>
  );
}
