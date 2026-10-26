import { PublicLayout } from '@/components/public/PublicLayout';
import { PageHero, PageSection, SectionHeading, FeatureCard, StatBand, CtaBand, pick } from '@/components/public/sections';
import { useLang } from '@/i18n';
import {
  IconCalendarPlus,
  IconCheckCircle,
  IconCpuChip,
  IconHeartPulse,
  IconList,
  IconMessageSquare,
  IconSearch,
  IconShield,
} from '@/components/ui/icons';

export default function AiPage() {
  const { lang } = useLang();
  const isAr = lang === 'ar';

  const capabilities = [
    {
      icon: <IconMessageSquare size={22} />,
      title: pick(lang, { ar: 'فهم لغة المستخدم الحقيقية', en: 'Understands your real language' }),
      desc: pick(lang, {
        ar: 'اكتب بالعربية فيجب بالعربية، واكتب بالإنجليزية فيجب بالإنجليزية — حتى لو كانت واجهة النظام بلغة أخرى.',
        en: 'Write in Arabic, get Arabic. Write in English, get English — even if the interface language differs.',
      }),
    },
    {
      icon: <IconCalendarPlus size={22} />,
      title: pick(lang, { ar: 'حجز بموافقة صريحة', en: 'Booking with explicit consent' }),
      desc: pick(lang, {
        ar: 'المساعد يقترح المواعيد ويعرضها كبطاقات، ولا ينفذ أي حجز إلا بعد ضغطك على تأكيد.',
        en: 'The assistant proposes slots as cards, and never books until you tap Confirm.',
      }),
    },
    {
      icon: <IconList size={22} />,
      title: pick(lang, { ar: 'معرفة لحظية بالطابور', en: 'Live operational awareness' }),
      desc: pick(lang, {
        ar: 'يقرأ حالة الطوابير والمواعيد وسياق الصفحة الحالية، فتفهم كلمة «هذا القسم» بدون شرح.',
        en: 'It reads queues, appointments, and your current page — so “this department” needs no explanation.',
      }),
    },
    {
      icon: <IconShield size={22} />,
      title: pick(lang, { ar: 'أمان طبي صارم', en: 'Strict medical safety' }),
      desc: pick(lang, {
        ar: 'لا تشخيص ولا وصفة دواء. عند الأعراض الخطيرة يوجهك فوراً للطوارئ بلغتك.',
        en: 'No diagnoses, no prescriptions. For urgent symptoms it directs you to emergency care immediately, in your language.',
      }),
    },
    {
      icon: <IconSearch size={22} />,
      title: pick(lang, { ar: 'إجابات من سياسات المستشفى', en: 'Answers from hospital policy' }),
      desc: pick(lang, {
        ar: 'يستند لوثائق مستشفاك الرسمية ويذكر المرجع — ولا يخترع سياسات غير موجودة.',
        en: 'Grounded in your hospital’s official documents with citations — it never invents policies.',
      }),
    },
    {
      icon: <IconCpuChip size={22} />,
      title: pick(lang, { ar: 'سرعة مدروسة', en: 'Engineered for speed' }),
      desc: pick(lang, {
        ar: 'إجابات متدفقة لحظياً مع مؤشر تفكير نابض — لا شاشات تحميل صامتة.',
        en: 'Streaming responses with a pulsing thinking indicator — never a silent loading screen.',
      }),
    },
  ];

  return (
    <PublicLayout>
      <PageHero
        eyebrow={isAr ? 'الذكاء الاصطناعي' : 'AI'}
        title={pick(lang, { ar: 'مساعد ذكي يفهم مستشفى... ويفهمك', en: 'An assistant that knows the hospital — and you' })}
        subtitle={pick(lang, {
          ar: 'مساعد PulseOps الذكي مبني داخل المنظومة لا ملاصق لها: يفهم دورك، يرى بياناتك المسموحة، ويتحدث لغتك.',
          en: 'The PulseOps assistant is built into the platform, not bolted on: it understands your role, sees only permitted data, and speaks your language.',
        })}
        primary={{ label: pick(lang, { ar: 'جرّب المساعد', en: 'Try the Assistant' }), to: '/login' }}
        secondary={{ label: pick(lang, { ar: 'شاهد المزايا', en: 'See Features' }), to: '/features' }}
      >
        {/* Chat preview mock */}
        <div className="relative mx-auto mt-12 max-w-2xl">
          <div className="glass-04 rounded-[2rem] p-5 sm:p-7" dir="rtl">
            <div className="flex items-center gap-3 border-b border-slate-200/60 pb-4 dark:border-white/10">
              <span className="flex h-10 w-10 items-center justify-center rounded-2xl bg-gradient-to-br from-teal-500 to-cyan-500 text-white shadow-glow">
                <IconHeartPulse size={20} />
              </span>
              <div>
                <p className="text-sm font-black text-slate-900 dark:text-white">{isAr ? 'مساعد PulseOps' : 'PulseOps Assistant'}</p>
                <p className="flex items-center gap-1 text-[10px] font-semibold text-emerald-600 dark:text-emerald-400">
                  <span className="beacon-dot text-emerald-500" />
                  {isAr ? 'متصل الآن' : 'Online'}
                </p>
              </div>
            </div>
            <div className="space-y-3 pt-4 text-xs leading-relaxed" dir="auto">
              <div className="ms-auto w-fit max-w-[85%] rounded-2xl rounded-se-sm bg-gradient-to-r from-teal-500 to-cyan-500 px-4 py-2.5 font-semibold text-white">
                {isAr ? 'عايز احجز دكتور جلدية بكرة' : 'I want to book a dermatologist tomorrow'}
              </div>
              <div className="w-fit max-w-[85%] rounded-2xl rounded-ss-sm border border-slate-200/70 bg-white/80 px-4 py-2.5 text-slate-700 dark:border-white/10 dark:bg-white/5 dark:text-slate-200">
                {isAr ? 'أكيد! لقيت 3 مواعيد متاحة مع أطباء الجلدية بكرة.' : 'Sure — I found 3 available dermatology slots tomorrow.'}
              </div>
              <div className="flex flex-wrap gap-2">
                {['5:00 PM', '5:30 PM', '6:00 PM'].map((t) => (
                  <span key={t} className="rounded-full border border-teal-500/30 bg-teal-500/10 px-4 py-1.5 text-[11px] font-bold text-teal-700 dark:text-teal-300" dir="ltr">
                    {t}
                  </span>
                ))}
              </div>
            </div>
          </div>
        </div>
      </PageHero>

      <StatBand
        stats={[
          { value: 'AR/EN', label: pick(lang, { ar: 'كشف تلقائي للغة', en: 'Automatic language detection' }) },
          { value: '0', label: pick(lang, { ar: 'حجوزات بدون تأكيد', en: 'Bookings without consent' }) },
          { value: '100%', label: pick(lang, { ar: 'إجابات موثقة بالمصدر', en: 'Policy answers cited' }) },
          { value: '24/7', label: pick(lang, { ar: 'متاح لكل الأدوار', en: 'Available to every role' }) },
        ]}
      />

      <PageSection>
        <SectionHeading
          eyebrow={isAr ? 'القدرات' : 'Capabilities'}
          title={pick(lang, { ar: 'ذكاء اصطناعي بضوابط مؤسسية', en: 'AI with enterprise guardrails' })}
          description={pick(lang, {
            ar: 'مبني على نماذج Gemini عبر واجهة خلفية آمنة — مفتاح API لا يلمس المتصفح أبداً.',
            en: 'Powered by Gemini behind a secure backend — the API key never touches the browser.',
          })}
        />
        <div className="mt-10 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {capabilities.map((c) => (
            <FeatureCard key={c.title} icon={c.icon} title={c.title} description={c.desc} />
          ))}
        </div>
      </PageSection>

      <PageSection>
        <div className="glass-03 grid gap-8 rounded-[2rem] p-8 sm:p-12 lg:grid-cols-2">
          <div>
            <SectionHeading
              eyebrow={isAr ? 'قاعدة ذهبية' : 'Golden rule'}
              title={pick(lang, { ar: 'لغة واحدة متسقة في كل إجابة', en: 'One language, consistently, every time' })}
            />
            <p className="mt-4 text-sm leading-relaxed text-slate-600 dark:text-slate-300">
              {pick(lang, {
                ar: 'لا خلط بين العربية والإنجليزية داخل الإجابة نفسها. التنبيهات الطارئة والتحذيرات والأخطاء كلها تتبع نفس قاعدة اللغة — لأن الوضوح في الرعاية الصحية ليس رفاهية.',
                en: 'No mixing Arabic and English inside a single answer. Emergency alerts, warnings, and errors all follow the same language rule — because clarity in healthcare is not optional.',
              })}
            </p>
          </div>
          <div className="space-y-3">
            <div className="rounded-2xl border border-red-500/25 bg-red-500/5 p-4" dir="rtl">
              <p className="text-xs font-bold text-red-600 dark:text-red-400">{isAr ? 'عربي:' : 'Arabic:'}</p>
              <p className="mt-1 text-xs leading-relaxed text-slate-700 dark:text-slate-200" dir="rtl">
                {isAr
                  ? '«الأعراض التي وصفتها قد تحتاج إلى تقييم طبي عاجل. يُرجى التوجه إلى قسم الطوارئ فورًا.»'
                  : '«الأعراض التي وصفتها قد تحتاج إلى تقييم طبي عاجل. يُرجى التوجه إلى قسم الطوارئ فورًا.»'}
              </p>
            </div>
            <div className="rounded-2xl border border-teal-500/25 bg-teal-500/5 p-4" dir="ltr">
              <p className="text-xs font-bold text-teal-600 dark:text-teal-400">{isAr ? 'إنجليزي:' : 'English:'}</p>
              <p className="mt-1 text-xs leading-relaxed text-slate-700 dark:text-slate-200" dir="ltr">
                {isAr
                  ? '“The symptoms you described may require urgent medical evaluation. Please seek emergency care immediately.”'
                  : '“The symptoms you described may require urgent medical evaluation. Please seek emergency care immediately.”'}
              </p>
            </div>
            <p className="flex items-center gap-1.5 text-[11px] font-semibold text-slate-400 dark:text-slate-500">
              <IconCheckCircle size={13} className="text-emerald-500" />
              {pick(lang, { ar: 'كشف تلقائي لكل رسالة — دون الحاجة لتغيير لغة الواجهة', en: 'Detected per message — no interface switching needed' })}
            </p>
          </div>
        </div>
      </PageSection>

      <CtaBand
        title={pick(lang, { ar: 'اسأل المساعد بنفسك', en: 'Ask the assistant yourself' })}
        description={pick(lang, {
          ar: 'سجّل بحساب المريض التجريبي وجرب الحجز عبر المحادثة خلال دقيقتين.',
          en: 'Sign in with the demo patient account and try conversational booking in two minutes.',
        })}
      />
    </PublicLayout>
  );
}
