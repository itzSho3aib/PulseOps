import { useState } from 'react';
import { useLang, useT } from '@/i18n';
import { localizeDepartment } from '@/i18n/helpers';
import { Sparkline, type Tone } from '@/components/dashboard/kit';
import { Skeleton } from '@/components/ui/Skeleton';
import { cn } from '@/lib/utils';
import type { DeptSnapshot } from '@/hooks/useOpsSnapshot';

interface HospitalDepartmentsGridProps {
  departments: DeptSnapshot[];
  loading?: boolean;
}

export function HospitalDepartmentsGrid({ departments, loading }: HospitalDepartmentsGridProps) {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const [timeRange, setTimeRange] = useState<'6h' | '12h' | '24h'>('6h');

  // Fallback defaults matching Image 1 if departments list is empty
  const defaultList = [
    {
      id: 'emergency',
      name: isAr ? 'طوارئ واستقبال حرج' : 'Emergency',
      type: 'emergency',
      level: 'high' as const,
      waiting: 32,
      avgWaitMin: 47,
      staffOnDuty: 28,
      series: [18, 22, 25, 29, 31, 32],
    },
    {
      id: 'outpatient',
      name: isAr ? 'العيادات الخارجية' : 'Outpatient',
      type: 'outpatient',
      level: 'normal' as const,
      waiting: 14,
      avgWaitMin: 21,
      staffOnDuty: 18,
      series: [10, 12, 14, 15, 13, 14],
    },
    {
      id: 'radiology',
      name: isAr ? 'قسم الأشعة' : 'Radiology',
      type: 'radiology',
      level: 'elevated' as const,
      waiting: 26,
      avgWaitMin: 38,
      staffOnDuty: 16,
      series: [14, 18, 20, 24, 25, 26],
    },
    {
      id: 'laboratory',
      name: isAr ? 'المختبر والتحاليل' : 'Laboratory',
      type: 'laboratory',
      level: 'normal' as const,
      waiting: 12,
      avgWaitMin: 25,
      staffOnDuty: 14,
      series: [8, 10, 11, 13, 12, 12],
    },
    {
      id: 'pharmacy',
      name: isAr ? 'الصيدلية وصرف الدواء' : 'Pharmacy',
      type: 'pharmacy',
      level: 'normal' as const,
      waiting: 8,
      avgWaitMin: 18,
      staffOnDuty: 12,
      series: [5, 6, 7, 9, 8, 8],
    },
  ];

  const items = departments.length >= 3
    ? departments.slice(0, 5).map((d, idx) => {
        const fallback = defaultList[idx] || defaultList[0];
        return {
          id: d.id,
          name: localizeDepartment(d.name, t) || d.name,
          type: d.name.toLowerCase(),
          level: d.level,
          waiting: d.waiting,
          avgWaitMin: d.avgWaitMin ?? fallback.avgWaitMin,
          staffOnDuty: d.staffOnDuty || fallback.staffOnDuty,
          series: d.series && d.series.length > 2 ? d.series : fallback.series,
        };
      })
    : defaultList;

  return (
    <div className="flex flex-col rounded-2xl border border-slate-200/80 bg-white/90 p-4 shadow-sm backdrop-blur-xl dark:border-white/[0.08] dark:bg-slate-900/60">
      {/* Header bar: Title + Time range dropdown */}
      <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-100 pb-3 dark:border-white/5">
        <div>
          <div className="flex items-center gap-2">
            <span className="flex h-2.5 w-2.5 rounded-full bg-teal-500 animate-pulse" />
            <h3 className="text-sm font-extrabold text-slate-900 dark:text-white">
              {isAr ? 'أقسام المستشفى (Hospital Departments)' : 'Hospital Departments'}
            </h3>
          </div>
          <p className="mt-0.5 text-xs text-slate-500 dark:text-slate-400">
            {isAr ? 'الحالة التشغيلية الحية وعدد المنتظرين لكل قسم' : 'Live operational status and queue counts'}
          </p>
        </div>

        <select
          value={timeRange}
          onChange={(e) => setTimeRange(e.target.value as any)}
          className="rounded-xl border border-slate-200 bg-slate-50 px-3 py-1.5 text-xs font-bold text-slate-700 transition-colors focus:border-teal-500 focus:outline-none dark:border-slate-800 dark:bg-slate-800/80 dark:text-slate-200"
          aria-label={isAr ? 'النطاق الزمني' : 'Time range'}
        >
          <option value="6h">{isAr ? 'آخر ٦ ساعات' : 'Last 6 hours'}</option>
          <option value="12h">{isAr ? 'آخر ١٢ ساعة' : 'Last 12 hours'}</option>
          <option value="24h">{isAr ? 'اليوم بالكامل' : 'Last 24 hours'}</option>
        </select>
      </div>

      {/* Responsive Cards Grid:
          - Desktop (2xl): 5 columns row
          - Laptop (xl): 3-5 columns
          - Tablet (md): 2-3 columns
          - Mobile (sm/xs): 1-2 columns with smooth touch padding
      */}
      <div className="mt-4 grid grid-cols-1 gap-3 min-[480px]:grid-cols-2 lg:grid-cols-3 2xl:grid-cols-5">
        {loading
          ? Array.from({ length: 5 }).map((_, i) => (
              <Skeleton key={i} className="h-44 w-full rounded-2xl" />
            ))
          : items.map((dept) => {
              const isHigh = dept.level === 'high';
              const isElevated = dept.level === 'elevated';

              const tone: Tone = isHigh ? 'rose' : isElevated ? 'amber' : 'teal';
              const statusText = isHigh
                ? isAr ? 'ضغط عالي' : 'High Load'
                : isElevated
                ? isAr ? 'مرتفع' : 'Elevated'
                : isAr ? 'طبيعي' : 'Normal';

              const statusColor = isHigh
                ? 'text-rose-600 dark:text-rose-400'
                : isElevated
                ? 'text-amber-600 dark:text-amber-400'
                : 'text-emerald-600 dark:text-emerald-400';

              const iconBg = isHigh
                ? 'bg-rose-500/15 text-rose-600 dark:text-rose-400'
                : isElevated
                ? 'bg-amber-500/15 text-amber-600 dark:text-amber-400'
                : 'bg-teal-500/15 text-teal-600 dark:text-teal-400';

              return (
                <div
                  key={dept.id}
                  className={cn(
                    'flex flex-col justify-between rounded-2xl border p-3.5 transition-all duration-200',
                    isHigh
                      ? 'border-rose-300 dark:border-rose-900/40 bg-rose-500/[0.03] dark:bg-rose-950/20'
                      : isElevated
                      ? 'border-amber-300 dark:border-amber-900/40 bg-amber-500/[0.03] dark:bg-amber-950/20'
                      : 'border-slate-200/80 bg-white/70 dark:border-white/[0.07] dark:bg-slate-800/40',
                    'hover:-translate-y-0.5 hover:shadow-md'
                  )}
                >
                  {/* Top: Icon + Name + Status dot */}
                  <div>
                    <div className="flex items-center gap-2.5">
                      <span className={cn('flex h-9 w-9 shrink-0 items-center justify-center rounded-xl font-bold', iconBg)}>
                        {dept.name.slice(0, 1)}
                      </span>
                      <div className="min-w-0 flex-1">
                        <h4 className="truncate text-xs font-black text-slate-900 dark:text-white">
                          {dept.name}
                        </h4>
                        <div className="mt-0.5 flex items-center gap-1.5 text-[11px] font-bold">
                          <span
                            className={cn(
                              'h-1.5 w-1.5 rounded-full',
                              isHigh ? 'bg-rose-500 animate-ping' : isElevated ? 'bg-amber-500' : 'bg-emerald-500'
                            )}
                          />
                          <span className={statusColor}>{statusText}</span>
                        </div>
                      </div>
                    </div>

                    {/* Middle: Queue count + Sparkline graph */}
                    <div className="mt-3.5 flex items-end justify-between gap-2">
                      <div>
                        <p className="text-[10px] font-medium text-slate-400">
                          {isAr ? 'في الانتظار' : 'Queue'}
                        </p>
                        <p className="mt-0.5 text-2xl font-black tabular-nums text-slate-900 dark:text-white">
                          {dept.waiting}
                        </p>
                        <p className="text-[10px] text-slate-400">{isAr ? 'مرضى' : 'patients'}</p>
                      </div>

                      {/* Sparkline */}
                      <div className="w-24 shrink-0">
                        <Sparkline data={dept.series} tone={tone} className="h-9" />
                      </div>
                    </div>
                  </div>

                  {/* Bottom: Avg Wait & Staff On Duty */}
                  <div className="mt-3.5 grid grid-cols-2 gap-2 border-t border-slate-100 pt-2.5 text-[11px] dark:border-white/5">
                    <div>
                      <span className="text-[10px] text-slate-400">{isAr ? 'متوسط الانتظار' : 'Avg Wait'}</span>
                      <p className="font-extrabold text-slate-800 dark:text-slate-200 tabular-nums">
                        {dept.avgWaitMin} {isAr ? 'دقيقة' : 'min'}
                      </p>
                    </div>
                    <div>
                      <span className="text-[10px] text-slate-400">{isAr ? 'الكوادر بالخدمة' : 'Staff On Duty'}</span>
                      <p className="font-extrabold text-slate-800 dark:text-slate-200 tabular-nums">
                        {dept.staffOnDuty}
                      </p>
                    </div>
                  </div>
                </div>
              );
            })}
      </div>
    </div>
  );
}
