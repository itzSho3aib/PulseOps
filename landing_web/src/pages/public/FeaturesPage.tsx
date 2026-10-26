import { PublicLayout } from '@/components/public/PublicLayout';
import { PageHero, PageSection, SectionHeading, FeatureCard, CtaBand, pick } from '@/components/public/sections';
import { useLang } from '@/i18n';
import {
  IconActivity,
  IconBarChart,
  IconBell,
  IconCalendar,
  IconCpuChip,
  IconDatabase,
  IconFileText,
  IconGlobe,
  IconList,
  IconLock,
  IconSearch,
  IconShield,
  IconWorkflow,
  IconZap,
} from '@/components/ui/icons';

export default function FeaturesPage() {
  const { lang } = useLang();
  const isAr = lang === 'ar';

  const groups = [
    {
      title: pick(lang, { ar: 'التشغيل اليومي', en: 'Daily Operations' }),
      features: [
        { icon: <IconCalendar size={22} />, title: pick(lang, { ar: 'جدولة ذكية', en: 'Smart scheduling' }), desc: pick(lang, { ar: 'مواعيد، فترات زمنية حقيقية من جداول الأطباء، وكشف تعارض تلقائي.', en: 'Appointments driven by real doctor schedules with automatic conflict detection.' }) },
        { icon: <IconList size={22} />, title: pick(lang, { ar: 'طوابير لحظية', en: 'Live queues' }), desc: pick(lang, { ar: 'تذاكر مرقمة، استدعاء فوري، وحالة محدثة لحظياً للجميع في نفس اللحظة.', en: 'Numbered tickets, instant calling, and WebSocket updates so everyone sees the same moment.' }) },
        { icon: <IconZap size={22} />, title: pick(lang, { ar: 'مرضى Walk-in', en: 'Walk-ins' }), desc: pick(lang, { ar: 'تسجيل مريض فوري واستدعاؤه لأقرب فتحة متاحة دون موعد مسبق.', en: 'Register a patient on the spot and pull them into the next available opening.' }) },
        { icon: <IconBell size={22} />, title: pick(lang, { ar: 'تنبيهات متعددة القنوات', en: 'Multi-channel alerts' }), desc: pick(lang, { ar: 'إشعارات داخل التطبيق وبريد إلكتروني وتذكير قبل الموعد بـ 24 ساعة تلقائياً.', en: 'In-app notifications, email, and an automatic 24-hour appointment reminder.' }) },
      ],
    },
    {
      title: pick(lang, { ar: 'الذكاء التشغيلي', en: 'Operational Intelligence' }),
      features: [
        { icon: <IconCpuChip size={22} />, title: pick(lang, { ar: 'توقع الحمل وعدم الحضور', en: 'Load & no-show forecasting' }), desc: pick(lang, { ar: 'نماذج تعلم آلي تتنبأ بضغط الأقسام واحتمال عدم حضور المرضى.', en: 'ML models predict department pressure and each patient’s no-show likelihood.' }) },
        { icon: <IconActivity size={22} />, title: pick(lang, { ar: 'تحليل الاختناقات', en: 'Bottleneck analysis' }), desc: pick(lang, { ar: 'حدد أين يتعطل التدفق: استقبال، فحص، أو غرفة الطبيب — مع اتجاه زمني.', en: 'See where flow stalls: check-in, triage, or the doctor’s room — with trends over time.' }) },
        { icon: <IconBarChart size={22} />, title: pick(lang, { ar: 'تحليلات تنفيذية', en: 'Executive analytics' }), desc: pick(lang, { ar: 'لوحات مخصصة لكل مستوى قيادي: قسم، مستشفى، أو المنصة بالكامل.', en: 'Dashboards scoped to each leadership level: department, hospital, or whole platform.' }) },
        { icon: <IconFileText size={22} />, title: pick(lang, { ar: 'معرفة المستشفى (RAG)', en: 'Hospital knowledge (RAG)' }), desc: pick(lang, { ar: 'اسأل عن السياسات واحصل على إجابة موثقة من مستندات مستشفاك الرسمية.', en: 'Ask about policies and get cited answers from your hospital’s official documents.' }) },
      ],
    },
    {
      title: pick(lang, { ar: 'المنصة والثقة', en: 'Platform & Trust' }),
      features: [
        { icon: <IconGlobe size={22} />, title: pick(lang, { ar: 'ثنائي اللغة RTL/LTR', en: 'Bilingual RTL/LTR' }), desc: pick(lang, { ar: 'واجهة عربية حقيقية الاتجاه — ليس مجرد نص مترجم — مع مفتاح لحظي بدون إعادة تحميل.', en: 'A truly RTL Arabic interface — not just translated text — with instant switching, no reload.' }) },
        { icon: <IconShield size={22} />, title: pick(lang, { ar: 'صلاحيات دقيقة RBAC', en: 'Granular RBAC' }), desc: pick(lang, { ar: 'كل مسار وكل عملية محمية بأدوار وصلاحيات دقيقة لكل مستشفى.', en: 'Every route and action protected by role and permission checks scoped per hospital.' }) },
        { icon: <IconLock size={22} />, title: pick(lang, { ar: 'أمان الجلسات', en: 'Session security' }), desc: pick(lang, { ar: 'رموز وصول قصيرة العمر مع تدوير تلقائي لرموز التحديث وإلغاء فوري عند الخروج.', en: 'Short-lived access tokens with rotating refresh tokens and instant revocation on logout.' }) },
        { icon: <IconDatabase size={22} />, title: pick(lang, { ar: 'سجل تدقيق شامل', en: 'Full audit trail' }), desc: pick(lang, { ar: 'كل عملية حساسة مسجلة: من فعل ماذا، متى، وعلى أي بيانات.', en: 'Every sensitive action recorded: who did what, when, and on which data.' }) },
        { icon: <IconWorkflow size={22} />, title: pick(lang, { ar: 'أتمتة سير العمل', en: 'Workflow automation' }), desc: pick(lang, { ar: 'مصادر أحداث جاهزة للربط مع n8n لبناء أتمتة مؤسسية بلا كود.', en: 'Event sources ready to wire into n8n for no-code enterprise automation.' }) },
        { icon: <IconSearch size={22} />, title: pick(lang, { ar: 'بحث شامل Ctrl+K', en: 'Global command search' }), desc: pick(lang, { ar: 'ابحث في الصفحات والمهام من أي شاشة — محترماً لصلاحيات دورك.', en: 'Search pages and tasks from anywhere — always scoped to your role’s permissions.' }) },
      ],
    },
  ];

  return (
    <PublicLayout>
      <PageHero
        eyebrow={isAr ? 'المزايا' : 'Features'}
        title={pick(lang, { ar: 'كل ما يحتاجه المستشفى للعمل بذكاء', en: 'Everything a hospital needs to run intelligently' })}
        subtitle={pick(lang, {
          ar: 'من أول حجز مريض إلى آخر تقرير تنفيذي — مزايا متكاملة صُممت لتعمل معاً منذ اليوم الأول.',
          en: 'From the first patient booking to the last executive report — integrated features designed to work together from day one.',
        })}
        primary={{ label: pick(lang, { ar: 'ابدأ الآن', en: 'Get Started' }), to: '/register' }}
        secondary={{ label: pick(lang, { ar: 'استكشف المنصة', en: 'Explore the Platform' }), to: '/platform' }}
      />

      {groups.map((g) => (
        <PageSection key={g.title}>
          <SectionHeading title={g.title} />
          <div className="mt-10 grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
            {g.features.map((f) => (
              <FeatureCard key={f.title} icon={f.icon} title={f.title} description={f.desc} />
            ))}
          </div>
        </PageSection>
      ))}

      <CtaBand
        title={pick(lang, { ar: 'شغّل مستشفاك بذكاء، بدءاً من اليوم', en: 'Run your hospital intelligently, starting today' })}
        description={pick(lang, {
          ar: 'أنشئ حساباً واستكشف المنظومة كاملة بحسابات تجريبية لكل دور.',
          en: 'Create an account and explore the full platform with demo accounts for every role.',
        })}
      />
    </PublicLayout>
  );
}
