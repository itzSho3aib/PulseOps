import { PublicLayout } from '@/components/public/PublicLayout';
import { PageHero, PageSection, pick } from '@/components/public/sections';
import { useLang } from '@/i18n';

const SECTIONS = [
  {
    h: { ar: 'قبول الشروط', en: 'Acceptance of terms' },
    p: {
      ar: 'باستخدامك منصة PulseOps (الموقع والتطبيقات وواجهات البرمجة) فإنك توافق على هذه الشروط. إذا كنت تستخدم المنصة بالنيابة عن مستشفى أو جهة، فأنت تؤكد أنك مخول بالموافقة نيابة عنها.',
      en: 'By using PulseOps (the website, applications, and APIs) you agree to these terms. If you use the platform on behalf of a hospital or organization, you confirm you are authorized to accept on its behalf.',
    },
  },
  {
    h: { ar: 'طبيعة الخدمة', en: 'Nature of the service' },
    p: {
      ar: 'PulseOps منصة تشغيلية لإدارة المستشفيات: مواعيد، طوابير، إشعارات، تحليلات، ومساعد ذكي إداري. المنصة لا تقدم استشارات أو تشخيصات طبية، ولا تغني عن الحكم المهني للطاقم الطبي. عند الأعراض الطارئة اتصل بخدمات الطوارئ مباشرة.',
      en: 'PulseOps is an operations platform for hospitals: scheduling, queues, notifications, analytics, and an administrative AI assistant. The platform does not provide medical advice or diagnoses and never replaces the professional judgment of medical staff. For emergencies, contact emergency services directly.',
    },
  },
  {
    h: { ar: 'الحسابات والمسؤولية', en: 'Accounts & responsibility' },
    p: {
      ar: 'أنت مسؤول عن سرية بيانات دخولك وعن الأنشطة التي تتم عبر حسابك. يجب أن تكون المعلومات التي تقدمها صحيحة ومحدثة، وألا تستخدم المنصة لأي غرض غير قانوني أو ضار.',
      en: 'You are responsible for the confidentiality of your credentials and for activity under your account. Information you provide must be accurate and current, and you may not use the platform for any unlawful or harmful purpose.',
    },
  },
  {
    h: { ar: 'الاستخدام المقبول', en: 'Acceptable use' },
    p: {
      ar: 'يُحظر محاولة الوصول غير المصرح به لأي نظام أو بيانات، أو إجراء هندسة عكسية، أو إرباك الخدمة، أو استخدام المساعد الذكي لمحاولة الحصول على نصيحة طبية تتجاوز حدوده التصميمية.',
      en: 'You may not attempt unauthorized access to any system or data, reverse-engineer the service, disrupt its operation, or use the AI assistant to seek medical advice beyond its designed limits.',
    },
  },
  {
    h: { ar: 'تأكيد الإجراءات الحساسة', en: 'Confirmation of sensitive actions' },
    p: {
      ar: 'الإجراءات المؤثرة مثل الحجز أو الإلغاء أو إعادة الجدولة تتطلب تأكيدك الصريح في الواجهة. المسؤولية عن الإجراءات التي تؤكدها تقع عليك أو على الجهة التي تمثلها.',
      en: 'Impactful actions such as booking, cancellation, or rescheduling require your explicit confirmation in the interface. Responsibility for actions you confirm lies with you or the organization you represent.',
    },
  },
  {
    h: { ar: 'الملكية الفكرية', en: 'Intellectual property' },
    p: {
      ar: 'جميع حقوق المنصة وتصميمها وشعارها تنتمي إلى PulseOps. بيانات مستشفاك ومرضاه تبقى ملكاً للمستشفى — نستخدمها فقط لتشغيل الخدمة.',
      en: 'All platform rights, design, and branding belong to PulseOps. Your hospital’s data and patients remain the hospital’s property — we use them only to operate the service.',
    },
  },
  {
    h: { ar: 'حدود المسؤولية', en: 'Limitation of liability' },
    p: {
      ar: 'تُقدم الخدمة «كما هي» وبجهد تقني معقول لضمان جودتها و استمراريتها، لكننا لا نضمن خلوها من انقطاعات عرضية. لا تتحمل PulseOps مسؤولية أي أضرار غير مباشرة ناتجة عن استخدام المنصة.',
      en: 'The service is provided “as is” with reasonable technical effort to ensure quality and continuity, but we do not guarantee freedom from occasional interruptions. PulseOps is not liable for indirect damages arising from use of the platform.',
    },
  },
  {
    h: { ar: 'تعديل الشروط', en: 'Changes to terms' },
    p: {
      ar: 'قد نحدّث هذه الشروط، وسنبلغ بأي تغييرات جوهرية عبر المنصة. استمرارك في الاستخدام بعد النشر يعني موافقتك على النسخة المحدثة.',
      en: 'We may update these terms and will announce material changes in the platform. Continued use after publication constitutes acceptance of the updated version.',
    },
  },
];

export default function TermsPage() {
  const { lang } = useLang();
  const isAr = lang === 'ar';
  return (
    <PublicLayout>
      <PageHero
        eyebrow={isAr ? 'قانوني' : 'Legal'}
        title={pick(lang, { ar: 'شروط الاستخدام', en: 'Terms of Service' })}
        subtitle={pick(lang, {
          ar: 'قواعد استخدام منصة PulseOps — مكتوبة بوضوح، بدون لغز قانوني.',
          en: 'The rules for using PulseOps — written plainly, no legal maze.',
        })}
      />
      <PageSection className="max-w-3xl">
        <div className="space-y-8">
          {SECTIONS.map((s, i) => (
            <div key={i}>
              <h2 className="text-base font-black text-slate-900 dark:text-white">
                <span className="me-2 text-teal-500">{String(i + 1).padStart(2, '0')}</span>
                {s.h[isAr ? 'ar' : 'en']}
              </h2>
              <p className="mt-2 text-sm leading-relaxed text-slate-600 dark:text-slate-300">{s.p[isAr ? 'ar' : 'en']}</p>
            </div>
          ))}
        </div>
        <p className="mt-10 border-t border-slate-200/70 pt-6 text-[11px] text-slate-400 dark:border-white/5 dark:text-slate-500">
          {pick(lang, { ar: 'آخر تحديث: أكتوبر 2026', en: 'Last updated: October 2026' })}
        </p>
      </PageSection>
    </PublicLayout>
  );
}
