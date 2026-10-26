import { PublicLayout } from '@/components/public/PublicLayout';
import { PageHero, PageSection, SectionHeading, CtaBand, pick } from '@/components/public/sections';
import { useLang } from '@/i18n';
import { Link } from 'react-router-dom';
import { IconArrowRight, IconCalendar, IconChat, IconList, IconShield, IconUser, IconUsers } from '@/components/ui/icons';

const TOPICS = [
  {
    icon: <IconUser size={20} />,
    title: { ar: 'حسابي وتسجيل الدخول', en: 'My account & sign-in' },
    links: [
      { label: { ar: 'إعادة تعيين كلمة المرور', en: 'Reset my password' }, to: '/forgot-password' },
      { label: { ar: 'إنشاء حساب جديد', en: 'Create a new account' }, to: '/register' },
    ],
  },
  {
    icon: <IconCalendar size={20} />,
    title: { ar: 'المواعيد والحجز', en: 'Appointments & booking' },
    links: [
      { label: { ar: 'كيف أحجز موعداً؟', en: 'How do I book an appointment?' }, to: '/faq' },
      { label: { ar: 'تأكيد الحضور وتسجيل الوصول', en: 'Confirming attendance & check-in' }, to: '/faq' },
    ],
  },
  {
    icon: <IconList size={20} />,
    title: { ar: 'الطابور والتنبيهات', en: 'Queue & notifications' },
    links: [
      { label: { ar: 'كيف يعمل الطابور اللحظي؟', en: 'How does the live queue work?' }, to: '/faq' },
      { label: { ar: 'لماذا لم يصلني التنبيه؟', en: "Why didn't I get a notification?" }, to: '/faq' },
    ],
  },
  {
    icon: <IconChat size={20} />,
    title: { ar: 'المساعد الذكي', en: 'AI assistant' },
    links: [
      { label: { ar: 'لماذا يجيب المساعد بلغة معينة؟', en: 'Why does the assistant pick a language?' }, to: '/ai' },
      { label: { ar: 'حدود الذكاء الاصطناعي والسلامة', en: 'AI limits & safety' }, to: '/ai' },
    ],
  },
  {
    icon: <IconUsers size={20} />,
    title: { ar: 'للمستشفيات', en: 'For hospitals' },
    links: [
      { label: { ar: 'طلب عرض توضيحي', en: 'Request a demo' }, to: '/contact' },
      { label: { ar: 'الربط والأتمتة', en: 'Integrations & automation' }, to: '/faq' },
    ],
  },
  {
    icon: <IconShield size={20} />,
    title: { ar: 'الخصوصية والأمان', en: 'Privacy & security' },
    links: [
      { label: { ar: 'سياسة الخصوصية', en: 'Privacy policy' }, to: '/privacy' },
      { label: { ar: 'شروط الاستخدام', en: 'Terms of service' }, to: '/terms' },
    ],
  },
];

export default function HelpPage() {
  const { lang } = useLang();
  const isAr = lang === 'ar';

  return (
    <PublicLayout>
      <PageHero
        eyebrow={isAr ? 'مركز المساعدة' : 'Help Center'}
        title={pick(lang, { ar: 'كيف يمكننا مساعدتك؟', en: 'How can we help?' })}
        subtitle={pick(lang, {
          ar: 'أدلة سريعة وإجابات لأكثر المواضيع شيوعاً — أو تواصل مع فريقنا مباشرة.',
          en: 'Quick guides and answers to common topics — or reach our team directly.',
        })}
        primary={{ label: pick(lang, { ar: 'تواصل مع الدعم', en: 'Contact Support' }), to: '/contact' }}
        secondary={{ label: pick(lang, { ar: 'الأسئلة الشائعة', en: 'Browse FAQ' }), to: '/faq' }}
      />

      <PageSection>
        <SectionHeading title={pick(lang, { ar: 'تصفح حسب الموضوع', en: 'Browse by topic' })} />
        <div className="mt-10 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {TOPICS.map((topic) => (
            <div key={topic.title.en} className="glass-02 rounded-3xl p-6">
              <span className="flex h-11 w-11 items-center justify-center rounded-2xl bg-gradient-to-br from-teal-500/15 to-cyan-500/15 text-teal-600 dark:text-teal-300">
                {topic.icon}
              </span>
              <h3 className="mt-4 text-sm font-black text-slate-900 dark:text-white">
                {topic.title[isAr ? 'ar' : 'en']}
              </h3>
              <ul className="mt-3 space-y-2">
                {topic.links.map((l) => (
                  <li key={l.label.en}>
                    <Link
                      to={l.to}
                      className="group flex items-center justify-between gap-2 text-xs font-semibold text-slate-600 transition-colors hover:text-teal-600 dark:text-slate-300 dark:hover:text-teal-300"
                    >
                      {l.label[isAr ? 'ar' : 'en']}
                      <IconArrowRight size={13} className="shrink-0 text-slate-300 transition-transform group-hover:translate-x-0.5 rtl:rotate-180 rtl:group-hover:-translate-x-0.5 dark:text-slate-600" />
                    </Link>
                  </li>
                ))}
              </ul>
            </div>
          ))}
        </div>
      </PageSection>

      <CtaBand
        title={pick(lang, { ar: 'لم تجد ما تبحث عنه؟', en: "Can't find what you're looking for?" })}
        description={pick(lang, {
          ar: 'فريق الدعم يرد خلال 4 ساعات في أيام العمل.',
          en: 'Support responds within 4 hours on business days.',
        })}
      />
    </PublicLayout>
  );
}
