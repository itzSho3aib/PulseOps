import { PublicLayout } from '@/components/public/PublicLayout';
import { PageHero, PageSection, SectionHeading, FeatureCard, CtaBand, pick } from '@/components/public/sections';
import { useLang } from '@/i18n';
import {
  IconActivity,
  IconBell,
  IconCalendarPlus,
  IconChat,
  IconCheckCircle,
  IconList,
  IconStethoscope,
  IconTrendingUp,
  IconUserCheck,
} from '@/components/ui/icons';

export default function SolutionsPage() {
  const { lang } = useLang();
  const isAr = lang === 'ar';

  const solutions = [
    {
      id: 'patients',
      eyebrow: isAr ? 'للمرضى' : 'For Patients',
      title: pick(lang, { ar: 'رعاية تبدأ قبل وصولك', en: 'Care that starts before you arrive' }),
      desc: pick(lang, {
        ar: 'لا طوابير عمياء ولا مكالمات متكررة. المريض يحجز، يتتبع دوره لحظياً، ويستلم تذكير ذكي حين يحان وقت التحرك.',
        en: 'No blind waiting, no repeated calls. Patients book, follow their turn live, and get a smart nudge when it is time to leave for the hospital.',
      }),
      features: [
        { icon: <IconCalendarPlus size={20} />, title: pick(lang, { ar: 'حجز خلال دقيقة', en: 'Booking in a minute' }), desc: pick(lang, { ar: 'اختر التخصص والطبيب والوقت — مع بدائل فورية إذا امتلأ الموعد.', en: 'Pick specialty, doctor, and time — with instant alternatives if a slot fills.' }) },
        { icon: <IconList size={20} />, title: pick(lang, { ar: 'طابور شفاف', en: 'A transparent queue' }), desc: pick(lang, { ar: 'رقمك وموقعك ووقتك المتوقع — محدثة لحظياً على هاتفك.', en: 'Your number, your place, your estimated time — live on your phone.' }) },
        { icon: <IconChat size={20} />, title: pick(lang, { ar: 'مساعد ذكي', en: 'AI assistant' }), desc: pick(lang, { ar: 'يجيب عن أسئلتك ويحجز ويذكّرك — بلغتك: العربية أو الإنجليزية.', en: 'Answers questions, books, and reminds — in your language: Arabic or English.' }) },
        { icon: <IconBell size={20} />, title: pick(lang, { ar: 'تنبيهات ذكية', en: 'Smart reminders' }), desc: pick(lang, { ar: 'تنبيه قبل موعدك بـ 24 ساعة وحين يحان دورك بالضبط.', en: 'A reminder 24 hours before your visit and the moment your turn arrives.' }) },
      ],
    },
    {
      id: 'doctors',
      eyebrow: isAr ? 'للأطباء' : 'For Doctors',
      title: pick(lang, { ar: 'يومك الإكلينيكي، منظّم بالكامل', en: 'Your clinical day, fully orchestrated' }),
      desc: pick(lang, {
        ar: 'منظومة تعرف جدولك وتدير طابورك وتحترم تركيزك — فتقضي وقتك مع المرضى لا مع الشاشات.',
        en: 'A system that knows your schedule, runs your queue, and protects your focus — so your time goes to patients, not screens.',
      }),
      features: [
        { icon: <IconStethoscope size={20} />, title: pick(lang, { ar: 'يومي الإكلينيكي', en: 'My Clinical Day' }), desc: pick(lang, { ar: 'المريض التالي أولاً — دائماً في المقدمة عند الفتح.', en: 'The next patient first — literally at the top when you sign in.' }) },
        { icon: <IconUserCheck size={20} />, title: pick(lang, { ar: 'استدعاء بلمسة', en: 'One-tap calling' }), desc: pick(lang, { ar: 'استدعِ المريض التالي وتلقى إشعاراً لحظياً على هاتفه.', en: 'Call the next patient; their phone lights up instantly.' }) },
        { icon: <IconActivity size={20} />, title: pick(lang, { ar: 'لوحة الطابور', en: 'Queue board' }), desc: pick(lang, { ar: 'رؤية كاملة لمن وصل ومن ينتظر ومن تأخر.', en: 'Full visibility of arrivals, waiting, and no-shows.' }) },
        { icon: <IconTrendingUp size={20} />, title: pick(lang, { ar: 'إحصاءات شخصية', en: 'Personal stats' }), desc: pick(lang, { ar: 'أداؤك عبر الزمن: أعداد الحضور، أوقات الانتظار، ونسب عدم الحضور.', en: 'Your performance over time: volumes, wait times, and no-show rates.' }) },
      ],
    },
    {
      id: 'hospitals',
      eyebrow: isAr ? 'للمستشفيات' : 'For Hospitals',
      title: pick(lang, { ar: 'مركز قيادة يشغّل المستشفى كله', en: 'A command center for the whole hospital' }),
      desc: pick(lang, {
        ar: 'قرارات مبنية على بيانات لحظية: اختناقات قبل أن تتفاقم، توقعات ذكية للحمل، وتوصيات جاهزة للتنفيذ.',
        en: 'Decisions on live data: bottlenecks caught before they cascade, ML load forecasts, and recommendations ready to act on.',
      }),
      features: [
        { icon: <IconActivity size={20} />, title: pick(lang, { ar: 'كشف الاختناقات', en: 'Bottleneck detection' }), desc: pick(lang, { ar: 'حدد الأقسام المزدحمة لحظياً مع سياق السبب.', en: 'Spot congested departments in real time, with context for why.' }) },
        { icon: <IconTrendingUp size={20} />, title: pick(lang, { ar: 'توقعات الحمل', en: 'Load forecasting' }), desc: pick(lang, { ar: 'نماذج تعلم آلي تتوقع ضغط الأيام والأسابيع القادمة.', en: 'ML models forecast the pressure of coming days and weeks.' }) },
        { icon: <IconCheckCircle size={20} />, title: pick(lang, { ar: 'توصيات تنفيذية', en: 'Actionable recommendations' }), desc: pick(lang, { ar: 'اقتراحات محددة قابلة للمراجعة والاعتماد من مديري الأقسام.', en: 'Specific suggestions department managers can review and approve.' }) },
        { icon: <IconUserCheck size={20} />, title: pick(lang, { ar: 'حوكمة وصلاحيات', en: 'Governance & RBAC' }), desc: pick(lang, { ar: 'أدوار دقيقة، مستشفيات متعددة، وسجل تدقيق لكل عملية.', en: 'Granular roles, multi-hospital support, and an audit trail for every action.' }) },
      ],
    },
  ];

  return (
    <PublicLayout>
      <PageHero
        eyebrow={isAr ? 'الحلول' : 'Solutions'}
        title={pick(lang, { ar: 'حل واحد يخدم كل إنسان في رحلة الرعاية', en: 'One solution for everyone in the care journey' })}
        subtitle={pick(lang, {
          ar: 'من المريض إلى الطبيب إلى قيادة المستشفى — كل دور يحصل على تجربة مصممة له تحديداً، لكن الجميع يعمل على نفس المنظومة.',
          en: 'From patients to doctors to hospital leadership — every role gets an experience designed for them, while everyone works on the same system.',
        })}
        primary={{ label: pick(lang, { ar: 'ابدأ الآن', en: 'Get Started' }), to: '/register' }}
        secondary={{ label: pick(lang, { ar: 'تواصل معنا', en: 'Talk to Us' }), to: '/contact' }}
      />

      {solutions.map((s, i) => (
        <PageSection key={s.id} className={i % 2 === 1 ? '' : ''}>
          <div className="mb-10 text-center">
            <p className="text-[11px] font-bold uppercase tracking-[0.18em] text-teal-600 dark:text-teal-400">{s.eyebrow}</p>
            <h2 className="mt-2 text-2xl font-black tracking-tight text-slate-900 dark:text-white sm:text-3xl">{s.title}</h2>
            <p className="mx-auto mt-3 max-w-2xl text-sm leading-relaxed text-slate-600 dark:text-slate-300">{s.desc}</p>
          </div>
          <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
            {s.features.map((f) => (
              <FeatureCard key={f.title} icon={f.icon} title={f.title} description={f.desc} />
            ))}
          </div>
        </PageSection>
      ))}

      <PageSection>
        <SectionHeading
          eyebrow={isAr ? 'الفكرة الجوهرية' : 'The core idea'}
          title={pick(lang, { ar: 'منظومة واحدة، لا أجزاء متفتتة', en: 'One system, not scattered pieces' })}
          description={pick(lang, {
            ar: 'عندما يحجز المريض، يظهر فوراً لدى الاستقبال والطبيب والطابور. كل تحديث ينتقل لحظياً لكل من يحتاجه — بدون إدخال مزدوج أو مكالمات تنسيق.',
            en: 'The moment a patient books, reception, the doctor, and the queue all see it. Every update propagates instantly to whoever needs it — no double entry, no coordination calls.',
          })}
        />
      </PageSection>

      <CtaBand
        title={pick(lang, { ar: 'جرّب PulseOps من زاوية دورك', en: 'Experience PulseOps from your role’s seat' })}
        description={pick(lang, {
          ar: 'حسابات تجريبية لكل دور: مريض، طبيب، استقبال، ومدير مستشفى.',
          en: 'Demo accounts for every role: patient, doctor, reception, and hospital manager.',
        })}
      />
    </PublicLayout>
  );
}
