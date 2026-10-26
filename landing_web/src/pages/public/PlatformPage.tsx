import { PublicLayout } from '@/components/public/PublicLayout';
import { PageHero, PageSection, SectionHeading, FeatureCard, StatBand, CtaBand, pick } from '@/components/public/sections';
import { useLang } from '@/i18n';
import {
  IconActivity,
  IconBarChart,
  IconCalendar,
  IconChat,
  IconClipboard,
  IconCpuChip,
  IconDashboard,
  IconGlobe,
  IconList,
  IconSettings,
  IconStethoscope,
  IconUserCheck,
  IconWorkflow,
  IconZap,
} from '@/components/ui/icons';

export default function PlatformPage() {
  const { lang } = useLang();
  const isAr = lang === 'ar';

  const workspaces = [
    {
      icon: <IconUserCheck size={22} />,
      title: pick(lang, { ar: 'تجربة المريض', en: 'Patient Experience' }),
      desc: pick(lang, {
        ar: 'حجز مواعيد بثلاث خطوات، حالة طابور لحظية، ومساعد ذكي يجيب بلغة المريض.',
        en: 'Three-step booking, live queue status, and an AI assistant that answers in the patient’s own language.',
      }),
    },
    {
      icon: <IconStethoscope size={22} />,
      title: pick(lang, { ar: 'يوم الطبيب', en: 'Doctor Workspace' }),
      desc: pick(lang, {
        ar: 'جدول اليوم، المرضى القادمون، لوحة الطابور، وإحصاءات أداء شخصية.',
        en: 'Today’s schedule, upcoming patients, the live queue board, and personal performance stats.',
      }),
    },
    {
      icon: <IconClipboard size={22} />,
      title: pick(lang, { ar: 'الاستقبال', en: 'Front Desk' }),
      desc: pick(lang, {
        ar: 'بحث فوري عن المرضى، تسجيل وصول بلمسة واحدة، حجز مواعيد، ومرضى Walk-in.',
        en: 'Instant patient search, one-tap check-in, appointment booking, and walk-in registration.',
      }),
    },
    {
      icon: <IconActivity size={22} />,
      title: pick(lang, { ar: 'التمريض', en: 'Nursing Flow' }),
      desc: pick(lang, {
        ar: 'شاشة وصول مرتبة بالأولوية مع إدارة طابور لحظية لكل عيادة.',
        en: 'A priority-sorted arrivals screen with real-time queue management for every clinic.',
      }),
    },
    {
      icon: <IconBarChart size={22} />,
      title: pick(lang, { ar: 'القيادة التشغيلية', en: 'Operations Leadership' }),
      desc: pick(lang, {
        ar: 'مركز قيادة للأقسام والمستشفى: اختناقات، توقعات ذكية، وتوصيات قابلة للتنفيذ.',
        en: 'A command center for departments and hospitals: bottlenecks, ML forecasts, and actionable recommendations.',
      }),
    },
    {
      icon: <IconSettings size={22} />,
      title: pick(lang, { ar: 'إدارة المنظومة', en: 'Platform Administration' }),
      desc: pick(lang, {
        ar: 'إدارة مستخدمين وأدوار ومستشفيات متعددة مع سجلات تدقيق شاملة.',
        en: 'Users, roles, and multi-hospital governance with comprehensive audit trails.',
      }),
    },
  ];

  const modules = [
    { icon: <IconCalendar size={20} />, label: pick(lang, { ar: 'جدولة المواعيد', en: 'Smart Scheduling' }) },
    { icon: <IconList size={20} />, label: pick(lang, { ar: 'إدارة الطوابير', en: 'Live Queue Management' }) },
    { icon: <IconChat size={20} />, label: pick(lang, { ar: 'المساعد الذكي', en: 'AI Assistant' }) },
    { icon: <IconCpuChip size={20} />, label: pick(lang, { ar: 'توقعات التعلم الآلي', en: 'ML Forecasting' }) },
    { icon: <IconWorkflow size={20} />, label: pick(lang, { ar: 'أتمتة سير العمل', en: 'Workflow Automation' }) },
    { icon: <IconGlobe size={20} />, label: pick(lang, { ar: 'ثنائي اللغة RTL/LTR', en: 'Bilingual RTL/LTR' }) },
    { icon: <IconZap size={20} />, label: pick(lang, { ar: 'تنبيهات لحظية', en: 'Realtime Notifications' }) },
    { icon: <IconDashboard size={20} />, label: pick(lang, { ar: 'لوحات قيادة مخصصة لكل دور', en: 'Role-aware Dashboards' }) },
  ];

  return (
    <PublicLayout>
      <PageHero
        eyebrow={isAr ? 'المنصة' : 'Platform'}
        title={pick(lang, {
          ar: 'نظام تشغيل متكامل للمستشفيات الحديثة',
          en: 'One operating system for the modern hospital',
        })}
        subtitle={pick(lang, {
          ar: 'PulseOps يوحد تجربة المريض والطبيب والاستقبال والقيادة في منظومة واحدة متصلة — مصممة عام 2026 من اليوم الأول.',
          en: 'PulseOps unifies patients, doctors, front desk, and leadership in one connected system — designed for 2026 from day one.',
        })}
        primary={{ label: pick(lang, { ar: 'استكشف المنصة', en: 'Explore the Platform' }), to: '/features' }}
        secondary={{ label: pick(lang, { ar: 'شاهد الحلول', en: 'View Solutions' }), to: '/solutions' }}
      >
        {/* Architectural surface */}
        <div className="relative mx-auto mt-12 max-w-4xl">
          <div className="glass-04 surface-grid rounded-[2rem] p-6 sm:p-10">
            <div className="grid gap-3 sm:grid-cols-3">
              {workspaces.slice(0, 3).map((w) => (
                <div key={w.title} className="rounded-2xl border border-white/60 bg-white/60 p-4 text-center dark:border-white/10 dark:bg-white/5">
                  <span className="mx-auto flex h-10 w-10 items-center justify-center rounded-xl bg-teal-500/10 text-teal-600 dark:text-teal-300">{w.icon}</span>
                  <p className="mt-2 text-[11px] font-bold text-slate-700 dark:text-slate-200">{w.title}</p>
                </div>
              ))}
            </div>
            <div className="my-5 flex items-center justify-center gap-2">
              <span className="h-px flex-1 bg-gradient-to-r from-transparent via-teal-400/50 to-transparent" />
              <span className="rounded-full bg-gradient-to-r from-teal-500 to-cyan-500 px-4 py-1 text-[10px] font-black uppercase tracking-widest text-white">
                PulseOps Core
              </span>
              <span className="h-px flex-1 bg-gradient-to-r from-transparent via-teal-400/50 to-transparent" />
            </div>
            <div className="grid gap-3 sm:grid-cols-3">
              {workspaces.slice(3, 6).map((w) => (
                <div key={w.title} className="rounded-2xl border border-white/60 bg-white/60 p-4 text-center dark:border-white/10 dark:bg-white/5">
                  <span className="mx-auto flex h-10 w-10 items-center justify-center rounded-xl bg-cyan-500/10 text-cyan-600 dark:text-cyan-300">{w.icon}</span>
                  <p className="mt-2 text-[11px] font-bold text-slate-700 dark:text-slate-200">{w.title}</p>
                </div>
              ))}
            </div>
          </div>
        </div>
      </PageHero>

      <StatBand
        stats={[
          { value: '7', label: pick(lang, { ar: 'مساحات عمل متكاملة', en: 'Integrated workspaces' }) },
          { value: '2', label: pick(lang, { ar: 'لغتان بالكامل RTL/LTR', en: 'Languages, full RTL/LTR' }) },
          { value: '<1s', label: pick(lang, { ar: 'تحديثات لحظية', en: 'Realtime updates' }) },
          { value: '24/7', label: pick(lang, { ar: 'مساعد ذكي متاح دائماً', en: 'AI always available' }) },
        ]}
      />

      <PageSection>
        <SectionHeading
          eyebrow={isAr ? 'مساحات العمل' : 'Workspaces'}
          title={pick(lang, { ar: 'كل دور له مساحته الخاصة', en: 'Every role gets its own workspace' })}
          description={pick(lang, {
            ar: 'لا يوجد مستخدمو «مستخدمين» — كل شخص يرى ما يخصه فقط، مصممًا لأهم مهامه.',
            en: 'No generic users — each person sees exactly their world, designed around what matters most to them.',
          })}
        />
        <div className="mt-10 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {workspaces.map((w) => (
            <FeatureCard key={w.title} icon={w.icon} title={w.title} description={w.desc} />
          ))}
        </div>
      </PageSection>

      <PageSection>
        <SectionHeading
          eyebrow={isAr ? 'الوحدات' : 'Modules'}
          title={pick(lang, { ar: 'وحدات قوية تعمل كمنظومة واحدة', en: 'Powerful modules that work as one' })}
        />
        <div className="mt-8 grid grid-cols-2 gap-3 sm:grid-cols-4">
          {modules.map((m) => (
            <div key={m.label} className="glass-01 flex items-center gap-2.5 rounded-2xl px-4 py-3.5">
              <span className="shrink-0 text-teal-600 dark:text-teal-400">{m.icon}</span>
              <span className="text-xs font-bold text-slate-700 dark:text-slate-200">{m.label}</span>
            </div>
          ))}
        </div>
      </PageSection>

      <CtaBand
        title={pick(lang, { ar: 'جاهز ترى منظومتك تعمل؟', en: 'Ready to see your hospital run on PulseOps?' })}
        description={pick(lang, {
          ar: 'أنشئ حساباً تجريبياً خلال دقيقة واستكشف كل مساحات العمل.',
          en: 'Create a demo account in under a minute and explore every workspace.',
        })}
      />
    </PublicLayout>
  );
}
