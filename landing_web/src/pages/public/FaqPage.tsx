import { PublicLayout } from '@/components/public/PublicLayout';
import { PageHero, PageSection, CtaBand, pick } from '@/components/public/sections';
import { useLang } from '@/i18n';
import { Link } from 'react-router-dom';
import { IconChevronDown } from '@/components/ui/icons';
import { cn } from '@/lib/utils';

const FAQS = [
  {
    q: { ar: 'ما هو PulseOps؟', en: 'What is PulseOps?' },
    a: {
      ar: 'PulseOps منظومة تشغيل ذكية للمستشفيات تجمع حجز المواعيد وإدارة الطوابير والتنبيهات اللحظية والتحليلات والمساعد الذكي في منصة واحدة — بتجربة مخصصة لكل دور: مريض، طبيب، استقبال، تمريض، إدارة قسم، إدارة مستشفى، وإدارة النظام.',
      en: 'PulseOps is an AI-native hospital operations platform that unifies appointment scheduling, live queue management, realtime notifications, analytics, and an AI assistant in one system — with a tailored experience for every role: patient, doctor, reception, nursing, department manager, hospital admin, and system admin.',
    },
  },
  {
    q: { ar: 'هل يدعم النظام اللغة العربية بالكامل؟', en: 'Does the platform fully support Arabic?' },
    a: {
      ar: 'نعم. الواجهة تدعم العربية والإنجليزية مع اتجاه حقيقي من اليمين لليسار (RTL) يتحول لحظياً بدون إعادة تحميل — بما في ذلك الجداول والنماذج والمخططات والمساعد الذكي. كما يكشف المساعد لغة رسالتك تلقائياً ويجيب بها.',
      en: 'Yes. The interface supports Arabic and English with true RTL layout that switches instantly without a reload — including tables, forms, charts, and the AI assistant. The assistant also auto-detects your message language and replies in it.',
    },
  },
  {
    q: { ar: 'كيف يعمل المساعد الذكي مع الحجز؟', en: 'How does the AI assistant handle booking?' },
    a: {
      ar: 'المساعد يقترح المواعيد المتاحة كبطاقات واضحة، ولا ينفذ أي حجز أو إلغاء إلا بعد ضغطك على زر «تأكيد» — فلن يحدث حجز بدون موافقتك الصريحة أبداً.',
      en: 'The assistant proposes available slots as clear cards and never executes a booking or cancellation until you tap Confirm — nothing happens without your explicit consent.',
    },
  },
  {
    q: { ar: 'هل بيانات المستشفى آمنة؟', en: 'Is hospital data secure?' },
    a: {
      ar: 'كل مسار محمي بصلاحيات دقيقة لكل دور ومستشفى، وجميع العمليات الحساسة مسجلة في سجل تدقيق. مفتاح نموذج الذكاء الاصطناعي يبقى في الخادم ولا يصل للمتصفح أبداً.',
      en: 'Every route is protected by granular role and hospital-scoped permissions, and all sensitive actions are recorded in an audit trail. The AI model key stays on the server and never reaches the browser.',
    },
  },
  {
    q: { ar: 'هل يمكن للمساعد التشخيص أو وصف الأدوية؟', en: 'Can the assistant diagnose or prescribe?' },
    a: {
      ar: 'لا — بشكل قاطع. المساعد يوجهك للقسم المناسب ويجيب عن أسئلة الخدمات والسياسات فقط، وعند أعراض خطيرة يطلب منك التوجه للطوارئ فوراً بلغتك.',
      en: 'No — strictly. The assistant guides you to the right department and answers service and policy questions only, and for urgent symptoms it tells you to seek emergency care immediately, in your language.',
    },
  },
  {
    q: { ar: 'هل يعمل النظام على الهاتف؟', en: 'Does it work on mobile?' },
    a: {
      ar: 'المنصة مصممة للهاتف أولاً: تنقل سفلي مخصص لكل دور، نماذج تتحول لبطاقات سفلية قابلة للسحب، وجداول تتحول لبطاقات لمسية — تجربة أصلية على الشاشات من 360 بكسل حتى الشاشات العريضة.',
      en: 'The platform is designed mobile-first: a role-specific bottom dock, forms that become draggable bottom sheets, and tables that become touch cards — a native feel from 360px phones to ultra-wide displays.',
    },
  },
  {
    q: { ar: 'كيف أبدأ التجربة؟', en: 'How do I get started?' },
    a: {
      ar: 'أنشئ حساباً مجانياً من صفحة التسجيل خلال أقل من دقيقة. للحسابات التجريبية لكل دور (مريض، طبيب، استقبال، مدير) تواصل معنا أو استخدم أزرار الأدوار في صفحة تسجيل الدخول.',
      en: 'Create a free account from the registration page in under a minute. For per-role demo accounts (patient, doctor, reception, manager), contact us or use the role tabs on the sign-in page.',
    },
  },
  {
    q: { ar: 'هل يمكن ربط النظام بأنظمتنا الحالية؟', en: 'Can it integrate with our existing systems?' },
    a: {
      ar: 'نعم. المنصة توفر مصادر أحداث لحظية جاهزة للربط مع أدوات الأتمتة مثل n8n، بالإضافة إلى واجهات API كاملة لكل العمليات.',
      en: 'Yes. The platform exposes realtime event sources ready to wire into automation tools like n8n, plus complete APIs for every operation.',
    },
  },
];

export default function FaqPage() {
  const { lang } = useLang();
  const isAr = lang === 'ar';

  return (
    <PublicLayout>
      <PageHero
        eyebrow={isAr ? 'الأسئلة الشائعة' : 'FAQ'}
        title={pick(lang, { ar: 'إجابات عن أكثر ما يسأل عنه', en: 'Answers to what people ask most' })}
        subtitle={pick(lang, {
          ar: 'لم تجد إجابتك؟ فريق الدعم متاح عبر صفحة التواصل.',
          en: "Didn't find your answer? Our team is one message away on the contact page.",
        })}
      />

      <PageSection className="max-w-3xl">
        <div className="space-y-3">
          {FAQS.map((f, i) => (
            <details
              key={i}
              className="glass-02 group rounded-2xl [&_summary::-webkit-details-marker]:hidden"
              open={i === 0}
            >
              <summary className="flex min-h-14 cursor-pointer list-none items-center justify-between gap-3 px-5 py-4 text-sm font-bold text-slate-900 dark:text-white">
                {f.q[isAr ? 'ar' : 'en']}
                <IconChevronDown
                  size={17}
                  className={cn(
                    'shrink-0 text-teal-600 transition-transform duration-200 group-open:rotate-180 dark:text-teal-400',
                  )}
                />
              </summary>
              <p className="px-5 pb-5 text-xs leading-relaxed text-slate-600 dark:text-slate-300 sm:text-sm">
                {f.a[isAr ? 'ar' : 'en']}
              </p>
            </details>
          ))}
        </div>

        <div className="mt-10 text-center">
          <p className="text-sm text-slate-500 dark:text-slate-400">
            {isAr ? 'عندك سؤال آخر؟' : 'Still have questions?'}{' '}
            <Link to="/help" className="font-bold text-teal-600 hover:text-teal-700 dark:text-teal-400 dark:hover:text-teal-300">
              {isAr ? 'زر مركز الدعم' : 'Visit the Help Center'}
            </Link>
          </p>
        </div>
      </PageSection>

      <CtaBand
        title={pick(lang, { ar: 'جاهز للبدء؟', en: 'Ready to get started?' })}
        description={pick(lang, {
          ar: 'أنشئ حسابك الآن واستكشف المنصة خلال دقائق.',
          en: 'Create your account now and explore the platform in minutes.',
        })}
      />
    </PublicLayout>
  );
}
