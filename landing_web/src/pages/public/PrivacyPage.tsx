import { PublicLayout } from '@/components/public/PublicLayout';
import { PageHero, PageSection, pick } from '@/components/public/sections';
import { useLang } from '@/i18n';

const SECTIONS = [
  {
    h: { ar: 'البيانات التي نجمعها', en: 'Data we collect' },
    p: {
      ar: 'نجمع البيانات التي تقدمها عند إنشاء حسابك (الاسم، البريد الإلكتروني، الهاتف، تاريخ الميلاد) وبيانات التشغيل اللازمة لتقديم الخدمة (المواعيد، سجلات الطابور، الإشعارات). لا نجمع بيانات طبية حساسة خارج ما تحتاجه إدارة موعدك، ولا نستخدم بياناتك لتدريب نماذج ذكاء اصطناعي عامة.',
      en: 'We collect the information you provide when creating your account (name, email, phone, date of birth) and the operational data required to deliver the service (appointments, queue records, notifications). We do not collect sensitive medical data beyond what your appointment requires, and we never use your data to train general AI models.',
    },
  },
  {
    h: { ar: 'كيف نستخدم بياناتك', en: 'How we use your data' },
    p: {
      ar: 'نستخدم بياناتك حصراً لتشغيل الخدمة: إدارة مواعيدك، إشعارك بحالة طابورك، تذكيرك بمواعيدك، وتحسين جودة الخدمة. المساعد الذكي يعالج رسائلك للإجابة عنها فقط، ولا تُستخدم محادثاتك لأي غرض تسويقي.',
      en: 'Your data is used solely to operate the service: managing your appointments, notifying you of your queue status, sending reminders, and improving service quality. The AI assistant processes your messages only to answer them; your conversations are never used for marketing.',
    },
  },
  {
    h: { ar: 'من يمكنه الوصول لبياناتك', en: 'Who can access your data' },
    p: {
      ar: 'بياناتك مرئية فقط للموظفين المصرح لهم في المستشفى الذي تتلقى الخدمة منه، ووفقاً لأدوارهم: موظف الاستقبال يرى ما يحتاجه لاستقبالك، والطبيب يرى مواعيده، وإدارة المستشفى ترى بيانات تشغيلية مجمعة. بيانات مستشفى لا تظهر لموظفي مستشفى آخر.',
      en: 'Your data is visible only to authorized staff at the hospital where you receive care, scoped by their role: reception sees what check-in requires, doctors see their own schedules, and hospital leadership sees aggregated operational data. One hospital’s data is never visible to another hospital’s staff.',
    },
  },
  {
    h: { ar: 'أمان المعلومات', en: 'Information security' },
    p: {
      ar: 'نحمي بياناتك بنقل مشفر، وجلسات دخول آمنة برموز وصول قصيرة العمر، وصلاحيات دقيقة لكل عملية، وسجل تدقيق شامل يوثق كل وصول للبيانات الحساسة.',
      en: 'We protect your data with encrypted transport, secure sessions using short-lived access tokens, granular per-action permissions, and a comprehensive audit trail documenting every access to sensitive data.',
    },
  },
  {
    h: { ar: 'حقوقك', en: 'Your rights' },
    p: {
      ar: 'يحق لك طلب الوصول إلى بياناتك أو تصحيحها أو حذف حسابك. تواصل مع مستشفى الخدمة أو معنا مباشرة عبر صفحة التواصل وسنستجيب خلال المدة القانونية.',
      en: 'You may request access to your data, correction of it, or deletion of your account. Contact your care provider or reach us directly through the contact page, and we will respond within the legally required period.',
    },
  },
  {
    h: { ar: 'ملفات تعريف الارتباط', en: 'Cookies' },
    p: {
      ar: 'نستخدم التخزين المحلي في متصفحك لحفظ تفضيلاتك (اللغة، الوضع الداكن/الفاتح) فقط — لا نستخدم ملفات تتبع إعلانية.',
      en: 'We use your browser’s local storage solely to save your preferences (language, theme) — no advertising trackers.',
    },
  },
  {
    h: { ar: 'تحديثات هذه السياسة', en: 'Changes to this policy' },
    p: {
      ar: 'قد نحدّث هذه السياسة مع تطور المنصة، وسنبلغ بأي تغييرات جوهرية عبر المنصة قبل سريانها.',
      en: 'We may update this policy as the platform evolves and will announce material changes in the platform before they take effect.',
    },
  },
];

export default function PrivacyPage() {
  const { lang } = useLang();
  const isAr = lang === 'ar';
  return (
    <PublicLayout>
      <PageHero
        eyebrow={isAr ? 'الخصوصية' : 'Privacy'}
        title={pick(lang, { ar: 'سياسة الخصوصية', en: 'Privacy Policy' })}
        subtitle={pick(lang, {
          ar: 'خصوصية المريض ليست خياراً إضافياً — إنها أساس الثقة في الرعاية الصحية. هذه السياسة تشرح بوضوح ما نجمعه ولماذا.',
          en: 'Patient privacy is not a feature — it is the foundation of trust in healthcare. This policy explains plainly what we collect and why.',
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
