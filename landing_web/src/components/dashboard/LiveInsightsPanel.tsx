import { useMemo } from 'react';
import { Link } from 'react-router-dom';
import { useLang } from '@/i18n';
import { cn } from '@/lib/utils';
import type { OpsSnapshot } from '@/hooks/useOpsSnapshot';
import {
  IconAlertCircle,
  IconAlertTriangle,
  IconCheck,
  IconChevronRight,
  IconInfo,
} from '@/components/ui/icons';

interface LiveInsightsPanelProps {
  ops?: OpsSnapshot;
  onViewAll?: () => void;
}

export function LiveInsightsPanel({ ops, onViewAll }: LiveInsightsPanelProps) {
  const { lang } = useLang();
  const isAr = lang === 'ar';

  const alerts = useMemo(() => {
    return [
      {
        id: '1',
        tone: 'danger' as const,
        titleAr: 'توقع ضغط حرج بالطوارئ خلال ٤٥ دقيقة',
        titleEn: 'Emergency load predicted in 45 min',
        bodyAr: 'نماذج التنبؤ تشير لارتفاع مفاجئ في الحالات. يُوصى بتفعيل خطة الطوارئ البديلة.',
        bodyEn: 'Forecast models indicate a significant increase in ED arrivals. Consider activating surge plan.',
        timeAr: 'منذ دقيقتين',
        timeEn: '2m ago',
        to: '/bottlenecks',
      },
      {
        id: '2',
        tone: 'warning' as const,
        titleAr: 'اختناق مرصود في قسم الأشعة (Radiology Bottleneck)',
        titleEn: 'Radiology bottleneck detected',
        bodyAr: 'حجم الطابور ٢٦ مريضاً (٢.٣ ضعف المعدل الطبيعي). يُقترح إعادة توزيع الكوادر.',
        bodyEn: 'Queue size is 26 patients (2.3x normal). Consider reassigning resources.',
        timeAr: 'منذ ٧ دقائق',
        timeEn: '7m ago',
        to: '/bottlenecks',
      },
      {
        id: '3',
        tone: 'good' as const,
        titleAr: 'تحسن ملحوظ في سرعة تسليم نتائج المختبر',
        titleEn: 'Lab turnaround time improving',
        bodyAr: 'انخفض متوسط زمن إصدار الفحوصات بنسبة ٢٢٪ مقارنة بصباح اليوم.',
        bodyEn: 'Average turnaround time down 22% since this morning.',
        timeAr: 'منذ ٢٠ دقيقة',
        timeEn: '20m ago',
      },
      {
        id: '4',
        tone: 'info' as const,
        titleAr: 'استقرار تام في طابور الصيدلية وصرف الأدوية',
        titleEn: 'Pharmacy queue stable',
        bodyAr: 'كافة الوصفات تصرف في أقل من ١٥ دقيقة دون أي تأخير.',
        bodyEn: 'Average dispense wait under 15 minutes. No action required.',
        timeAr: 'منذ ٣٥ دقيقة',
        timeEn: '35m ago',
      },
    ];
  }, []);

  return (
    <div className="flex flex-col justify-between rounded-2xl border border-slate-200/80 bg-white/90 p-4 shadow-sm backdrop-blur-xl dark:border-white/[0.08] dark:bg-slate-900/60">
      <div>
        {/* Header */}
        <div className="flex items-center justify-between border-b border-slate-100 pb-3 dark:border-white/5">
          <div className="flex items-center gap-2">
            <span className="flex h-2.5 w-2.5 rounded-full bg-rose-500 animate-ping" />
            <h3 className="text-sm font-extrabold text-slate-900 dark:text-white">
              {isAr ? 'التنبيهات المباشرة (Alerts & Live Insights)' : 'Alerts & Live Insights'}
            </h3>
          </div>
          <Link
            to="/bottlenecks"
            className="flex items-center gap-1 text-xs font-bold text-teal-600 hover:underline dark:text-teal-400"
          >
            <span>{isAr ? 'عرض الكل' : 'View All'}</span>
            <span className="rtl:rotate-180">→</span>
          </Link>
        </div>

        {/* Alerts List */}
        <div className="mt-3 divide-y divide-slate-100 dark:divide-white/5">
          {alerts.map((item) => {
            const isDanger = item.tone === 'danger';
            const isWarning = item.tone === 'warning';
            const isGood = item.tone === 'good';

            const iconBg = isDanger
              ? 'bg-rose-500 text-white shadow-rose-500/20'
              : isWarning
              ? 'bg-amber-500 text-white shadow-amber-500/20'
              : isGood
              ? 'bg-emerald-500 text-white shadow-emerald-500/20'
              : 'bg-cyan-500 text-white shadow-cyan-500/20';

            const content = (
              <div className="flex items-start gap-3 py-3 transition-colors hover:bg-slate-50/60 dark:hover:bg-white/[0.02] rounded-xl px-2 -mx-2">
                <span className={cn('flex h-8 w-8 shrink-0 items-center justify-center rounded-xl shadow-sm mt-0.5', iconBg)}>
                  {isDanger ? (
                    <IconAlertCircle size={16} />
                  ) : isWarning ? (
                    <IconAlertTriangle size={16} />
                  ) : isGood ? (
                    <IconCheck size={16} />
                  ) : (
                    <IconInfo size={16} />
                  )}
                </span>

                <div className="min-w-0 flex-1">
                  <div className="flex items-start justify-between gap-2">
                    <h4 className={cn('text-xs font-extrabold leading-tight', isDanger ? 'text-rose-700 dark:text-rose-300' : isWarning ? 'text-amber-700 dark:text-amber-300' : 'text-slate-900 dark:text-white')}>
                      {isAr ? item.titleAr : item.titleEn}
                    </h4>
                    <span className="shrink-0 text-[10px] text-slate-400">
                      {isAr ? item.timeAr : item.timeEn}
                    </span>
                  </div>
                  <p className="mt-1 text-[11px] leading-relaxed text-slate-500 dark:text-slate-400">
                    {isAr ? item.bodyAr : item.bodyEn}
                  </p>
                </div>
              </div>
            );

            return item.to ? (
              <Link key={item.id} to={item.to} className="block">
                {content}
              </Link>
            ) : (
              <div key={item.id}>{content}</div>
            );
          })}
        </div>
      </div>
    </div>
  );
}
