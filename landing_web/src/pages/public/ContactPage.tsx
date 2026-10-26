import { useState } from 'react';
import { PublicLayout } from '@/components/public/PublicLayout';
import { PageHero, PageSection, SectionHeading, pick } from '@/components/public/sections';
import { useLang } from '@/i18n';
import { Button } from '@/components/ui/Button';
import { Input, Textarea } from '@/components/ui/Input';
import { IconCheckCircle, IconMail, IconMapPin, IconPhone } from '@/components/ui/icons';

export default function ContactPage() {
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [message, setMessage] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [sent, setSent] = useState(false);

  const submit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim() || !email.trim() || !message.trim()) {
      setError(isAr ? 'يرجى ملء جميع الحقول' : 'Please fill in all fields');
      return;
    }
    setError(null);
    setSent(true);
  };

  const channels = [
    {
      icon: <IconMail size={20} />,
      title: isAr ? 'البريد الإلكتروني' : 'Email',
      value: 'hello@pulseops.dev',
      href: 'mailto:hello@pulseops.dev',
    },
    {
      icon: <IconPhone size={20} />,
      title: isAr ? 'الهاتف' : 'Phone',
      value: '+20 2 7000 0000',
      href: 'tel:+20270000000',
    },
    {
      icon: <IconMapPin size={20} />,
      title: isAr ? 'المقر' : 'Headquarters',
      value: isAr ? 'القاهرة، مصر' : 'Cairo, Egypt',
      href: undefined,
    },
  ];

  return (
    <PublicLayout>
      <PageHero
        eyebrow={isAr ? 'تواصل معنا' : 'Contact'}
        title={pick(lang, { ar: 'يسعدنا سماع منك', en: 'We would love to hear from you' })}
        subtitle={pick(lang, {
          ar: 'سؤال عن المنصة؟ شراكة؟ مستشفى جاهز للتحول؟ راسلنا وسنعود إليك خلال يوم عمل.',
          en: 'A question about the platform? A partnership? A hospital ready to transform? Write to us and we will respond within one business day.',
        })}
      />

      <PageSection>
        <div className="grid gap-6 lg:grid-cols-5">
          {/* Channels */}
          <div className="space-y-4 lg:col-span-2">
            {channels.map((c) => {
              const inner = (
                <div className="glass-02 flex items-center gap-4 rounded-2xl p-5 transition-transform hover:-translate-y-0.5">
                  <span className="flex h-11 w-11 shrink-0 items-center justify-center rounded-2xl bg-gradient-to-br from-teal-500/15 to-cyan-500/15 text-teal-600 dark:text-teal-300">
                    {c.icon}
                  </span>
                  <div className="min-w-0">
                    <p className="text-xs font-bold uppercase tracking-wider text-slate-400 dark:text-slate-500">{c.title}</p>
                    <p className="truncate text-sm font-black text-slate-900 dark:text-white" dir="ltr">{c.value}</p>
                  </div>
                </div>
              );
              return c.href ? (
                <a key={c.title} href={c.href} className="block">{inner}</a>
              ) : (
                <div key={c.title}>{inner}</div>
              );
            })}
          </div>

          {/* Form */}
          <div className="lg:col-span-3">
            <div className="glass-04 rounded-[2rem] p-6 sm:p-8">
              {sent ? (
                <div className="flex flex-col items-center py-10 text-center">
                  <span className="flex h-14 w-14 items-center justify-center rounded-full bg-emerald-50 text-emerald-500 dark:bg-emerald-500/10 dark:text-emerald-400">
                    <IconCheckCircle size={28} />
                  </span>
                  <h3 className="mt-4 text-lg font-black text-slate-900 dark:text-white">
                    {isAr ? 'وصلت رسالتك!' : 'Message received!'}
                  </h3>
                  <p className="mt-2 max-w-sm text-sm text-slate-500 dark:text-slate-400">
                    {isAr
                      ? 'شكراً لتواصلك. سيرد عليك فريقنا خلال يوم عمل واحد.'
                      : 'Thanks for reaching out. Our team will reply within one business day.'}
                  </p>
                  <Button variant="secondary" className="mt-6" onClick={() => setSent(false)}>
                    {isAr ? 'إرسال رسالة أخرى' : 'Send another message'}
                  </Button>
                </div>
              ) : (
                <form onSubmit={submit} className="space-y-4">
                  <h3 className="text-lg font-black text-slate-900 dark:text-white">
                    {isAr ? 'أرسل لنا رسالة' : 'Send us a message'}
                  </h3>
                  <div className="grid gap-4 sm:grid-cols-2">
                    <Input label={isAr ? 'الاسم' : 'Name'} value={name} onChange={(e) => setName(e.target.value)} placeholder={isAr ? 'محمد أحمد' : 'Mohamed Ahmed'} required />
                    <Input type="email" label={isAr ? 'البريد الإلكتروني' : 'Email'} value={email} onChange={(e) => setEmail(e.target.value)} placeholder="mohamed@example.com" required />
                  </div>
                  <Textarea label={isAr ? 'رسالتك' : 'Your message'} value={message} onChange={(e) => setMessage(e.target.value)} placeholder={isAr ? 'اكتب رسالتك هنا…' : 'Write your message here…'} rows={5} required />
                  {error && <p className="text-xs text-red-600 dark:text-red-400">{error}</p>}
                  <Button type="submit" size="lg" className="w-full rounded-2xl bg-gradient-to-r from-teal-500 to-cyan-500 text-sm font-black text-white shadow-[0_8px_25px_rgba(20,184,166,0.4)] sm:w-auto">
                    {isAr ? 'إرسال الرسالة' : 'Send Message'}
                  </Button>
                </form>
              )}
            </div>
          </div>
        </div>
      </PageSection>

      <PageSection>
        <SectionHeading
          title={pick(lang, { ar: 'أوقات الاستجابة', en: 'Response times' })}
          description={pick(lang, {
            ar: 'استفسارات المبيعات: خلال يوم عمل · دعم المنصة: خلال 4 ساعات · الطوارئ التقنية: على مدار الساعة',
            en: 'Sales inquiries: within one business day · Platform support: within 4 hours · Technical emergencies: 24/7',
          })}
        />
      </PageSection>
    </PublicLayout>
  );
}
