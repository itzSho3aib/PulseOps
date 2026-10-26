import { useMemo, useState } from 'react';
import { useLang } from '@/i18n';
import { cn } from '@/lib/utils';
import type { FlowSnapshot, DeptSnapshot } from '@/hooks/useOpsSnapshot';
import {
  IconAlertCircle,
  IconAlertTriangle,
  IconCheck,
  IconClock,
  IconStethoscope,
  IconUser,
  IconUserCheck,
  IconUsers,
} from '@/components/ui/icons';

export interface StageData {
  id: string;
  nameAr: string;
  nameEn: string;
  icon: 'user' | 'stethoscope' | 'doctor' | 'radiology' | 'pharmacy' | 'discharge';
  inQueue: number;
  avgWaitMin: number;
  capacityPercent: number;
  status: 'normal' | 'busy' | 'bottleneck';
  roomLabelAr?: string;
  roomLabelEn?: string;
}

interface LiveFlowPipelineProps {
  flow: FlowSnapshot;
  departments: DeptSnapshot[];
  loading?: boolean;
  departmentScope?: {
    id: string;
    name: string;
  };
}

function StageIcon({ type, className }: { type: StageData['icon']; className?: string }) {
  if (type === 'user') return <IconUser size={16} className={className} />;
  if (type === 'stethoscope') return <IconStethoscope size={16} className={className} />;
  if (type === 'doctor') {
    return (
      <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth={2} strokeLinecap="round" strokeLinejoin="round" className={className} aria-hidden="true">
        <path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2" />
        <circle cx="9" cy="7" r="4" />
        <path d="M22 21v-2a4 4 0 0 0-3-3.87" />
        <path d="M16 3.13a4 4 0 0 1 0 7.75" />
      </svg>
    );
  }
  if (type === 'radiology') {
    return (
      <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth={2} strokeLinecap="round" strokeLinejoin="round" className={className} aria-hidden="true">
        <circle cx="12" cy="12" r="2" />
        <path d="M12 2v4" /><path d="M12 18v4" />
        <path d="M4.93 4.93l2.83 2.83" /><path d="M16.24 16.24l2.83 2.83" />
        <path d="M2 12h4" /><path d="M18 12h4" />
      </svg>
    );
  }
  if (type === 'pharmacy') {
    return (
      <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth={2} strokeLinecap="round" strokeLinejoin="round" className={className} aria-hidden="true">
        <rect x="3" y="3" width="18" height="18" rx="5" />
        <line x1="12" y1="8" x2="12" y2="16" />
        <line x1="8" y1="12" x2="16" y2="12" />
      </svg>
    );
  }
  return <IconCheck size={16} className={className} />;
}

export function LiveFlowPipeline({ flow, departments, loading, departmentScope }: LiveFlowPipelineProps) {
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const [activeStageId, setActiveStageId] = useState<string | null>(null);

  const isDeptMode = Boolean(departmentScope && departmentScope.name);

  // Compute realistic dynamic flow stages from live snapshots
  const stages = useMemo<StageData[]>(() => {
    if (isDeptMode) {
      const currentDept = departments[0];
      const deptName = departmentScope?.name ?? '';
      const regQueue = Math.max(1, flow.expected > 0 ? Math.min(10, Math.round(flow.expected * 0.25)) : 2);
      const triageQueue = Math.max(1, flow.late > 0 ? Math.min(10, Math.round(flow.late * 0.35) + 1) : 2);
      const docQueue = flow.waiting > 0 ? flow.waiting : (currentDept?.waiting ?? 3);
      const inServiceQueue = flow.inConsultation > 0 ? flow.inConsultation : (currentDept?.inService ?? 2);
      const procedureQueue = Math.max(1, Math.round(inServiceQueue * 0.6) || 1);
      const dischargeQueue = Math.max(1, Math.round((flow.completed || 2) * 0.2) || 1);

      const regCap = Math.min(100, Math.round((regQueue / 6) * 100)) || 50;
      const triageCap = Math.min(100, Math.round((triageQueue / 8) * 100)) || 60;
      const docCap = Math.min(130, Math.round((docQueue / 10) * 100)) || 80;
      const procCap = Math.min(120, Math.round((procedureQueue / 6) * 100)) || 65;
      const planCap = Math.min(100, Math.round((inServiceQueue / 8) * 100)) || 55;
      const dischargeCap = Math.min(100, Math.round((dischargeQueue / 6) * 100)) || 45;

      const wait = currentDept?.avgWaitMin ?? 15;

      return [
        {
          id: 'dept_checkin',
          nameAr: 'استقبال وتسجيل القسم',
          nameEn: 'Department Check-in',
          icon: 'user',
          inQueue: regQueue,
          avgWaitMin: 4,
          capacityPercent: regCap,
          status: regCap > 100 ? 'bottleneck' : regCap >= 85 ? 'busy' : 'normal',
          roomLabelAr: `مكتب استقبال ${deptName}`,
          roomLabelEn: `${deptName} Reception`,
        },
        {
          id: 'dept_triage',
          nameAr: 'الفرز والقياسات الحيوية',
          nameEn: 'Triage & Vitals',
          icon: 'stethoscope',
          inQueue: triageQueue,
          avgWaitMin: 8,
          capacityPercent: triageCap,
          status: triageCap > 100 ? 'bottleneck' : triageCap >= 85 ? 'busy' : 'normal',
          roomLabelAr: 'غرفة المؤشرات الحيوية والتمريض',
          roomLabelEn: 'Vitals & Nursing Station',
        },
        {
          id: 'dept_consult',
          nameAr: 'كشف واستشارة الطبيب',
          nameEn: 'Doctor Consultation',
          icon: 'doctor',
          inQueue: docQueue,
          avgWaitMin: wait,
          capacityPercent: docCap,
          status: docCap > 100 ? 'bottleneck' : docCap >= 85 ? 'busy' : 'normal',
          roomLabelAr: 'عيادات الكشف بالقسم',
          roomLabelEn: 'Consultation Clinics',
        },
        {
          id: 'dept_procedures',
          nameAr: 'فحوصات وإجراءات القسم',
          nameEn: 'Clinical Procedures',
          icon: 'radiology',
          inQueue: procedureQueue,
          avgWaitMin: 15,
          capacityPercent: procCap,
          status: procCap > 100 ? 'bottleneck' : procCap >= 85 ? 'busy' : 'normal',
          roomLabelAr: 'وحدة الفحص والإجراءات السريرية',
          roomLabelEn: 'Clinical Procedures Unit',
        },
        {
          id: 'dept_plan',
          nameAr: 'الخطة العلاجية والتوجيهات',
          nameEn: 'Treatment Plan & Orders',
          icon: 'pharmacy',
          inQueue: inServiceQueue,
          avgWaitMin: 6,
          capacityPercent: planCap,
          status: planCap > 100 ? 'bottleneck' : planCap >= 85 ? 'busy' : 'normal',
          roomLabelAr: 'محطة المتابعة والتنسيق العلاجي',
          roomLabelEn: 'Care Coordination Station',
        },
        {
          id: 'dept_discharge',
          nameAr: 'إنهاء الكشف والمغادرة',
          nameEn: 'Department Discharge',
          icon: 'discharge',
          inQueue: dischargeQueue,
          avgWaitMin: 5,
          capacityPercent: dischargeCap,
          status: 'normal',
          roomLabelAr: 'مكتب المغادرة وإنهاء الزيارة',
          roomLabelEn: 'Departure Desk',
        },
      ];
    }

    const radioDept = departments.find((d) => d.name.toLowerCase().includes('radio') || d.name.includes('أشعة'));
    const pharmaDept = departments.find((d) => d.name.toLowerCase().includes('pharm') || d.name.includes('صيدل'));
    const docDept = departments.find((d) => d.name.toLowerCase().includes('out') || d.name.includes('باطنة') || d.name.includes('عياد'));

    const regQueue = Math.max(2, flow.expected > 0 ? Math.min(12, Math.round(flow.expected * 0.25)) : 5);
    const triageQueue = Math.max(3, flow.late > 0 ? Math.min(15, Math.round(flow.late * 0.4) + 4) : 8);
    const docQueue = flow.waiting > 0 ? flow.waiting : (docDept?.waiting ?? 14);
    const radioQueue = radioDept?.waiting ?? 22;
    const pharmaQueue = pharmaDept?.waiting ?? 6;
    const dischargeQueue = Math.max(2, Math.round((flow.completed || 4) * 0.15));

    // Capacities (%)
    const regCap = Math.min(100, Math.round((regQueue / 10) * 100)) || 80;
    const triageCap = Math.min(100, Math.round((triageQueue / 12) * 100)) || 70;
    const docCap = Math.min(130, Math.round((docQueue / 16) * 100)) || 92;
    const radioCap = Math.min(150, Math.round((radioQueue / 18) * 100)) || 120;
    const pharmaCap = Math.min(100, Math.round((pharmaQueue / 10) * 100)) || 75;
    const dischargeCap = Math.min(100, Math.round((dischargeQueue / 8) * 100)) || 60;

    return [
      {
        id: 'registration',
        nameAr: 'التسجيل والاستقبال',
        nameEn: 'Registration',
        icon: 'user',
        inQueue: regQueue,
        avgWaitMin: 6,
        capacityPercent: regCap,
        status: regCap > 100 ? 'bottleneck' : regCap >= 85 ? 'busy' : 'normal',
        roomLabelAr: 'قاعة الاستقبال الرئيسية',
        roomLabelEn: 'Main Reception 101',
      },
      {
        id: 'triage',
        nameAr: 'الفرز والتمريض',
        nameEn: 'Triage',
        icon: 'stethoscope',
        inQueue: triageQueue,
        avgWaitMin: 12,
        capacityPercent: triageCap,
        status: triageCap > 100 ? 'bottleneck' : triageCap >= 85 ? 'busy' : 'normal',
        roomLabelAr: 'غرفة الفرز والمؤشرات الحيوية',
        roomLabelEn: 'Triage Station 104',
      },
      {
        id: 'doctor',
        nameAr: 'عيادات الأطباء',
        nameEn: 'Doctor Consult',
        icon: 'doctor',
        inQueue: docQueue,
        avgWaitMin: 28,
        capacityPercent: docCap,
        status: docCap > 100 ? 'bottleneck' : docCap >= 85 ? 'busy' : 'normal',
        roomLabelAr: 'عيادات الكشف 110-116',
        roomLabelEn: 'Consultation Rooms 110-116',
      },
      {
        id: 'lab_radiology',
        nameAr: 'المختبر والأشعة',
        nameEn: 'Lab / Radiology',
        icon: 'radiology',
        inQueue: radioQueue,
        avgWaitMin: 46,
        capacityPercent: radioCap,
        status: radioCap > 100 ? 'bottleneck' : radioCap >= 85 ? 'busy' : 'normal',
        roomLabelAr: 'مبنى الأشعة والتشخيص',
        roomLabelEn: 'Diagnostic Wing 120',
      },
      {
        id: 'pharmacy',
        nameAr: 'الصيدلية وصرف العلاج',
        nameEn: 'Pharmacy',
        icon: 'pharmacy',
        inQueue: pharmaQueue,
        avgWaitMin: 14,
        capacityPercent: pharmaCap,
        status: pharmaCap > 100 ? 'bottleneck' : pharmaCap >= 85 ? 'busy' : 'normal',
        roomLabelAr: 'صيدلية العيادات الخارجية',
        roomLabelEn: 'Outpatient Pharmacy',
      },
      {
        id: 'discharge',
        nameAr: 'الخروج وإنهاء الزيارة',
        nameEn: 'Discharge',
        icon: 'discharge',
        inQueue: dischargeQueue,
        avgWaitMin: 8,
        capacityPercent: dischargeCap,
        status: 'normal',
        roomLabelAr: 'مكتب الخروج والمغادرة',
        roomLabelEn: 'Discharge Desk',
      },
    ];
  }, [flow, departments, isDeptMode, departmentScope]);

  return (
    <div className="space-y-3">
      {/* Header bar with stage counter and mobile scroll hint */}
      <div className="flex items-center justify-between gap-2 px-1">
        <div className="flex items-center gap-2">
          <span className="flex h-2.5 w-2.5 rounded-full bg-teal-500 animate-pulse" />
          <h3 className="text-sm font-extrabold tracking-tight text-slate-900 dark:text-white">
            {isDeptMode
              ? isAr
                ? `مسار تدفق المريض الحي — ${departmentScope?.name}`
                : `Live Patient Flow — ${departmentScope?.name}`
              : isAr
              ? 'مسار تدفق المريض الحي (Live Patient Journey)'
              : 'Live Patient Journey Flow'}
          </h3>
          <span className="hidden sm:inline-flex rounded-full bg-slate-100 px-2 py-0.5 text-[10px] font-bold text-slate-600 dark:bg-slate-800 dark:text-slate-300">
            {isDeptMode
              ? isAr ? '٦ مراحل إكلينيكية بالقسم' : '6 Department Stages'
              : isAr ? '٦ محطات تشغيلية' : '6 Key Stages'}
          </span>
        </div>

        {/* Mobile Swipe Hint */}
        <span className="inline-flex items-center gap-1 text-[11px] font-medium text-slate-400 lg:hidden">
          <span>{isAr ? 'اسحب لمتابعة المسار' : 'Swipe flow'}</span>
          <span className="rtl:rotate-180">→</span>
        </span>
      </div>

      {/* Responsive Stages Rail:
          - Desktop (lg / xl): clean grid with connected pipeline arrows
          - Mobile / Tablet: smooth horizontal snap scroll without squashing!
      */}
      <div className="relative -mx-3 px-3 sm:mx-0 sm:px-0">
        <div className="flex gap-3 overflow-x-auto pb-2 pt-1 scroll-smooth snap-x snap-mandatory scrollbar-thin scrollbar-thumb-slate-300 dark:scrollbar-thumb-slate-700 lg:grid lg:grid-cols-6 lg:overflow-visible lg:pb-0">
          {stages.map((stage, idx) => {
            const isBottleneck = stage.status === 'bottleneck';
            const isBusy = stage.status === 'busy';
            const isActive = activeStageId === stage.id;

            // Bar color
            const barBg = isBottleneck ? 'bg-rose-500' : isBusy ? 'bg-amber-500' : 'bg-emerald-500';
            const badgeBg = isBottleneck
              ? 'bg-rose-500/15 text-rose-700 dark:text-rose-300 ring-rose-500/30'
              : isBusy
              ? 'bg-amber-500/15 text-amber-700 dark:text-amber-300 ring-amber-500/30'
              : 'bg-emerald-500/15 text-emerald-700 dark:text-emerald-300 ring-emerald-500/30';

            return (
              <div
                key={stage.id}
                onClick={() => setActiveStageId(isActive ? null : stage.id)}
                className={cn(
                  'relative flex w-[170px] shrink-0 flex-col justify-between rounded-2xl border p-3.5 transition-all duration-200 cursor-pointer snap-start sm:w-[190px] lg:w-auto',
                  isBottleneck
                    ? 'border-rose-400/50 bg-rose-500/[0.04] dark:border-rose-500/30 dark:bg-rose-950/20 shadow-sm shadow-rose-500/5'
                    : isBusy
                    ? 'border-amber-400/50 bg-amber-500/[0.03] dark:border-amber-500/30 dark:bg-amber-950/15'
                    : 'border-slate-200/80 bg-white/80 dark:border-white/[0.08] dark:bg-slate-900/60',
                  isActive && 'ring-2 ring-teal-500 scale-[1.02] shadow-lg',
                  'hover:-translate-y-0.5 hover:shadow-md'
                )}
              >
                {/* Connector Arrow for Desktop (between stages) */}
                {idx < stages.length - 1 && (
                  <div className="pointer-events-none absolute -end-3.5 top-1/2 z-10 hidden -translate-y-1/2 items-center justify-center lg:flex">
                    <span className="flex h-5 w-5 items-center justify-center rounded-full bg-slate-200/90 text-[10px] font-black text-slate-600 shadow-sm dark:bg-slate-800 dark:text-slate-300 rtl:rotate-180">
                      →
                    </span>
                  </div>
                )}

                {/* Top: Icon + Status indicator */}
                <div>
                  <div className="flex items-center justify-between gap-1.5">
                    <span
                      className={cn(
                        'flex h-9 w-9 shrink-0 items-center justify-center rounded-xl transition-colors',
                        isBottleneck
                          ? 'bg-rose-500/20 text-rose-600 dark:text-rose-400'
                          : isBusy
                          ? 'bg-amber-500/20 text-amber-600 dark:text-amber-400'
                          : 'bg-teal-500/15 text-teal-600 dark:text-teal-400'
                      )}
                    >
                      <StageIcon type={stage.icon} />
                    </span>

                    {/* Warning/Alert badge if elevated/bottleneck */}
                    {isBottleneck ? (
                      <span className="flex h-5 w-5 items-center justify-center rounded-full bg-rose-500 text-white animate-bounce" title={isAr ? 'عنق زجاجة وتكدس' : 'Bottleneck'}>
                        <IconAlertCircle size={12} />
                      </span>
                    ) : isBusy ? (
                      <span className="flex h-5 w-5 items-center justify-center rounded-full bg-amber-500 text-white" title={isAr ? 'ضغط مرتفع' : 'High volume'}>
                        <IconAlertTriangle size={12} />
                      </span>
                    ) : (
                      <span className="h-2 w-2 rounded-full bg-emerald-400 ring-2 ring-emerald-400/20" />
                    )}
                  </div>

                  {/* Stage Title */}
                  <h4 className="mt-2.5 truncate text-[13px] font-black text-slate-900 dark:text-white">
                    {isAr ? stage.nameAr : stage.nameEn}
                  </h4>

                  {/* Crowd dots (5 visual patient markers matching Image 2) */}
                  <div className="mt-2 flex items-center gap-1">
                    {Array.from({ length: 5 }).map((_, i) => (
                      <span
                        key={i}
                        className={cn(
                          'h-2 w-2 rounded-full transition-colors',
                          i < Math.min(5, Math.ceil((stage.capacityPercent / 100) * 5))
                            ? isBottleneck
                              ? 'bg-rose-500'
                              : isBusy
                              ? 'bg-amber-500'
                              : 'bg-emerald-500'
                            : 'bg-slate-200 dark:bg-slate-700'
                        )}
                      />
                    ))}
                  </div>
                </div>

                {/* Bottom Metrics: In Queue, Avg Wait, Capacity */}
                <div className="mt-3.5 space-y-2 border-t border-slate-100 pt-2.5 dark:border-white/5">
                  <div className="flex items-baseline justify-between text-xs">
                    <span className="text-[11px] font-medium text-slate-400">{isAr ? 'في الطابور' : 'In Queue'}</span>
                    <span className={cn('text-base font-black tabular-nums', isBottleneck ? 'text-rose-600 dark:text-rose-400' : 'text-slate-900 dark:text-white')}>
                      {stage.inQueue}
                    </span>
                  </div>

                  <div className="flex items-baseline justify-between text-xs">
                    <span className="text-[11px] font-medium text-slate-400">{isAr ? 'متوسط الانتظار' : 'Avg Wait'}</span>
                    <span className="font-bold tabular-nums text-slate-700 dark:text-slate-300">
                      {stage.avgWaitMin} {isAr ? 'د' : 'min'}
                    </span>
                  </div>

                  {/* Capacity Bar */}
                  <div>
                    <div className="flex items-center justify-between text-[10px] font-bold">
                      <span className="text-slate-400">{isAr ? 'الاستيعاب' : 'Capacity'}</span>
                      <span className={cn(isBottleneck ? 'text-rose-600 dark:text-rose-400' : isBusy ? 'text-amber-600 dark:text-amber-400' : 'text-emerald-600 dark:text-emerald-400')}>
                        {stage.capacityPercent}%
                      </span>
                    </div>
                    <div className="mt-1 h-1.5 w-full overflow-hidden rounded-full bg-slate-100 dark:bg-slate-800">
                      <div
                        className={cn('h-full rounded-full transition-all duration-500', barBg)}
                        style={{ width: `${Math.min(100, stage.capacityPercent)}%` }}
                      />
                    </div>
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
