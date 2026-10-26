import { PublicLayout } from '@/components/public/PublicLayout';
import { PageHero, PageSection, SectionHeading, FeatureCard, CtaBand, pick } from '@/components/public/sections';
import { useLang } from '@/i18n';
import { IconAward, IconHeartPulse, IconLeaf, IconPulse, IconShield, IconUsers } from '@/components/ui/icons';

export default function AboutPage() {
  const { lang } = useLang();
  const isAr = lang === 'ar';

  const values = [
    {
      icon: <IconHeartPulse size={22} />,
      title: pick(lang, { ar: 'المريض أولاً', en: 'Patients first' }),
      desc: pick(lang, { ar: 'كل قرار تصميمي يبدأ من سؤال واحد: هل هذا يخفف قلق المريض؟', en: 'Every design decision starts with one question: does this reduce patient anxiety?' }),
    },
    {
      icon: <IconPulse size={22} />,
      title: pick(lang, { ar: 'لحظية بلا استثناء', en: 'Realtime, no exceptions' }),
      desc: pick(lang, { ar: 'المعلومات المتأخرة في المستشفى تعني قرارات خاطئة — لذلك كل شيء يتحدث لحظياً.', en: 'Stale information in a hospital means bad decisions — so everything updates live.' }),
    },
    {
      icon: <IconUsers size={22} />,
      title: pick(lang, { ar: 'كل دور يهم', en: 'Every role matters' }),
      desc: pick(lang, { ar: 'من الاستقبال إلى النظام — نصمم لكل إنسان يستخدم المنظومة، لا للإدارة فقط.', en: 'From reception to system admin — we design for every person in the system, not just leadership.' }),
    },
    {
      icon: <IconShield size={22} />,
      title: pick(lang, { ar: 'أمان بلا تنازلات', en: 'Uncompromising safety' }),
      desc: pick(lang, { ar: 'صلاحيات دقيقة، تدقيق شامل، وذكاء اصطناعي بحدود صارمة.', en: 'Granular permissions, comprehensive auditing, and AI with strict guardrails.' }),
    },
    {
      icon: <IconLeaf size={22} />,
      title: pick(lang, { ar: 'بساطة فوق التعقيد', en: 'Simplicity over complexity' }),
      desc: pick(lang, { ar: 'الأنظمة الطبية معقدة بطبيعتها؛ واجهتنا لا يجب أن تكون كذلك.', en: 'Medical operations are inherently complex; our interface does not have to be.' }),
    },
    {
      icon: <IconAward size={22} />,
      title: pick(lang, { ar: 'جودة بمعايير 2026', en: '2026-grade quality' }),
      desc: pick(lang, { ar: 'منتج يبدو مصمماً بعناية من أصغر شاشة هاتف إلى مركز قيادة المستشفى.', en: 'A product that feels crafted from the smallest phone to the hospital command center.' }),
    },
  ];

  return (
    <PublicLayout>
      <PageHero
        eyebrow={isAr ? 'من نحن' : 'About'}
        title={pick(lang, { ar: 'نبني نظام التشغيل الذي تستحقه المستشفيات', en: 'We are building the operating system hospitals deserve' })}
        subtitle={pick(lang, {
          ar: 'PulseOps وُلد من ملاحظة بسيطة: المستشفيات تشغّل حياة الناس، لكن أنظمتها تشغّلها ببطء. قررنا تغيير ذلك.',
          en: 'PulseOps started from a simple observation: hospitals run people’s lives, yet their systems run slowly. We decided to change that.',
        })}
      />

      <PageSection>
        <div className="glass-03 mx-auto max-w-3xl rounded-[2rem] p-8 text-center sm:p-12">
          <p className="text-base font-semibold leading-relaxed text-slate-700 dark:text-slate-200 sm:text-lg">
            {pick(lang, {
              ar: '«هدفنا أن يستيقظ مريض وهو يعرف تماماً متى يتحرك، ويصل دون قلق، ويُستقبل بلا طابور عمياء — وأن يجد كل موظف في المستشفى معلومات صحيحة لحظة يحتاجها.»',
              en: '“Our goal: a patient who wakes up knowing exactly when to leave, arrives without anxiety, and is received without a blind queue — and a hospital staff member who finds the right information the moment they need it.”',
            })}
          </p>
          <p className="mt-4 text-xs font-bold uppercase tracking-[0.16em] text-teal-600 dark:text-teal-400">
            {isAr ? 'فريق PulseOps' : 'The PulseOps Team'}
          </p>
        </div>
      </PageSection>

      <PageSection>
        <SectionHeading
          eyebrow={isAr ? 'قيمنا' : 'Values'}
          title={pick(lang, { ar: 'ما نؤمن به', en: 'What we believe' })}
        />
        <div className="mt-10 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {values.map((v) => (
            <FeatureCard key={v.title} icon={v.icon} title={v.title} description={v.desc} />
          ))}
        </div>
      </PageSection>

      <PageSection>
        <SectionHeading
          eyebrow={isAr ? 'نهجنا' : 'Approach'}
          title={pick(lang, { ar: 'ذكاء اصطناعي في مكانه الصحيح', en: 'AI in exactly the right places' })}
          description={pick(lang, {
            ar: 'لا نؤمن بـ«ذكاء اصطناعي في كل مكان». نؤمن به حيث يوفر وقتاً حقيقياً: الحجز عبر المحادثة، توقع الضغط، والإجابة من سياسات المستشفى — مع بقاء القرار الطبي للبشر دائماً.',
            en: 'We don’t believe in “AI everywhere.” We believe in it where it saves real time: conversational booking, load forecasting, and answering from hospital policy — while medical judgment always stays human.',
          })}
        />
      </PageSection>

      <CtaBand
        title={pick(lang, { ar: 'انضم إلينا في هذه الرحلة', en: 'Join us on this journey' })}
        description={pick(lang, {
          ar: 'سواء كنت مستشفى تبحث عن التطوير أو موهبة تريد بناء المستقبل — يسعدنا تواصلك.',
          en: 'Whether you are a hospital ready to modernize or talent who wants to build the future — we would love to hear from you.',
        })}
      />
    </PublicLayout>
  );
}
