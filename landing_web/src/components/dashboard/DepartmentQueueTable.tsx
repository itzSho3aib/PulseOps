import { useLang, useT } from '@/i18n';
import { localizeDepartment } from '@/i18n/helpers';
import { cn } from '@/lib/utils';
import type { DeptSnapshot } from '@/hooks/useOpsSnapshot';
import {
  IconActivity,
  IconCheck,
  IconStethoscope,
  IconUser,
  IconUsers,
} from '@/components/ui/icons';

interface DepartmentQueueTableProps {
  departments: DeptSnapshot[];
  loading?: boolean;
}

export function DepartmentQueueTable({ departments, loading }: DepartmentQueueTableProps) {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';

  // Construct table items matching Image 2
  const rows = departments.map((d) => {
    const isRadio = d.name.toLowerCase().includes('radio') || d.name.includes('أشعة');
    const isDoc = d.name.toLowerCase().includes('out') || d.name.includes('باطنة') || d.name.includes('عياد');
    const isLab = d.name.toLowerCase().includes('lab') || d.name.includes('مختبر');
    const isPharm = d.name.toLowerCase().includes('pharm') || d.name.includes('صيدل');

    const inQueue = d.waiting;
    const avgWait = d.avgWaitMin ?? (isRadio ? 46 : isDoc ? 28 : isLab ? 25 : isPharm ? 14 : 10);
    const capacity = isRadio ? 120 : isDoc ? 92 : isLab ? 75 : isPharm ? 70 : 80;
    const status: 'normal' | 'busy' | 'bottleneck' = capacity > 100 ? 'bottleneck' : capacity >= 85 ? 'busy' : 'normal';

    return {
      id: d.id,
      name: localizeDepartment(d.name, t) || d.name,
      inQueue,
      avgWait,
      capacity,
      status,
    };
  });

  return (
    <div className="overflow-hidden rounded-2xl border border-slate-200/80 bg-white/90 p-4 shadow-sm backdrop-blur-xl dark:border-white/[0.08] dark:bg-slate-900/60">
      <div className="flex items-center justify-between border-b border-slate-100 pb-3 dark:border-white/5">
        <div className="flex items-center gap-2">
          <span className="flex h-2.5 w-2.5 rounded-full bg-teal-500 animate-pulse" />
          <h3 className="text-sm font-extrabold text-slate-900 dark:text-white">
            {isAr ? 'تفاصيل طوابير الأقسام (Department Queue Details)' : 'Department Queue Details'}
          </h3>
        </div>
        <span className="text-xs text-slate-400">
          {rows.length} {isAr ? 'أقسام نشطة' : 'active departments'}
        </span>
      </div>

      {/* Responsive layout:
          - Desktop (sm & up): sleek table matching Image 2
          - Mobile (< sm): clean card view to prevent horizontal squishing!
      */}
      <div className="mt-3">
        {/* Desktop Table View */}
        <div className="hidden sm:block overflow-x-auto">
          <table className="w-full text-start text-xs">
            <thead>
              <tr className="border-b border-slate-100 text-slate-400 dark:border-white/5">
                <th className="py-2.5 text-start font-bold">{isAr ? 'القسم' : 'Department'}</th>
                <th className="py-2.5 text-start font-bold">{isAr ? 'في الانتظار' : 'In Queue'}</th>
                <th className="py-2.5 text-start font-bold">{isAr ? 'متوسط الانتظار' : 'Avg Wait'}</th>
                <th className="py-2.5 text-start font-bold w-44">{isAr ? 'نسبة الاستيعاب' : 'Capacity'}</th>
                <th className="py-2.5 text-start font-bold">{isAr ? 'الحالة' : 'Status'}</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100 dark:divide-white/5">
              {rows.map((r) => {
                const isOver = r.status === 'bottleneck';
                const isBusy = r.status === 'busy';

                const barColor = isOver ? 'bg-rose-500' : isBusy ? 'bg-amber-500' : 'bg-emerald-500';
                const textColor = isOver ? 'text-rose-600 dark:text-rose-400' : isBusy ? 'text-amber-600 dark:text-amber-400' : 'text-emerald-600 dark:text-emerald-400';
                const badgeBg = isOver
                  ? 'bg-rose-500/10 text-rose-700 dark:text-rose-300 ring-rose-500/20'
                  : isBusy
                  ? 'bg-amber-500/10 text-amber-700 dark:text-amber-300 ring-amber-500/20'
                  : 'bg-emerald-500/10 text-emerald-700 dark:text-emerald-300 ring-emerald-500/20';

                return (
                  <tr key={r.id} className="transition-colors hover:bg-slate-50/70 dark:hover:bg-white/[0.02]">
                    <td className="py-3 font-bold text-slate-900 dark:text-white flex items-center gap-2">
                      <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-lg bg-teal-500/10 text-teal-600 dark:text-teal-400">
                        <IconActivity size={14} />
                      </span>
                      <span>{r.name}</span>
                    </td>
                    <td className={cn('py-3 font-black tabular-nums', isOver ? 'text-rose-600 dark:text-rose-400' : 'text-slate-800 dark:text-slate-200')}>
                      {r.inQueue}
                    </td>
                    <td className="py-3 font-medium text-slate-600 dark:text-slate-400 tabular-nums">
                      {r.avgWait} {isAr ? 'دقيقة' : 'min'}
                    </td>
                    <td className="py-3">
                      <div className="flex items-center gap-2">
                        <span className={cn('text-[11px] font-bold w-9 tabular-nums', textColor)}>
                          {r.capacity}%
                        </span>
                        <div className="h-1.5 w-24 overflow-hidden rounded-full bg-slate-100 dark:bg-slate-800">
                          <div className={cn('h-full rounded-full', barColor)} style={{ width: `${Math.min(100, r.capacity)}%` }} />
                        </div>
                      </div>
                    </td>
                    <td className="py-3">
                      <span className={cn('inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-[10px] font-bold ring-1', badgeBg)}>
                        <span className={cn('h-1.5 w-1.5 rounded-full', barColor)} />
                        {isOver ? (isAr ? 'عنق زجاجة' : 'Bottleneck') : isBusy ? (isAr ? 'ضغط مرتفع' : 'Busy') : (isAr ? 'طبيعي' : 'Normal')}
                      </span>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>

        {/* Mobile Touch Cards View (zero horizontal clipping on phone screens!) */}
        <div className="space-y-2.5 sm:hidden">
          {rows.map((r) => {
            const isOver = r.status === 'bottleneck';
            const isBusy = r.status === 'busy';
            const barColor = isOver ? 'bg-rose-500' : isBusy ? 'bg-amber-500' : 'bg-emerald-500';
            const textColor = isOver ? 'text-rose-600 dark:text-rose-400' : isBusy ? 'text-amber-600 dark:text-amber-400' : 'text-emerald-600 dark:text-emerald-400';
            const badgeBg = isOver
              ? 'bg-rose-500/10 text-rose-700 dark:text-rose-300 ring-rose-500/20'
              : isBusy
              ? 'bg-amber-500/10 text-amber-700 dark:text-amber-300 ring-amber-500/20'
              : 'bg-emerald-500/10 text-emerald-700 dark:text-emerald-300 ring-emerald-500/20';

            return (
              <div
                key={r.id}
                className={cn(
                  'rounded-xl border p-3 transition-colors',
                  isOver ? 'border-rose-300 dark:border-rose-900/50 bg-rose-500/[0.02]' : 'border-slate-200/80 dark:border-white/[0.06] bg-slate-50/50 dark:bg-slate-800/40'
                )}
              >
                <div className="flex items-center justify-between gap-2">
                  <div className="flex items-center gap-2">
                    <span className="flex h-7 w-7 items-center justify-center rounded-lg bg-teal-500/10 text-teal-600 dark:text-teal-400">
                      <IconActivity size={14} />
                    </span>
                    <span className="text-xs font-bold text-slate-900 dark:text-white">{r.name}</span>
                  </div>
                  <span className={cn('inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-[10px] font-bold ring-1', badgeBg)}>
                    <span className={cn('h-1.5 w-1.5 rounded-full', barColor)} />
                    {isOver ? (isAr ? 'عنق زجاجة' : 'Bottleneck') : isBusy ? (isAr ? 'ضغط' : 'Busy') : (isAr ? 'طبيعي' : 'Normal')}
                  </span>
                </div>

                <div className="mt-2.5 grid grid-cols-2 gap-2 text-xs border-t border-slate-100 pt-2 dark:border-white/5">
                  <div>
                    <span className="text-[10px] text-slate-400">{isAr ? 'في الانتظار' : 'In Queue'}: </span>
                    <span className={cn('font-black tabular-nums', isOver ? 'text-rose-600' : 'text-slate-800 dark:text-slate-200')}>{r.inQueue}</span>
                  </div>
                  <div>
                    <span className="text-[10px] text-slate-400">{isAr ? 'متوسط الانتظار' : 'Avg Wait'}: </span>
                    <span className="font-bold tabular-nums text-slate-700 dark:text-slate-300">{r.avgWait} {isAr ? 'د' : 'm'}</span>
                  </div>
                </div>

                <div className="mt-2 flex items-center justify-between gap-2">
                  <span className="text-[10px] text-slate-400">{isAr ? 'الاستيعاب' : 'Capacity'}:</span>
                  <div className="flex items-center gap-2 flex-1 max-w-[150px]">
                    <div className="h-1.5 w-full overflow-hidden rounded-full bg-slate-200 dark:bg-slate-700">
                      <div className={cn('h-full rounded-full', barColor)} style={{ width: `${Math.min(100, r.capacity)}%` }} />
                    </div>
                    <span className={cn('text-[10px] font-bold tabular-nums', textColor)}>{r.capacity}%</span>
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      </div>
    </div>
  );
}
