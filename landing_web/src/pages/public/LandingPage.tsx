import { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useAuth } from '@/auth/AuthContext';
import { useLang } from '@/i18n';
import { useTheme } from '@/theme/ThemeContext';
import { PulseOpsLogo, PulseOpsMark } from '@/components/brand/PulseOpsLogo';
import { ThemeToggle } from '@/components/ThemeToggle';
import { LanguageSwitcher } from '@/components/LanguageSwitcher';
import { Button } from '@/components/ui/Button';
import { useToast } from '@/components/ui/Toast';
import {
  IconArrowRight,
  IconBarChart,
  IconBell,
  IconCalendarPlus,
  IconChat,
  IconChevronRight,
  IconClipboard,
  IconClock,
  IconCpuChip,
  IconDownload,
  IconGlobe,
  IconHeart,
  IconHeartPulse,
  IconList,
  IconMenu,
  IconMonitor,
  IconSettings,
  IconServer,
  IconShield,
  IconSmartphone,
  IconSparkles,
  IconStethoscope,
  IconTrendingUp,
  IconUser,
  IconUsers,
  IconX,
  IconZap,
} from '@/components/ui/icons';
import { cn } from '@/lib/utils';
import type { Role } from '@/types/api';

/* ------------------------------------------------------------------ */
/*  Demo roles — quick one-click login (seeded accounts)              */
/* ------------------------------------------------------------------ */

interface RoleShowcase {
  role: Role;
  nameAr: string;
  nameEn: string;
  descAr: string;
  descEn: string;
  icon: React.ComponentType<{ size?: number; className?: string }>;
  tint: string;
  demoEmail: string | null;
}

const ROLES_DATA: RoleShowcase[] = [
  {
    role: 'PATIENT',
    nameAr: 'المريض',
    nameEn: 'Patient',
    descAr: 'احجز موعدك، تابع دورك في الطابور، واسأل المساعد الذكي.',
    descEn: 'Book visits, track your queue, and ask the AI assistant.',
    icon: IconUser,
    tint: 'bg-sky-500/10 text-sky-600 dark:text-sky-400',
    demoEmail: 'patient.sara@pulseops.dev',
  },
  {
    role: 'DOCTOR',
    nameAr: 'الطبيب',
    nameEn: 'Doctor',
    descAr: 'جدول عيادتك، مرضاك، وملفاتهم الطبية في مكان واحد.',
    descEn: 'Your clinic schedule, patients, and records in one place.',
    icon: IconStethoscope,
    tint: 'bg-blue-500/10 text-blue-600 dark:text-blue-400',
    demoEmail: 'doctor.ahmed@pulseops.dev',
  },
  {
    role: 'RECEPTIONIST',
    nameAr: 'الاستقبال',
    nameEn: 'Receptionist',
    descAr: 'تسجيل الحضور وإدارة الطوابير اللحظية بلا فوضى.',
    descEn: 'Check-ins and live queue management without the chaos.',
    icon: IconClipboard,
    tint: 'bg-teal-500/10 text-teal-600 dark:text-teal-400',
    demoEmail: 'reception.karim@pulseops.dev',
  },
  {
    role: 'DEPARTMENT_MANAGER',
    nameAr: 'مدير القسم',
    nameEn: 'Department Manager',
    descAr: 'أداء الأطباء، أوقات الانتظار، وتوزيع الموارد لحظياً.',
    descEn: 'Doctor performance, wait times, and live resource allocation.',
    icon: IconBarChart,
    tint: 'bg-indigo-500/10 text-indigo-600 dark:text-indigo-400',
    demoEmail: 'manager.cardio.alshifa@pulseops.dev',
  },
  {
    role: 'HOSPITAL_ADMIN',
    nameAr: 'مدير المستشفى',
    nameEn: 'Hospital Admin',
    descAr: 'تشغيل المستشفى بالكامل: صلاحيات، أقسام، وسياسات.',
    descEn: 'Full hospital operations: roles, departments, and policies.',
    icon: IconSettings,
    tint: 'bg-violet-500/10 text-violet-600 dark:text-violet-400',
    demoEmail: 'admin.alshifa@pulseops.dev',
  },
  {
    role: 'NURSE',
    nameAr: 'التمريض',
    nameEn: 'Nurse',
    descAr: 'تنسيق تدفق المرضى والمؤشرات الحيوية والغرف.',
    descEn: 'Patient flow, vitals, and room coordination.',
    icon: IconHeartPulse,
    tint: 'bg-cyan-500/10 text-cyan-600 dark:text-cyan-400',
    demoEmail: 'nurse.huda@pulseops.dev',
  },
  {
    role: 'SYSTEM_ADMIN',
    nameAr: 'إدارة النظام',
    nameEn: 'System Admin',
    descAr: 'شبكة المستشفيات والربط السحابي والجاهزية 24/7.',
    descEn: 'The hospital network, cloud links, and 24/7 readiness.',
    icon: IconServer,
    tint: 'bg-slate-500/10 text-slate-600 dark:text-slate-300',
    demoEmail: 'sysadmin@pulseops.dev',
  },
];

/* Sparkline heights for the "Forecasts" bento card (percent of track). */
const SPARK_BARS = [34, 44, 38, 52, 48, 60, 56, 68, 64, 78, 90, 100];

export default function LandingPage() {
  const { user, login } = useAuth();
  const { lang } = useLang();
  const { isDark } = useTheme();
  const navigate = useNavigate();
  const toast = useToast();

  const isAr = lang === 'ar';

  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const [loggingInRole, setLoggingInRole] = useState<Role | null>(null);
  const [heroPreviewMode, setHeroPreviewMode] = useState<'patient' | 'hospital'>('patient');

  const handleRoleDemoLogin = async (roleObj: RoleShowcase) => {
    if (!roleObj.demoEmail) return;
    setLoggingInRole(roleObj.role);
    try {
      await login(roleObj.demoEmail, 'Password@123!');
      toast.success(
        isAr
          ? `تم الدخول بنجاح بحساب تجريبي كـ (${roleObj.nameAr})`
          : `Signed in successfully as ${roleObj.nameEn}`
      );
      navigate('/');
    } catch {
      toast.error(isAr ? 'فشل تسجيل الدخول التلقائي' : 'Failed to sign in');
      navigate('/login');
    } finally {
      setLoggingInRole(null);
    }
  };

  return (
    <div
      className={cn(
        'relative min-h-screen selection:bg-teal-500 selection:text-slate-950 overflow-x-hidden font-sans transition-colors duration-200',
        isDark ? 'bg-[#040813] text-slate-100' : 'bg-slate-50 text-slate-900'
      )}
    >
      {/* Pure CSS Futuristic Ambient Lighting & Grid (No static image files) */}
      <div
        aria-hidden="true"
        className={cn('pointer-events-none fixed inset-0 transition-opacity', isDark ? 'opacity-40' : 'opacity-30')}
        style={{
          backgroundImage: isDark
            ? 'radial-gradient(circle at 50% 0%, rgba(20, 184, 166, 0.22) 0%, transparent 60%), radial-gradient(circle at 100% 40%, rgba(6, 182, 212, 0.16) 0%, transparent 50%), radial-gradient(circle at 0% 80%, rgba(59, 130, 246, 0.15) 0%, transparent 55%)'
            : 'radial-gradient(circle at 50% 0%, rgba(20, 184, 166, 0.14) 0%, transparent 60%), radial-gradient(circle at 100% 40%, rgba(6, 182, 212, 0.10) 0%, transparent 50%), radial-gradient(circle at 0% 80%, rgba(59, 130, 246, 0.08) 0%, transparent 55%)',
        }}
      />
      <div
        aria-hidden="true"
        className={cn(
          'pointer-events-none fixed inset-0 bg-[size:4rem_4rem] [mask-image:radial-gradient(ellipse_60%_50%_at_50%_0%,#000_70%,transparent_100%)]',
          isDark
            ? 'bg-[linear-gradient(to_right,#1f293710_1px,transparent_1px),linear-gradient(to_bottom,#1f293710_1px,transparent_1px)]'
            : 'bg-[linear-gradient(to_right,#0f172a0a_1px,transparent_1px),linear-gradient(to_bottom,#0f172a0a_1px,transparent_1px)]'
        )}
      />

      {/* Floating Glass Navigation Bar (glass-03) — floats OVER the hero:
          negative bottom margin pulls the hero background up behind the pill
          so no bare page-background strip shows above it. */}
      <div className="sticky top-2 sm:top-3 z-50 px-3 sm:px-6 pointer-events-none -mb-16 sm:-mb-[4.5rem]">
        <header
          className={cn(
            'mx-auto h-14 max-w-7xl rounded-full px-4 transition-all duration-300 pointer-events-auto sm:h-16 sm:px-6',
            'glass-03 shadow-command-center flex items-center justify-between gap-2 sm:gap-4'
          )}
        >
          {/* Brand Logo - Responsive sizing */}
          <Link to="/" className="flex items-center gap-2 transition-transform hover:scale-105 shrink-0">
            <PulseOpsLogo size="sm" className="sm:hidden" theme={isDark ? 'dark' : 'light'} showSubtitle={false} />
            <PulseOpsLogo size="md" className="hidden sm:flex" theme={isDark ? 'dark' : 'light'} showSubtitle={false} />
          </Link>

          {/* Desktop Nav Links — lean: two audience anchors + AI + FAQ.
              Everything else lives in the mobile drawer and the footer. */}
          <nav className="hidden items-center gap-1 xl:flex">
            {[
              { href: '#download-app', labelAr: 'تحميل التطبيق 📱', labelEn: 'Download App 📱' },
              { href: '#for-patients', labelAr: 'للمرضى', labelEn: 'For Patients' },
              { href: '#for-hospitals', labelAr: 'للمستشفيات', labelEn: 'For Hospitals' },
              { to: '/ai', href: undefined, labelAr: 'الذكاء الاصطناعي', labelEn: 'AI' },
              { to: '/faq', href: undefined, labelAr: 'الأسئلة الشائعة', labelEn: 'FAQ' },
            ].map((l) => {
              const cls = cn(
                'px-3.5 py-1.5 text-xs font-semibold transition-colors rounded-full',
                isDark ? 'text-slate-300 hover:text-white' : 'text-slate-600 hover:text-slate-900'
              );
              return l.href ? (
                <a key={l.href} href={l.href} className={cls}>
                  {isAr ? l.labelAr : l.labelEn}
                </a>
              ) : (
                <Link key={l.to} to={l.to as string} className={cls}>
                  {isAr ? l.labelAr : l.labelEn}
                </Link>
              );
            })}
          </nav>

          {/* Spacer */}
          <div className="flex-1 hidden xl:block" />

          {/* Actions & Utilities */}
          <div className="flex items-center gap-1.5 sm:gap-2.5 shrink-0">
            <LanguageSwitcher className="h-8 px-2 text-[11px] sm:h-9 sm:px-2.5 sm:text-xs" />
            <ThemeToggle className="h-8 w-8 sm:h-9 sm:w-9" />

            {user ? (
              <a href="/app/#/dashboard">
                <Button className="rounded-full bg-gradient-to-r from-teal-500 to-cyan-500 px-3.5 sm:px-5 py-1.5 sm:py-2 text-xs font-extrabold text-slate-950 shadow-glow hover:brightness-110 active:scale-95 transition-all">
                  {isAr ? 'لوحة التحكم' : 'Dashboard'} →
                </Button>
              </a>
            ) : (
              <>
                <a href="/app/#/login">
                  <Button
                    variant="ghost"
                    className={cn(
                      'rounded-full border px-2.5 sm:px-4 py-1.5 sm:py-2 text-xs font-bold transition-all',
                      isDark
                        ? 'border-white/15 text-slate-200 hover:bg-white/10 hover:text-white'
                        : 'border-slate-300 bg-white/80 text-slate-700 hover:bg-slate-100 hover:text-slate-900 shadow-sm'
                    )}
                  >
                    {isAr ? 'دخول' : 'Sign In'}
                  </Button>
                </a>
                <a href="/app/#/register" className="hidden sm:inline-flex">
                  <Button className="rounded-full bg-gradient-to-r from-teal-400 via-cyan-400 to-blue-500 px-4 sm:px-5 py-2 text-xs font-black text-slate-950 shadow-glow hover:brightness-110 active:scale-95 transition-all">
                    {isAr ? 'ابدأ الآن' : 'Get Started'} →
                  </Button>
                </a>
              </>
            )}

            {/* Mobile Navigation Menu Toggle */}
            <button
              type="button"
              onClick={() => setMobileMenuOpen(!mobileMenuOpen)}
              aria-label={isAr ? 'القائمة الرئيسية' : 'Main Menu'}
              className={cn(
                'xl:hidden flex h-8 w-8 sm:h-9 sm:w-9 items-center justify-center rounded-full border transition-all active:scale-95',
                isDark
                  ? 'border-white/15 bg-white/5 text-slate-200 hover:bg-white/10'
                  : 'border-slate-300 bg-white text-slate-700 hover:bg-slate-100 shadow-sm'
              )}
            >
              {mobileMenuOpen ? <IconX size={16} /> : <IconMenu size={16} />}
            </button>
          </div>
        </header>

        {/* Mobile Navigation Drawer */}
        {mobileMenuOpen && (
          <div className="xl:hidden mt-2 mx-auto max-w-lg rounded-3xl border border-slate-200/80 dark:border-white/10 bg-white/95 dark:bg-slate-950/95 backdrop-blur-2xl p-4 shadow-2xl animate-fade-in pointer-events-auto">
            <nav className="flex flex-col gap-1.5">
              {[
                { href: '#home', labelAr: 'الرئيسية', labelEn: 'Home' },
                { href: '#download-app', labelAr: 'تحميل التطبيق على جميع الأجهزة 📱', labelEn: 'Download Native App 📱' },
                { href: '#for-patients', labelAr: 'للمرضى', labelEn: 'For Patients' },
                { href: '#for-hospitals', labelAr: 'للمستشفيات وفريق العمل', labelEn: 'For Hospitals & Teams' },
                { href: '/ai', labelAr: 'الذكاء الاصطناعي', labelEn: 'AI' },
                { href: '/features', labelAr: 'المزايا', labelEn: 'Features' },
                { href: '/faq', labelAr: 'الأسئلة الشائعة', labelEn: 'FAQ' },
                { href: '/about', labelAr: 'من نحن', labelEn: 'About' },
                { href: '/help', labelAr: 'الدعم', labelEn: 'Help & Support' },
                { href: '/contact', labelAr: 'تواصل معنا', labelEn: 'Contact' },
              ].map((item, idx) => (
                <a
                  key={idx}
                  href={item.href}
                  onClick={() => setMobileMenuOpen(false)}
                  className={cn(
                    'rounded-xl px-3 py-2 text-xs sm:text-sm font-bold transition-colors flex items-center justify-between',
                    isDark
                      ? 'text-slate-200 hover:bg-white/5 hover:text-teal-400'
                      : 'text-slate-700 hover:bg-slate-100 hover:text-teal-600'
                  )}
                >
                  <span>{isAr ? item.labelAr : item.labelEn}</span>
                  <IconChevronRight size={14} className="opacity-50" />
                </a>
              ))}

              {!user && (
                <div className="mt-3 pt-3 border-t border-slate-200 dark:border-white/10 flex flex-col gap-2">
                  <a href="/app/#/register" onClick={() => setMobileMenuOpen(false)}>
                    <Button className="w-full rounded-full bg-gradient-to-r from-teal-400 via-cyan-400 to-blue-500 py-2.5 text-xs font-black text-slate-950 shadow-glow">
                      {isAr ? 'ابدأ الآن (إنشاء حساب)' : 'Get Started'} →
                    </Button>
                  </a>
                  <a href="/app/#/login" onClick={() => setMobileMenuOpen(false)}>
                    <Button
                      variant="ghost"
                      className="w-full rounded-full border border-slate-300 dark:border-white/15 py-2 text-xs font-bold text-slate-700 dark:text-slate-200 hover:bg-slate-100 dark:hover:bg-white/10"
                    >
                      {isAr ? 'تسجيل الدخول' : 'Sign In'}
                    </Button>
                  </a>
                </div>
              )}
            </nav>
          </div>
        )}
      </div>

      <main className="relative z-10">
        {/* ============================================================= */}
        {/* 1. HERO — headline + CTAs + premium glass product window      */}
        {/* ============================================================= */}
        <section id="home" className="scroll-mt-24 relative overflow-hidden pt-28 sm:pt-32 lg:pt-36 pb-16 lg:pb-24">
          {/* Ambient orbs behind the hero */}
          <div aria-hidden="true" className="pointer-events-none absolute inset-0 -z-10">
            <div className="brand-orb -top-16 start-[8%] h-80 w-80 bg-teal-400/25 animate-liquid-drift" />
            <div className="brand-orb top-24 end-[4%] h-96 w-96 bg-cyan-400/20 animate-liquid-drift-reverse" />
            <div className="brand-orb bottom-0 start-[40%] h-72 w-72 bg-blue-500/15" />
          </div>

          <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
            <div className="grid items-center gap-12 lg:grid-cols-12 lg:gap-10">
              {/* Left: value proposition */}
              <div className="min-w-0 lg:col-span-6">
                {/* Eyebrow chip */}
                <div className="glass-01 inline-flex max-w-full items-center gap-2 rounded-full px-4 py-1.5">
                  <span className="beacon-dot text-emerald-500 shrink-0" />
                  <span className="truncate text-[11px] font-bold sm:text-xs">
                    {isAr ? 'منظومة الرعاية الصحية والتشغيل الذكي 2026' : 'Next-Gen Intelligent Healthcare Platform 2026'}
                  </span>
                </div>

                {/* Headline — balanced between Patient & Hospital */}
                <h1 className="mt-5 text-3xl font-black leading-[1.3] tracking-tight sm:text-5xl sm:leading-[1.2] lg:text-6xl">
                  <span className={isDark ? 'text-white' : 'text-slate-900'}>
                    {isAr ? 'رعاية أهدى للمرضى.' : 'Calmer care for patients.'}
                  </span>
                  <br />
                  <span className="bg-gradient-to-r from-teal-500 via-cyan-500 to-blue-500 rtl:bg-gradient-to-l bg-clip-text text-transparent">
                    {isAr ? 'وتشغيل أذكى للمستشفيات.' : 'Smarter ops for hospitals.'}
                  </span>
                </h1>

                {/* Supporting sentence — dual audience */}
                <p
                  className={cn(
                    'mt-5 max-w-xl text-sm leading-relaxed sm:text-base',
                    isDark ? 'text-slate-300' : 'text-slate-600'
                  )}
                >
                  {isAr
                    ? 'PulseOps بتجمع بين أسهل تجربة حجز ومتابعة طابور لحظية للمريض من موبايله، وبين أقوى غرفة تحكم لإدارة المستشفيات والأطقم الطبية وتوقع الزحمة بالذكاء الاصطناعي.'
                    : 'PulseOps bridges seamless patient booking and live queue tracking on mobile with a powerful operations command center to manage beds, clinicians, and predict hospital surges.'}
                </p>

                {/* CTAs — direct paths for both audiences */}
                <div className="mt-8 flex flex-wrap items-center gap-3">
                  {user ? (
                    <a href="/app/#/dashboard">
                      <Button
                        size="lg"
                        className="rounded-full bg-gradient-to-r from-teal-500 to-cyan-500 px-7 py-3.5 text-sm font-extrabold text-slate-950 shadow-glow hover:brightness-110 active:scale-95 transition-all"
                      >
                        {isAr ? 'لوحة التحكم' : 'Dashboard'} →
                      </Button>
                    </a>
                  ) : (
                    <>
                      <a href="/app/#/register">
                        <Button
                          size="lg"
                          className="rounded-full bg-gradient-to-r from-teal-400 via-cyan-500 to-blue-500 px-6 sm:px-7 py-3.5 text-xs sm:text-sm font-extrabold text-slate-950 shadow-glow-lg hover:brightness-110 active:scale-95 transition-all"
                        >
                          {isAr ? 'احجز كشفك الآن' : 'Book Your Visit'} →
                        </Button>
                      </a>
                      <a
                        href="/app/#/login"
                        className={cn(
                          'inline-flex items-center gap-1.5 rounded-full border px-4 sm:px-5 py-3 text-xs font-bold transition-all active:scale-95 sm:text-sm',
                          isDark
                            ? 'border-white/15 bg-white/5 text-slate-100 hover:bg-white/10 hover:border-white/30'
                            : 'border-slate-300 bg-white/80 text-slate-800 hover:bg-white shadow-sm'
                        )}
                      >
                        {isAr ? 'تسجيل الدخول' : 'Sign In'}
                      </a>
                      <a
                        href="#download-app"
                        className="inline-flex items-center gap-1.5 rounded-full border border-teal-500/30 bg-teal-500/10 px-4 sm:px-5 py-3 text-xs font-bold text-teal-600 dark:text-teal-400 hover:bg-teal-500/20 active:scale-95 transition-all sm:text-sm"
                      >
                        <IconDownload size={14} className="animate-bounce" />
                        {isAr ? 'حمّل التطبيق' : 'Download App'}
                      </a>
                    </>
                  )}
                </div>
              </div>

              {/* Right: premium glass product window with dual-mode preview */}
              <div className="min-w-0 lg:col-span-6">
                <div
                  aria-hidden="true"
                  className="pointer-events-none absolute inset-0 -z-10 hidden lg:block"
                >
                  <div className="brand-orb bottom-[-6rem] end-[-2rem] h-72 w-72 bg-teal-400/25" />
                </div>

                <div className="glass-04 shadow-command-center relative mx-auto w-full max-w-lg rounded-[2rem] p-4 sm:p-5">
                  {/* Mode switcher tabs */}
                  <div className="flex items-center justify-between gap-2 border-b border-slate-200/60 dark:border-white/10 pb-3 mb-3">
                    <div className="flex items-center gap-1.5 rounded-full border border-teal-500/20 bg-teal-500/5 p-1 text-[11px] font-bold">
                      <button
                        type="button"
                        onClick={() => setHeroPreviewMode('patient')}
                        className={cn(
                          'rounded-full px-3 py-1 transition-all',
                          heroPreviewMode === 'patient'
                            ? 'bg-gradient-to-r from-teal-500 to-cyan-500 text-slate-950 font-black shadow-xs'
                            : 'text-slate-600 dark:text-slate-400 hover:text-teal-500'
                        )}
                      >
                        {isAr ? '👤 تجربة المريض' : '👤 Patient App'}
                      </button>
                      <button
                        type="button"
                        onClick={() => setHeroPreviewMode('hospital')}
                        className={cn(
                          'rounded-full px-3 py-1 transition-all',
                          heroPreviewMode === 'hospital'
                            ? 'bg-gradient-to-r from-teal-500 to-cyan-500 text-slate-950 font-black shadow-xs'
                            : 'text-slate-600 dark:text-slate-400 hover:text-teal-500'
                        )}
                      >
                        {isAr ? '🏥 غرفة التحكم' : '🏥 Hospital Ops'}
                      </button>
                    </div>

                    <span className="flex shrink-0 items-center gap-1.5 rounded-full border border-emerald-500/30 bg-emerald-500/10 px-2.5 py-1 text-[10px] font-bold text-emerald-600 dark:text-emerald-400">
                      <span className="beacon-dot" />
                      {isAr ? 'مباشر 24/7' : 'Live 24/7'}
                    </span>
                  </div>

                  {heroPreviewMode === 'patient' ? (
                    <div>
                      {/* Window header — patient profile */}
                      <div className="flex items-center justify-between gap-3">
                        <div className="flex min-w-0 items-center gap-2.5">
                          <PulseOpsMark size={26} />
                          <div className="min-w-0">
                            <p className="truncate text-xs font-black">
                              {isAr ? 'تطبيق PulseOps • حسابك' : 'PulseOps App • Your account'}
                            </p>
                            <p className={cn('truncate text-[10px]', isDark ? 'text-slate-400' : 'text-slate-500')}>
                              {isAr ? 'أهلاً بك يا سلمى 👋' : 'Welcome back, Salma 👋'}
                            </p>
                          </div>
                        </div>
                      </div>

                      {/* Next appointment card */}
                      <div className="glass-01 mt-3.5 rounded-2xl p-3.5">
                        <div className="flex items-center justify-between gap-2">
                          <p className="text-[10px] font-black uppercase tracking-wider opacity-70">
                            {isAr ? 'موعدك القادم' : 'Your next appointment'}
                          </p>
                          <span className="rounded-full bg-teal-500/15 px-2 py-0.5 text-[9px] font-bold text-teal-700 dark:text-teal-300">
                            {isAr ? 'تذكير مفعّل' : 'Reminder on'}
                          </span>
                        </div>
                        <div className="mt-2 flex items-center gap-3">
                          <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-gradient-to-br from-teal-500/15 to-cyan-500/15 text-teal-600 dark:text-teal-300">
                            <IconHeartPulse size={18} />
                          </span>
                          <div className="min-w-0 flex-1">
                            <p className="truncate text-xs font-black">
                              {isAr ? 'د. أحمد حسن — عيادة القلب' : 'Dr. Ahmed Hassan — Cardiology'}
                            </p>
                            <p className={cn('mt-0.5 truncate text-[10px]', isDark ? 'text-slate-400' : 'text-slate-500')} dir="auto">
                              {isAr ? 'اليوم · ١١:٠٠ صباحاً · مبنى A، الدور ٢' : 'Today · 11:00 AM · Bldg A, Floor 2'}
                            </p>
                          </div>
                        </div>
                      </div>

                      {/* Live queue position */}
                      <div className="glass-01 mt-3 rounded-2xl p-3.5">
                        <div className="flex items-center justify-between">
                          <p className="text-[10px] font-black uppercase tracking-wider opacity-70">
                            {isAr ? 'دورك في الطابور' : 'Your queue turn'}
                          </p>
                          <p className={cn('font-mono text-[10px]', isDark ? 'text-slate-400' : 'text-slate-500')}>
                            {isAr ? '١٠:٤٢ ص' : '10:42 AM'}
                          </p>
                        </div>
                        <div className="mt-2 flex items-center justify-between gap-3">
                          <div className="flex items-baseline gap-2.5">
                            <span className="bg-gradient-to-r from-teal-500 to-cyan-500 bg-clip-text font-mono text-2xl font-black text-transparent sm:text-3xl">
                              A-43
                            </span>
                            <span className="rounded-full bg-amber-500/15 px-2 py-0.5 text-[9px] font-bold text-amber-700 dark:text-amber-300">
                              {isAr ? 'التالي بعد ١' : '1 ahead'}
                            </span>
                          </div>
                          <p className={cn('text-end text-[10px] leading-snug', isDark ? 'text-slate-400' : 'text-slate-500')}>
                            {isAr ? 'متبقي ≈ ٨ دقايق' : '≈ 8 minutes left'}
                            <br />
                            <span className="font-bold text-teal-600 dark:text-teal-400">
                              {isAr ? 'مكانك: صالة الانتظار ٢' : 'Waiting lounge 2'}
                            </span>
                          </p>
                        </div>
                        <div className="mt-2.5 h-1.5 w-full overflow-hidden rounded-full bg-slate-200/80 dark:bg-white/10">
                          <div className="h-full w-[78%] rounded-full bg-gradient-to-r from-teal-500 to-cyan-400" />
                        </div>
                      </div>

                      {/* AI reminder bubble — natural Egyptian Arabic */}
                      <div className="mt-3 flex items-start gap-2.5 rounded-2xl border border-teal-500/20 bg-gradient-to-br from-teal-500/10 to-cyan-500/10 p-3">
                        <IconZap size={14} className="mt-0.5 shrink-0 text-teal-500" />
                        <p dir="auto" className="min-w-0 text-[11px] leading-relaxed">
                          {isAr
                            ? 'مساعد PulseOps: وقت التحرك! ميعادك بعد ساعة — الطريق هياخد حوالي ٢٠ دقيقة. إوعى تنسى أوراقك وتحاليلك 👜'
                            : 'PulseOps Assistant: time to head out! Your visit is in an hour — about a 20-minute ride right now. Don’t forget your documents 👜'}
                        </p>
                      </div>
                    </div>
                  ) : (
                    <div>
                      {/* Hospital ops preview */}
                      <div className="flex items-center justify-between gap-3">
                        <div className="flex min-w-0 items-center gap-2.5">
                          <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-xl bg-teal-500/15 text-teal-500">
                            <IconBarChart size={18} />
                          </span>
                          <div className="min-w-0">
                            <p className="truncate text-xs font-black">
                              {isAr ? 'مستشفى الشفاء • غرفة العمليات' : 'Al-Shifa Hospital • Ops Command'}
                            </p>
                            <p className={cn('truncate text-[10px]', isDark ? 'text-slate-400' : 'text-slate-500')}>
                              {isAr ? 'معدل التدفق: ٩٢٪ استقرار' : 'Flow rate: 92% optimal'}
                            </p>
                          </div>
                        </div>
                        <span className="rounded-full bg-teal-500/15 px-2.5 py-0.5 text-[10px] font-bold text-teal-600 dark:text-teal-400">
                          {isAr ? '٨ أطباء متاحين' : '8 Doctors active'}
                        </span>
                      </div>

                      {/* KPI strip */}
                      <div className="mt-3.5 grid grid-cols-3 gap-2">
                        <div className="glass-01 rounded-xl p-2.5 text-center">
                          <p className="text-[10px] text-slate-500 dark:text-slate-400">{isAr ? 'المرضى الآن' : 'Patients now'}</p>
                          <p className="text-base font-black text-teal-600 dark:text-teal-400 mt-0.5">٤٢</p>
                        </div>
                        <div className="glass-01 rounded-xl p-2.5 text-center">
                          <p className="text-[10px] text-slate-500 dark:text-slate-400">{isAr ? 'متوسط الانتظار' : 'Avg Wait'}</p>
                          <p className="text-base font-black text-cyan-600 dark:text-cyan-400 mt-0.5">١١ د</p>
                        </div>
                        <div className="glass-01 rounded-xl p-2.5 text-center">
                          <p className="text-[10px] text-slate-500 dark:text-slate-400">{isAr ? 'نسبة الحضور' : 'Show-up rate'}</p>
                          <p className="text-base font-black text-emerald-600 dark:text-emerald-400 mt-0.5">٩٤٪</p>
                        </div>
                      </div>

                      {/* AI Bottleneck Alert */}
                      <div className="mt-3 rounded-2xl border border-cyan-500/25 bg-gradient-to-br from-cyan-500/10 to-blue-500/10 p-3">
                        <div className="flex items-center gap-2">
                          <span className="flex h-5 w-5 items-center justify-center rounded-full bg-cyan-500/20 text-cyan-500 text-[10px] font-bold">
                            AI
                          </span>
                          <span className="text-[11px] font-black text-cyan-600 dark:text-cyan-300">
                            {isAr ? 'تنبؤ ذكي بضغط الاستقبال' : 'Predictive Surge Alert'}
                          </span>
                        </div>
                        <p className={cn('mt-1.5 text-[11px] leading-relaxed', isDark ? 'text-slate-300' : 'text-slate-700')}>
                          {isAr
                            ? 'توقع وصول ٢٢ مريض إضافي خلال ٣٠ دقيقة — تم إخطار طاقم التمريض وتجهيز عيادة القلب تلقائياً لمنع أي تكدس.'
                            : 'Anticipating 22 more arrivals in 30m — nursing alerted and additional clinic pre-staffed.'}
                        </p>
                      </div>

                      {/* Department load bars */}
                      <div className="glass-01 mt-3 space-y-2 rounded-2xl p-3">
                        <div className="flex items-center justify-between text-[10px] font-bold">
                          <span>{isAr ? 'إشغال العيادات' : 'Clinic Load'}</span>
                          <span className="text-teal-600 dark:text-teal-400">٨٤٪</span>
                        </div>
                        <div className="h-1.5 w-full overflow-hidden rounded-full bg-slate-200/80 dark:bg-white/10">
                          <div className="h-full w-[84%] rounded-full bg-gradient-to-r from-teal-500 to-cyan-400" />
                        </div>
                      </div>
                    </div>
                  )}

                  {/* Window footer */}
                  <div className="mt-3 flex items-center justify-between pt-2 border-t border-slate-200/50 dark:border-white/5">
                    <p className={cn('text-[10px]', isDark ? 'text-slate-500' : 'text-slate-400')}>
                      {isAr ? 'تحديث لحظي • خصوصيتك وأمان بياناتك محفوظة' : 'Real-time • High-availability SLA 99.9%'}
                    </p>
                    <div className="flex items-end gap-0.5" aria-hidden="true">
                      {[0, 1, 2].map((i) => (
                        <span
                          key={i}
                          className="h-2.5 w-0.5 origin-bottom rounded-full bg-teal-500 animate-wave-bar"
                          style={{ animationDelay: `${i * 150}ms` }}
                        />
                      ))}
                    </div>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </section>

        {/* ============================================================= */}
        {/* 2. TRUST STRIP — quiet stats, no cards                        */}
        {/* ============================================================= */}
        <section id="operations" className="scroll-mt-24 border-y border-slate-200/70 dark:border-white/5 bg-slate-100/40 dark:bg-white/[0.02]">
          <div className="mx-auto flex max-w-7xl flex-wrap items-center justify-center gap-x-8 gap-y-3 px-4 py-6 sm:justify-between sm:gap-x-6 sm:px-6 sm:py-7 lg:px-8">
            {[
              { v: '50K+', l: isAr ? 'مريض بيحجز أسهل كل شهر' : 'Patients booking monthly' },
              { v: isAr ? 'دقيقة' : '1 min', l: isAr ? 'لحجز موعدك كامل' : 'To book your visit' },
              { v: '-40%', l: isAr ? 'انتظار أقل في الطوابير' : 'Less queue waiting' },
              { v: '24/7', l: isAr ? 'مساعد ذكي ثنائي اللغة دايماً' : '24/7 Bilingual AI Assistant' },
              { v: '12+', l: isAr ? 'مستشفى ومركز طبي' : 'Hospitals & centers' },
            ].map((s) => (
              <div key={s.l} className="flex items-baseline gap-2">
                <span className="text-lg font-black text-teal-600 dark:text-teal-400 sm:text-xl">{s.v}</span>
                <span className={cn('text-[11px] font-semibold sm:text-xs', isDark ? 'text-slate-400' : 'text-slate-500')}>
                  {s.l}
                </span>
              </div>
            ))}
          </div>
        </section>

        {/* ============================================================= */}
        {/* 2.2 APP SHOWCASE & DOWNLOADS — Multi-Platform Native Apps     */}
        {/* ============================================================= */}
        <section id="download-app" className="scroll-mt-24 relative py-16 sm:py-20 overflow-hidden">
          {/* Subtle lighting backdrop */}
          <div aria-hidden="true" className="pointer-events-none absolute inset-0 -z-10">
            <div className="brand-orb top-1/2 start-1/2 -translate-x-1/2 -translate-y-1/2 h-[32rem] w-[32rem] bg-teal-500/10 dark:bg-teal-500/15" />
          </div>

          <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
            <div className="mx-auto max-w-3xl text-center">
              <span
                className={cn(
                  'inline-flex items-center gap-1.5 rounded-full px-4 py-1 text-xs font-bold shadow-xs',
                  isDark
                    ? 'border border-teal-500/30 bg-teal-500/10 text-teal-300'
                    : 'border border-teal-200 bg-teal-50 text-teal-800'
                )}
              >
                <IconDownload size={13} className="animate-bounce" />
                {isAr ? 'تطبيق PulseOps الذكي متاح الآن' : 'PulseOps Native App Available Now'}
              </span>

              <h2
                className={cn(
                  'mt-4 text-2xl font-black tracking-tight sm:text-3xl lg:text-4xl',
                  isDark ? 'text-white' : 'text-slate-900'
                )}
              >
                {isAr
                  ? 'حمّل PulseOps الآن على جميع أجهزتك'
                  : 'Download PulseOps Native Across All Devices'}
              </h2>

              <p
                className={cn(
                  'mt-3 text-sm leading-relaxed sm:text-base max-w-2xl mx-auto',
                  isDark ? 'text-slate-300' : 'text-slate-600'
                )}
              >
                {isAr
                  ? 'رعاية صحية متكاملة وسرعة فائقة في جيبك وعلى مكتبك: تتبع فوري للطابور الحي، وحجز كشوفات، وتأكيد الحضور الذكي بالباركود بدون انتظار.'
                  : 'High-speed healthcare operations on mobile and desktop: live queue countdown, instant bookings, and touchless barcode check-in.'}
              </p>
            </div>

            {/* Platform Cards Grid */}
            <div className="mt-12 grid grid-cols-1 md:grid-cols-3 gap-6 lg:gap-8">
              {/* 1. Windows PC */}
              <div
                className={cn(
                  'relative rounded-3xl p-6 sm:p-7 border transition-all duration-300 hover:-translate-y-1 hover:shadow-2xl flex flex-col justify-between',
                  isDark
                    ? 'border-cyan-500/20 bg-gradient-to-b from-slate-900/90 to-slate-950/90 shadow-cyan-950/30'
                    : 'border-slate-200 bg-white/95 shadow-xl shadow-slate-200/50'
                )}
              >
                <div>
                  <div className="flex items-center justify-between gap-3">
                    <span className="flex h-12 w-12 items-center justify-center rounded-2xl bg-cyan-500/15 text-cyan-600 dark:text-cyan-400">
                      <IconMonitor size={24} />
                    </span>
                    <span className="rounded-full bg-cyan-500/15 border border-cyan-500/30 px-2.5 py-0.5 text-[10px] font-extrabold text-cyan-600 dark:text-cyan-300">
                      Windows 10 / 11
                    </span>
                  </div>

                  <h3 className="mt-5 text-lg font-black">{isAr ? 'تطبيق ويندوز المكتبي' : 'Windows Desktop Pro'}</h3>
                  <p className={cn('mt-2 text-xs leading-relaxed', isDark ? 'text-slate-400' : 'text-slate-600')}>
                    {isAr
                      ? 'نسخة مكتبية متكاملة لأجهزة الكمبيوتر ومكاتب الاستقبال وأجهزة العيادات بأقصى معدل تحديث وسرعة استجابة فورية.'
                      : 'Native Windows desktop client optimized for hospital workstations, reception desks, and doctor offices.'}
                  </p>

                  <ul className="mt-4 space-y-2 text-xs">
                    {[
                      isAr ? 'حزمة محمولة كاملة جاهزة للتشغيل الفوري' : 'Complete portable zero-setup package',
                      isAr ? 'مزامنة لحظية لطوابير العيادات' : 'Real-time clinic queue synchronization',
                      isAr ? 'أداء native سريع ومستقر خالي من التقطيع' : 'Native 120fps high performance',
                    ].map((f, i) => (
                      <li key={i} className="flex items-center gap-2">
                        <span className="h-1.5 w-1.5 rounded-full bg-cyan-400 shrink-0" />
                        <span className={isDark ? 'text-slate-300' : 'text-slate-700'}>{f}</span>
                      </li>
                    ))}
                  </ul>
                </div>

                <div className="mt-6 pt-5 border-t border-slate-200/80 dark:border-white/10 flex flex-col gap-2.5">
                  <a
                    href="/PulseOps.exe"
                    download="PulseOps.exe"
                    className="w-full inline-flex items-center justify-center gap-2 rounded-xl bg-gradient-to-r from-cyan-500 to-blue-600 px-4 py-3 text-xs font-black text-white shadow-glow hover:brightness-110 active:scale-95 transition-all text-center"
                  >
                    <IconDownload size={15} />
                    <span>{isAr ? 'تحميل برنامج ويندوز (.exe مباشر)' : 'Download Windows App (.exe)'}</span>
                  </a>

                  <p className={cn('text-center text-[10px]', isDark ? 'text-slate-500' : 'text-slate-400')}>
                    {isAr ? 'تشغيل فوري مباشر بدون فك ضغط • Windows 10/11' : 'Direct standalone executable • Windows 10/11'}
                  </p>
                </div>
              </div>

              {/* 2. Android Mobile */}
              <div
                className={cn(
                  'relative rounded-3xl p-6 sm:p-7 border transition-all duration-300 hover:-translate-y-1 hover:shadow-2xl flex flex-col justify-between ring-2 ring-teal-500/50',
                  isDark
                    ? 'border-teal-500/30 bg-gradient-to-b from-slate-900/90 to-slate-950/90 shadow-teal-950/40'
                    : 'border-teal-200 bg-white/95 shadow-xl shadow-teal-100/50'
                )}
              >
                <div className="absolute -top-3 start-1/2 -translate-x-1/2 rounded-full bg-gradient-to-r from-teal-500 to-cyan-500 px-3 py-0.5 text-[10px] font-black text-slate-950 shadow-md">
                  {isAr ? 'الأكثر استخداماً للمرضى' : 'Most Popular for Patients'}
                </div>

                <div>
                  <div className="flex items-center justify-between gap-3">
                    <span className="flex h-12 w-12 items-center justify-center rounded-2xl bg-teal-500/15 text-teal-600 dark:text-teal-400">
                      <IconSmartphone size={24} />
                    </span>
                    <span className="rounded-full bg-teal-500/15 border border-teal-500/30 px-2.5 py-0.5 text-[10px] font-extrabold text-teal-600 dark:text-teal-300">
                      Android APK
                    </span>
                  </div>

                  <h3 className="mt-5 text-lg font-black">{isAr ? 'تطبيق أندرويد للهواتف' : 'Android Mobile Companion'}</h3>
                  <p className={cn('mt-2 text-xs leading-relaxed', isDark ? 'text-slate-400' : 'text-slate-600')}>
                    {isAr
                      ? 'رفيقك الصحي الدائم: تابع دورك الحي وأنت في الطريق، واعرض باركود التذكرة للدخول فوراً دون لمس الأوراق.'
                      : 'Track your live queue on the go, present your digital ticket barcode, and receive instant push updates.'}
                  </p>

                  <ul className="mt-4 space-y-2 text-xs">
                    {[
                      isAr ? 'تذكرة رقمية ذكية مع باركود مكبّر للدخول' : 'Smart ticket with enlargeable QR/Barcode',
                      isAr ? 'تحديث لحظي لعدد المنتظرين ودور العيادة' : 'Live real-time queue turn telemetry',
                      isAr ? 'دعم كامل للوضعين الليلي والنهاري' : 'Adaptive luxury dark & light themes',
                    ].map((f, i) => (
                      <li key={i} className="flex items-center gap-2">
                        <span className="h-1.5 w-1.5 rounded-full bg-teal-400 shrink-0" />
                        <span className={isDark ? 'text-slate-300' : 'text-slate-700'}>{f}</span>
                      </li>
                    ))}
                  </ul>
                </div>

                <div className="mt-6 pt-5 border-t border-slate-200/80 dark:border-white/10 flex flex-col gap-2.5">
                  <a
                    href="/PulseOps.apk?v=1.0.0"
                    download="PulseOps.apk"
                    className="w-full inline-flex items-center justify-center gap-2 rounded-xl bg-gradient-to-r from-teal-400 via-cyan-400 to-blue-500 px-4 py-3 text-xs font-black text-slate-950 shadow-glow-lg hover:brightness-110 active:scale-95 transition-all text-center"
                  >
                    <IconDownload size={15} />
                    <span>{isAr ? 'تحميل تطبيق أندرويد (.apk مباشر)' : 'Download Android APK (~60MB)'}</span>
                  </a>

                  <p className={cn('text-center text-[10px]', isDark ? 'text-slate-500' : 'text-slate-400')}>
                    {isAr ? 'متوافق مع أندرويد 8.0 وأحدث • آمن 100%' : 'Compatible with Android 8.0+ • Verified'}
                  </p>
                </div>
              </div>

              {/* 3. Web & Cloud PWA */}
              <div
                className={cn(
                  'relative rounded-3xl p-6 sm:p-7 border transition-all duration-300 hover:-translate-y-1 hover:shadow-2xl flex flex-col justify-between',
                  isDark
                    ? 'border-indigo-500/20 bg-gradient-to-b from-slate-900/90 to-slate-950/90 shadow-indigo-950/30'
                    : 'border-slate-200 bg-white/95 shadow-xl shadow-slate-200/50'
                )}
              >
                <div>
                  <div className="flex items-center justify-between gap-3">
                    <span className="flex h-12 w-12 items-center justify-center rounded-2xl bg-indigo-500/15 text-indigo-600 dark:text-indigo-400">
                      <IconGlobe size={24} />
                    </span>
                    <span className="rounded-full bg-indigo-500/15 border border-indigo-500/30 px-2.5 py-0.5 text-[10px] font-extrabold text-indigo-600 dark:text-indigo-300">
                      Web & iOS PWA
                    </span>
                  </div>

                  <h3 className="mt-5 text-lg font-black">{isAr ? 'بوابة الويب والآيفون' : 'Web Portal & Cloud PWA'}</h3>
                  <p className={cn('mt-2 text-xs leading-relaxed', isDark ? 'text-slate-400' : 'text-slate-600')}>
                    {isAr
                      ? 'وصول فوري من أي جهاز بدون أي تثبيت: متوافق مع iPhone و iPad و Mac وجميع متصفحات الهواتف والكمبيوتر.'
                      : 'Zero-install instant access from Safari, Chrome, and Edge on iPhone, iPad, Mac, and any device.'}
                  </p>

                  <ul className="mt-4 space-y-2 text-xs">
                    {[
                      isAr ? 'يعمل فوراً دون استهلاك مساحة التخزين' : 'Zero storage footprint, opens immediately',
                      isAr ? 'قابل للتثبيت كتطبيق PWA على الهاتف' : 'Installable as a PWA on your phone',
                      isAr ? 'تشفير سحابي آمن وتحديثات تلقائية' : 'Encrypted cloud sync & automated updates',
                    ].map((f, i) => (
                      <li key={i} className="flex items-center gap-2">
                        <span className="h-1.5 w-1.5 rounded-full bg-indigo-400 shrink-0" />
                        <span className={isDark ? 'text-slate-300' : 'text-slate-700'}>{f}</span>
                      </li>
                    ))}
                  </ul>
                </div>

                <div className="mt-6 pt-5 border-t border-slate-200/80 dark:border-white/10 flex flex-col gap-2.5">
                  <a
                    href="/app/"
                    className="w-full inline-flex items-center justify-center gap-2 rounded-xl bg-gradient-to-r from-indigo-500 to-purple-600 px-4 py-3 text-xs font-black text-white shadow-glow hover:brightness-110 active:scale-95 transition-all text-center"
                  >
                    <span>{isAr ? 'دخول فوري للبوابة السحابية (تطبيق الويب)' : 'Open Cloud Web Portal'} →</span>
                  </a>

                  <a
                    href="/app/#/login"
                    className={cn(
                      'text-center text-[11px] font-bold transition-colors underline-offset-2 hover:underline',
                      isDark ? 'text-slate-400 hover:text-indigo-400' : 'text-slate-500 hover:text-indigo-600'
                    )}
                  >
                    {isAr ? 'لديك حساب بالفعل؟ تسجيل الدخول' : 'Already have an account? Sign In'}
                  </a>
                </div>
              </div>
            </div>
          </div>
        </section>

        {/* ============================================================= */}
        {/* 2.5 FOR PATIENTS — what you get, in your voice                */}
        {/* ============================================================= */}
        <section id="for-patients" className="scroll-mt-24 py-16 sm:py-20">
          <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
            <div className="mx-auto max-w-2xl text-center">
              <span
                className={cn(
                  'inline-flex items-center gap-1.5 rounded-full px-3.5 py-1 text-[11px] font-bold',
                  isDark ? 'bg-teal-500/10 text-teal-400' : 'bg-teal-500/10 text-teal-700'
                )}
              >
                <IconHeartPulse size={12} />
                {isAr ? 'ليك أنت' : 'For you'}
              </span>
              <h2 className={cn('mt-4 text-2xl font-black tracking-tight sm:text-3xl lg:text-4xl', isDark ? 'text-white' : 'text-slate-900')}>
                {isAr ? 'زيارتك للمستشفى… بقت أسهل بكتير' : 'Your hospital visit, made much easier'}
              </h2>
              <p className={cn('mt-3 text-sm leading-relaxed sm:text-base', isDark ? 'text-slate-400' : 'text-slate-600')}>
                {isAr
                  ? 'من أول ما تحسب للكشف لحد ما تخرج منه — PulseOps معاك في كل خطوة.'
                  : 'From planning your visit to walking out of it — PulseOps is with you at every step.'}
              </p>
            </div>

            {/* Patient value grid */}
            <div className="mt-10 grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
              {[
                {
                  icon: IconCalendarPlus,
                  tint: 'bg-teal-500/10 text-teal-600 dark:text-teal-400',
                  title: isAr ? 'حجز في دقيقة' : 'Book in a minute',
                  desc: isAr
                    ? 'اختار التخصص والطبيب والوقت اللي يناسبك — من غير مكالمات ولا انتظار على الرد.'
                    : 'Pick the specialty, doctor, and time that suit you — no calls, no waiting on hold.',
                },
                {
                  icon: IconList,
                  tint: 'bg-amber-500/10 text-amber-600 dark:text-amber-400',
                  title: isAr ? 'دورك على الموبايل' : 'Your turn, live',
                  desc: isAr
                    ? 'رقمك ومكانك ووقتك المتوقع في الطابور — محدثة لحظة بلحظة، فمتستناش في ناس مش دورك.'
                    : 'Your number, your place, and your estimated time — updated live, so you wait on your terms.',
                },
                {
                  icon: IconBell,
                  tint: 'bg-cyan-500/10 text-cyan-600 dark:text-cyan-400',
                  title: isAr ? 'تذكير وقت التحرك' : 'Time-to-leave reminder',
                  desc: isAr
                    ? 'بنبعتلك تنبيه قبل ميعادك وفي اللحظة المناسبة للتحرك من البيت — مش بدري ولا متأخر.'
                    : 'A heads-up before your visit, and again exactly when to leave home — never too early, never late.',
                },
                {
                  icon: IconChat,
                  tint: 'bg-violet-500/10 text-violet-600 dark:text-violet-400',
                  title: isAr ? 'مساعد ذكي ثنائي اللغة 24/7' : 'Bilingual AI Assistant, 24/7',
                  desc: isAr
                    ? 'يتحدث العربية والإنجليزية بطلاقة — اسأله عن مواعيدك أو أوراقك أو إرشادات الزيارة ويرد فوراً بنفس لغتك.'
                    : 'Fluent in both Arabic and English — ask about your appointments, required documents, or instructions and get answers instantly.',
                },
              ].map((f) => (
                <div
                  key={f.title}
                  className={cn(
                    'group rounded-3xl border p-5 transition-all duration-300 hover:-translate-y-1',
                    isDark ? 'border-white/10 bg-white/[0.03] hover:border-teal-400/30' : 'border-slate-200/80 bg-white/80 hover:border-teal-500/40'
                  )}
                >
                  <span className={cn('flex h-11 w-11 items-center justify-center rounded-2xl transition-transform duration-300 group-hover:scale-110', f.tint)}>
                    <f.icon size={20} />
                  </span>
                  <h3 className="mt-3.5 text-sm font-black">{f.title}</h3>
                  <p className={cn('mt-1.5 text-xs leading-relaxed', isDark ? 'text-slate-400' : 'text-slate-600')}>
                    {f.desc}
                  </p>
                </div>
              ))}
            </div>

            {/* Mini journey: 3 steps */}
            <div className="glass-02 mt-8 flex flex-col items-center justify-between gap-4 rounded-3xl px-6 py-6 sm:flex-row sm:gap-2">
              {[
                {
                  icon: IconCalendarPlus,
                  step: isAr ? '١. احجز' : '1. Book',
                  desc: isAr ? 'اختار الطبيب والوقت' : 'Pick doctor & time',
                },
                {
                  icon: IconBell,
                  step: isAr ? '٢. جهّز نفسك' : '2. Get ready',
                  desc: isAr ? 'تنبيه يوصلك وقت التحرك' : 'A nudge when to leave',
                },
                {
                  icon: IconList,
                  step: isAr ? '٣. تابع دورك' : '3. Follow your turn',
                  desc: isAr ? 'وادخل الكشف في وقتك' : 'Walk in right on time',
                },
              ].map((s, i) => (
                <div key={s.step} className="flex flex-1 items-center gap-3">
                  <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-2xl bg-teal-500/10 text-teal-600 dark:text-teal-300">
                    <s.icon size={18} />
                  </span>
                  <div className="min-w-0">
                    <p className="text-xs font-black">{s.step}</p>
                    <p className={cn('truncate text-[11px]', isDark ? 'text-slate-400' : 'text-slate-500')}>{s.desc}</p>
                  </div>
                  {i < 2 && (
                    <IconArrowRight size={16} className="mx-2 hidden shrink-0 opacity-30 rtl:rotate-180 sm:block" aria-hidden="true" />
                  )}
                </div>
              ))}
            </div>

            {/* Patient CTA */}
            <div className="mt-8 text-center">
              {!user && (
                <a
                  href="/app/#/register"
                  className="inline-flex items-center gap-2 rounded-full bg-gradient-to-r from-teal-500 to-cyan-500 px-7 py-3.5 text-sm font-black text-slate-950 shadow-glow-lg transition-all hover:brightness-110 active:scale-95"
                >
                  {isAr ? 'اعمل حسابك المجاني' : 'Create your free account'}
                  <IconArrowRight size={16} className="rtl:rotate-180" />
                </a>
              )}
              <p className={cn('mt-3 text-[11px]', isDark ? 'text-slate-500' : 'text-slate-400')}>
                {isAr ? 'أقل من دقيقة — ومن غير أي التزام.' : 'Under a minute — no commitment.'}
              </p>
            </div>
          </div>
        </section>

        {/* ============================================================= */}
        {/* 3. FOR HOSPITALS — bento "one system"                         */}
        {/* ============================================================= */}
        <section id="for-hospitals" className="scroll-mt-24 py-16 sm:py-20 lg:py-24">
          <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
            {/* Section heading */}
            <div className="mx-auto max-w-2xl text-center">
              <span
                className={cn(
                  'inline-flex items-center gap-1.5 rounded-full px-3.5 py-1 text-[11px] font-bold',
                  isDark ? 'bg-teal-500/10 text-teal-400' : 'bg-teal-500/10 text-teal-700'
                )}
              >
                <IconSparkles size={12} />
                {isAr ? 'للمستشفيات وفريق العمل' : 'For hospitals & teams'}
              </span>
              <h2 className={cn('mt-4 text-2xl font-black tracking-tight sm:text-3xl lg:text-4xl', isDark ? 'text-white' : 'text-slate-900')}>
                {isAr ? 'وجوه المستشفى… منظومة واحدة متكاملة رابطة كل الأقسام لحظياً' : 'Inside the hospital, everything runs as one'}
              </h2>
              <p className={cn('mt-3 text-sm leading-relaxed sm:text-base', isDark ? 'text-slate-400' : 'text-slate-600')}>
                {isAr
                  ? 'نفس المنظومة اللي بتريّح المريض، هي اللي بتدير المستشفى بكل تفاصيله: استقبال سريع، تنسيق بين الأطباء والتمريض، وغرفة تحكم لحظية للإدارة.'
                  : 'The same system that comforts patients runs the whole hospital: reception, doctors, nursing, and management — on one live source of truth.'}
              </p>
            </div>

            {/* Bento grid */}
            <div className="mt-10 grid grid-cols-1 gap-4 sm:mt-12 lg:grid-cols-3">
              {/* AI assistant — wide feature card */}
              <BentoCard
                id="journey"
                className="scroll-mt-28 lg:col-span-2"
                icon={IconCpuChip}
                tint="bg-teal-500/10 text-teal-600 dark:text-teal-400"
                title={isAr ? 'مساعد ذكي يفهم مرضاك' : 'An assistant that understands your patients'}
                desc={
                  isAr
                    ? 'ردود فورية مبنية على سياسات المستشفى — من الحجز والتعديل لحد الاستفسارات الطبية.'
                    : 'Instant, policy-grounded answers — from booking and rescheduling to medical questions.'
                }
              >
                <div className="flex h-full flex-col justify-end gap-2">
                  <div className="ms-auto max-w-[85%] rounded-2xl rounded-ee-md border border-teal-500/20 bg-teal-500/10 px-3.5 py-2">
                    <p dir="auto" className="text-xs font-semibold leading-relaxed sm:text-[13px]">
                      {isAr ? 'معادي بكرة الساعة كام؟' : 'What time is my appointment tomorrow?'}
                    </p>
                  </div>
                  <div
                    className={cn(
                      'me-auto max-w-[92%] rounded-2xl rounded-ss-md border px-3.5 py-2',
                      isDark ? 'border-white/10 bg-white/5' : 'border-slate-200 bg-white/80'
                    )}
                  >
                    <p dir="auto" className="text-xs leading-relaxed sm:text-[13px]">
                      {isAr
                        ? 'معادك بكرة ١١:٠٠ ص مع د. أحمد حسن في عيادة القلب، دورك A-42. تحب أفعّلك تذكير بالموعد؟'
                        : 'Tomorrow at 11:00 AM with Dr. Ahmed — Cardiology, ticket A-42. Want a reminder?'}
                    </p>
                    <div className="mt-1.5 flex items-center gap-1" aria-hidden="true">
                      {[0, 1, 2].map((i) => (
                        <span
                          key={i}
                          className="h-1 w-1 rounded-full bg-teal-500 animate-typing-dot"
                          style={{ animationDelay: `${i * 200}ms` }}
                        />
                      ))}
                    </div>
                  </div>
                </div>
              </BentoCard>

              {/* Live queue */}
              <BentoCard
                icon={IconClock}
                tint="bg-amber-500/10 text-amber-600 dark:text-amber-400"
                title={isAr ? 'طابور لحظي بلا زحمة' : 'A live queue, no crowds'}
                desc={
                  isAr
                    ? 'المريض يتابع دوره من موبايله، والاستقبال يدير التدفق بضغطة.'
                    : 'Patients follow their turn from their phone; reception steers the flow.'
                }
              >
                <div className="space-y-1.5">
                  {[
                    { no: 'A-42', t: isAr ? 'الآن' : 'Now', hot: true },
                    { no: 'A-43', t: isAr ? 'التالي' : 'Next', hot: false },
                    { no: 'A-44', t: isAr ? 'بعد ١٥ د' : 'In ~15 min', hot: false },
                  ].map((r) => (
                    <div
                      key={r.no}
                      className={cn(
                        'flex items-center justify-between rounded-xl px-2.5 py-1.5 text-xs',
                        r.hot
                          ? 'bg-teal-500/10 font-black text-teal-700 dark:text-teal-300'
                          : cn('glass-01 font-bold', isDark ? 'text-slate-300' : 'text-slate-600')
                      )}
                    >
                      <span className="font-mono">{r.no}</span>
                      <span className="text-[10px] font-bold opacity-80">{r.t}</span>
                    </div>
                  ))}
                </div>
              </BentoCard>

              {/* Smart booking */}
              <BentoCard
                icon={IconCalendarPlus}
                tint="bg-blue-500/10 text-blue-600 dark:text-blue-400"
                title={isAr ? 'حجز ذكي في ثوانٍ' : 'Smart booking in seconds'}
                desc={
                  isAr
                    ? 'أقرب موعد متاح بيتقترح تلقائياً حسب التخصص والطبيب.'
                    : 'The nearest open slot is suggested automatically by specialty and doctor.'
                }
              >
                <div>
                  <p className={cn('text-[10px] font-bold', isDark ? 'text-slate-400' : 'text-slate-500')}>
                    {isAr ? 'أقرب المواعيد — عيادة القلب' : 'Nearest slots — Cardiology'}
                  </p>
                  <div className="mt-2.5 flex flex-wrap gap-1.5">
                    <span
                      className={cn(
                        'rounded-full border px-3 py-1.5 text-[11px] font-bold',
                        isDark ? 'border-white/10 text-slate-300' : 'border-slate-300 text-slate-600'
                      )}
                    >
                      {isAr ? '١٠:٣٠ ص' : '10:30 AM'}
                    </span>
                    <span className="rounded-full bg-gradient-to-r from-teal-500 to-cyan-500 px-3 py-1.5 text-[11px] font-black text-slate-950 shadow-glow">
                      {isAr ? '١١:٠٠ ص ✓' : '11:00 AM ✓'}
                    </span>
                    <span
                      className={cn(
                        'rounded-full border px-3 py-1.5 text-[11px] font-bold',
                        isDark ? 'border-white/10 text-slate-300' : 'border-slate-300 text-slate-600'
                      )}
                    >
                      {isAr ? '١٢:٠٠ م' : '12:00 PM'}
                    </span>
                  </div>
                </div>
              </BentoCard>

              {/* Forecasts & bottlenecks */}
              <BentoCard
                icon={IconTrendingUp}
                tint="bg-cyan-500/10 text-cyan-600 dark:text-cyan-400"
                title={isAr ? 'توقعات تسبق الزحمة' : 'Forecasts that outrun crowds'}
                desc={
                  isAr
                    ? 'اكشف ذروة الاستقبال وزحمة الأقسام قبل ما تحصل واتصرّف بدري.'
                    : 'Spot admission peaks and department bottlenecks before they happen.'
                }
              >
                <div>
                  <div className="flex h-14 items-end gap-1" aria-hidden="true">
                    {SPARK_BARS.map((h, i) => (
                      <span
                        key={i}
                        style={{ height: `${h}%` }}
                        className={cn(
                          'flex-1 rounded-t-sm',
                          i >= SPARK_BARS.length - 3
                            ? 'bg-gradient-to-t from-teal-500 to-cyan-400'
                            : isDark
                              ? 'bg-slate-700/70'
                              : 'bg-slate-300/80'
                        )}
                      />
                    ))}
                  </div>
                  <div className="mt-2 flex items-center justify-between">
                    <span className="rounded-full bg-teal-500/10 px-2.5 py-0.5 text-[10px] font-bold text-teal-700 dark:text-teal-300">
                      {isAr ? 'الذروة ٤:٠٠ م' : 'Peak 4:00 PM'}
                    </span>
                    <span className={cn('text-[10px]', isDark ? 'text-slate-500' : 'text-slate-400')}>
                      {isAr ? 'تجهيز مبكر تلقائي' : 'Auto pre-staffing'}
                    </span>
                  </div>
                </div>
              </BentoCard>

              {/* Multi-hospital governance */}
              <BentoCard
                icon={IconShield}
                tint="bg-violet-500/10 text-violet-600 dark:text-violet-400"
                title={isAr ? 'حوكمة لكل مستشفياتك' : 'Governance across your hospitals'}
                desc={
                  isAr
                    ? 'شبكة كاملة من المستشفيات بصلاحيات دقيقة لكل دور وسياسات موحدة.'
                    : 'A full hospital network with granular per-role permissions and unified policies.'
                }
              >
                <div className="flex flex-wrap gap-1.5">
                  {(isAr
                    ? ['مدير مستشفى', 'مدير قسم', 'استقبال', 'إدارة النظام']
                    : ['Hospital admin', 'Dept. manager', 'Reception', 'System admin']
                  ).map((r) => (
                    <span
                      key={r}
                      className={cn(
                        'glass-01 rounded-full px-2.5 py-1 text-[10px] font-bold',
                        isDark ? 'text-slate-300' : 'text-slate-600'
                      )}
                    >
                      {r}
                    </span>
                  ))}
                </div>
              </BentoCard>

              {/* Bilingual RTL — slim full-width card */}
              <BentoCard
                className="lg:col-span-3"
                icon={IconGlobe}
                tint="bg-emerald-500/10 text-emerald-600 dark:text-emerald-400"
                title={isAr ? 'ثنائي اللغة بطلاقة — عربي وإنجليزي' : 'Natively Bilingual — Arabic & English'}
                desc={
                  isAr
                    ? 'تجربة متكاملة تدعم اللغتين على قدم المساواة، مع واجهة ذكية متناسقة لليمين واليسار (RTL/LTR).'
                    : 'A unified platform supporting Arabic and English equally, with native RTL and LTR interfaces.'
                }
              >
                <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-end">
                  <div className="flex items-center gap-1.5">
                    <span className="rounded-full bg-gradient-to-r from-teal-500 to-cyan-500 px-3 py-1 text-[11px] font-black text-slate-950">
                      عربي
                    </span>
                    <span
                      className={cn(
                        'rounded-full border px-3 py-1 text-[11px] font-bold',
                        isDark ? 'border-white/15 text-slate-300' : 'border-slate-300 text-slate-600'
                      )}
                    >
                      EN
                    </span>
                  </div>
                  <div
                    className={cn(
                      'rounded-2xl border px-3.5 py-2 sm:max-w-xs',
                      isDark ? 'border-white/10 bg-white/5' : 'border-slate-200 bg-white/80'
                    )}
                  >
                    <p dir="auto" className="text-xs font-semibold">
                      {isAr ? '«مرحباً! أقدر أساعدك إزاي؟»' : '“Hello! How can I help you?”'}
                    </p>
                  </div>
                </div>
              </BentoCard>
            </div>
          </div>
        </section>

        {/* ============================================================= */}
        {/* 4. ROLES — "A space for every role"                           */}
        {/* ============================================================= */}
        <section id="roles" className="scroll-mt-24 pb-16 sm:pb-20 lg:pb-24">
          <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
            <div className="mx-auto max-w-2xl text-center">
              <span
                className={cn(
                  'inline-flex items-center gap-1.5 rounded-full px-3.5 py-1 text-[11px] font-bold',
                  isDark ? 'bg-cyan-500/10 text-cyan-400' : 'bg-cyan-500/10 text-cyan-700'
                )}
              >
                <IconUsers size={12} />
                {isAr ? 'مساحة لكل دور' : 'A space for every role'}
              </span>
              <h2 className={cn('mt-4 text-2xl font-black tracking-tight sm:text-3xl lg:text-4xl', isDark ? 'text-white' : 'text-slate-900')}>
                {isAr ? 'سبعة أدوار، تجربة مصممة لكل واحد فيهم' : 'Seven roles, each with an experience built for it'}
              </h2>
              <p className={cn('mt-3 text-sm leading-relaxed sm:text-base', isDark ? 'text-slate-400' : 'text-slate-600')}>
                {isAr
                  ? 'جرّب أي حساب تجريبي فوراً بضغطة واحدة — من غير تسجيل.'
                  : 'Try any demo account instantly with one click — no sign-up needed.'}
              </p>
            </div>

            <div className="mx-auto mt-10 max-w-3xl space-y-2.5 sm:mt-12">
              {ROLES_DATA.map((r) => (
                <div
                  key={r.role}
                  className={cn(
                    'glass-01 flex items-center gap-3 rounded-2xl p-3 transition-all sm:gap-4 sm:p-4',
                    'hover:-translate-y-0.5 hover:shadow-lg'
                  )}
                >
                  <span className={cn('flex h-10 w-10 shrink-0 items-center justify-center rounded-xl sm:h-11 sm:w-11', r.tint)}>
                    <r.icon size={19} />
                  </span>

                  <div className="min-w-0 flex-1">
                    <p className="truncate text-sm font-black sm:text-base">
                      {isAr ? r.nameAr : r.nameEn}
                    </p>
                    <p className={cn('truncate text-xs', isDark ? 'text-slate-400' : 'text-slate-500')}>
                      {isAr ? r.descAr : r.descEn}
                    </p>
                  </div>

                  {r.demoEmail ? (
                    <Button
                      size="sm"
                      variant="subtle"
                      loading={loggingInRole === r.role}
                      onClick={() => handleRoleDemoLogin(r)}
                      className="shrink-0 rounded-full px-3.5 text-[11px] font-extrabold"
                    >
                      {isAr ? 'تجربة' : 'Try it'}
                    </Button>
                  ) : (
                    <a
                      href="/app/#/login"
                      className={cn(
                        'flex shrink-0 items-center gap-1 rounded-full border px-3.5 py-2 text-[11px] font-extrabold transition-all active:scale-95',
                        isDark
                          ? 'border-white/15 text-slate-200 hover:bg-white/10'
                          : 'border-slate-300 bg-white/70 text-slate-700 hover:bg-white'
                      )}
                    >
                      {isAr ? 'دخول' : 'Sign in'}
                      <IconArrowRight size={13} className="rtl:rotate-180 opacity-70" />
                    </a>
                  )}
                </div>
              ))}
            </div>
          </div>
        </section>

        {/* ============================================================= */}
        {/* 5. AI LANGUAGE — same language in, same language out          */}
        {/* ============================================================= */}
        <section id="ai-safety" className="scroll-mt-24 pb-16 sm:pb-20 lg:pb-24">
          <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
            <div className="glass-03 overflow-hidden rounded-[2rem] p-6 sm:p-8 lg:p-10">
              <div className="grid items-center gap-8 lg:grid-cols-2 lg:gap-10">
                {/* Copy */}
                <div className="min-w-0">
                  <span
                    className={cn(
                      'inline-flex items-center gap-1.5 rounded-full px-3.5 py-1 text-[11px] font-bold',
                      isDark ? 'bg-teal-500/10 text-teal-400' : 'bg-teal-500/10 text-teal-700'
                    )}
                  >
                    <IconSparkles size={12} />
                    {isAr ? 'ذكاء اصطناعي ثنائي اللغة' : 'Bilingual Intelligence'}
                  </span>
                  <h2 className={cn('mt-4 text-xl font-black tracking-tight sm:text-2xl lg:text-3xl', isDark ? 'text-white' : 'text-slate-900')}>
                    {isAr ? 'يفهمك ويتحدث بلغتك — عربي أو إنجليزي' : 'Speaks Your Language — Arabic or English'}
                  </h2>
                  <p className={cn('mt-3 text-sm leading-relaxed sm:text-base', isDark ? 'text-slate-400' : 'text-slate-600')}>
                    {isAr
                      ? 'سواء تواصلت بالعربية أو بالإنجليزية، النظام يدرك المصطلحات الطبية بدقة متناهية ويرد عليك فوراً بنفس لغتك.'
                      : 'Whether you interact in Arabic or English, the AI understands clinical context and replies fluently in the same language.'}
                  </p>
                </div>

                {/* Bubble pairs */}
                <div className="grid min-w-0 gap-3 sm:grid-cols-2">
                  {/* Arabic pair */}
                  <div className="glass-01 flex flex-col gap-2 rounded-2xl p-3">
                    <p className="rounded-2xl rounded-ee-md bg-teal-500/15 px-3 py-1.5 text-[11px] font-bold leading-relaxed" dir="auto">
                      ممكن أنقل معاد يوم السبت؟
                    </p>
                    <p
                      className={cn(
                        'rounded-2xl rounded-ss-md px-3 py-1.5 text-[11px] leading-relaxed',
                        isDark ? 'bg-white/5' : 'bg-white/90'
                      )}
                      dir="auto"
                    >
                      أكيد — نُقل معادك للسبت ١٠:٣٠ ص، وهيبعتلك تأكيد حالاً.
                    </p>
                    <span className="mt-auto pt-1 text-[10px] font-black text-teal-600 dark:text-teal-400">
                      {isAr ? 'عربي ← عربي' : 'Arabic → Arabic'}
                    </span>
                  </div>

                  {/* English pair */}
                  <div className="glass-01 flex flex-col gap-2 rounded-2xl p-3">
                    <p className="rounded-2xl rounded-ee-md bg-teal-500/15 px-3 py-1.5 text-[11px] font-bold leading-relaxed" dir="auto">
                      Can I move my appointment to Saturday?
                    </p>
                    <p
                      className={cn(
                        'rounded-2xl rounded-ss-md px-3 py-1.5 text-[11px] leading-relaxed',
                        isDark ? 'bg-white/5' : 'bg-white/90'
                      )}
                      dir="auto"
                    >
                      Done — moved to Saturday, 10:30 AM. A confirmation is on its way.
                    </p>
                    <span className="mt-auto pt-1 text-[10px] font-black text-cyan-600 dark:text-cyan-400">
                      {isAr ? 'إنجليزي ← إنجليزي' : 'English → English'}
                    </span>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </section>

        {/* ============================================================= */}
        {/* 6. CLOSING CTA                                                */}
        {/* ============================================================= */}
        <section id="impact" className="scroll-mt-24 pb-20 sm:pb-24 lg:pb-28">
          <div className="mx-auto max-w-5xl px-4 sm:px-6 lg:px-8">
            <div className="glass-04 shadow-command-center relative overflow-hidden rounded-[2.5rem] px-6 py-14 text-center sm:px-12 sm:py-16">
              {/* Ambient orbs inside the panel */}
              <div aria-hidden="true" className="pointer-events-none absolute inset-0">
                <div className="brand-orb -top-20 start-[12%] h-64 w-64 bg-teal-400/25" />
                <div className="brand-orb -bottom-24 end-[8%] h-72 w-72 bg-cyan-400/20" />
              </div>

              <div className="relative">
                <div className="mx-auto flex w-fit items-center justify-center">
                  <PulseOpsMark size={40} />
                </div>
                <h2 className={cn('mt-5 text-2xl font-black tracking-tight sm:text-3xl lg:text-4xl', isDark ? 'text-white' : 'text-slate-900')}>
                  {isAr ? 'جاهز تخلي مستشفاك يشتغل بذكاء؟' : 'Ready to run your hospital intelligently?'}
                </h2>
                <p className={cn('mx-auto mt-3 max-w-xl text-sm leading-relaxed sm:text-base', isDark ? 'text-slate-400' : 'text-slate-600')}>
                  {isAr
                    ? 'أنشئ حسابك مجاناً خلال دقائق، أو كلّمنا ونرتّبلك جلسة تعريفية كاملة مع فريق المنصة.'
                    : 'Create a free account in minutes, or reach out and we’ll set up a full walkthrough with our team.'}
                </p>

                <div className="mt-8 flex flex-wrap items-center justify-center gap-3">
                  {user ? (
                    <a href="/app/#/dashboard">
                      <Button
                        size="lg"
                        className="rounded-full bg-gradient-to-r from-teal-500 to-cyan-500 px-7 py-3.5 text-sm font-extrabold text-slate-950 shadow-glow hover:brightness-110 active:scale-95 transition-all"
                      >
                        {isAr ? 'لوحة التحكم' : 'Dashboard'} →
                      </Button>
                    </a>
                  ) : (
                    <>
                      <a href="/app/#/register">
                        <Button
                          size="lg"
                          className="rounded-full bg-gradient-to-r from-teal-400 via-cyan-500 to-blue-500 px-7 py-3.5 text-sm font-extrabold text-slate-950 shadow-glow-lg hover:brightness-110 active:scale-95 transition-all"
                        >
                          {isAr ? 'أنشئ حسابك مجاناً' : 'Create your free account'} →
                        </Button>
                      </a>
                      <a
                        href="/app/#/login"
                        className={cn(
                          'inline-flex items-center rounded-full border px-6 py-3 text-xs font-bold transition-all active:scale-95 sm:text-sm',
                          isDark
                            ? 'border-white/15 bg-white/5 text-slate-100 hover:bg-white/10 hover:border-white/30'
                            : 'border-slate-300 bg-white/80 text-slate-800 hover:bg-white shadow-sm'
                        )}
                      >
                        {isAr ? 'تسجيل الدخول' : 'Sign In'}
                      </a>
                    </>
                  )}
                  <Link
                    to="/contact"
                    className={cn(
                      'inline-flex items-center rounded-full border px-6 py-3 text-xs font-bold transition-all active:scale-95 sm:text-sm',
                      isDark
                        ? 'border-white/15 bg-white/5 text-slate-100 hover:bg-white/10 hover:border-white/30'
                        : 'border-slate-300 bg-white/80 text-slate-800 hover:bg-white shadow-sm'
                    )}
                  >
                    {isAr ? 'تواصل معنا' : 'Contact us'}
                  </Link>
                </div>

                {!user && (
                  <p className={cn('mt-5 text-[11px]', isDark ? 'text-slate-500' : 'text-slate-400')}>
                    {isAr ? 'عاوين تجرب الأول؟ ' : 'Want to try first? '}
                    <a href="#roles" className="font-bold text-teal-600 underline-offset-2 hover:underline dark:text-teal-400">
                      {isAr ? 'جرّب حساباً تجريبياً من قسم الأدوار' : 'Try a demo account from the roles section'}
                    </a>
                  </p>
                )}
              </div>
            </div>
          </div>
        </section>
      </main>

      {/* ============================================================= */}
      {/* 7. FOOTER — minimal single row                                */}
      {/* ============================================================= */}
      <footer id="about" className="relative z-10 scroll-mt-24 border-t border-slate-200/70 dark:border-white/5">
        <div className="mx-auto flex max-w-7xl flex-col items-center justify-between gap-4 px-4 py-8 sm:flex-row sm:px-6 lg:px-8">
          <Link to="/" className="flex shrink-0 items-center gap-2 transition-transform hover:scale-105">
            <PulseOpsLogo size="sm" theme={isDark ? 'dark' : 'light'} showSubtitle={false} />
          </Link>

          <nav className="flex flex-wrap items-center justify-center gap-x-5 gap-y-2 text-xs font-semibold">
            {[
              { to: '/about', labelAr: 'من نحن', labelEn: 'About' },
              { to: '/contact', labelAr: 'تواصل', labelEn: 'Contact' },
              { to: '/privacy', labelAr: 'الخصوصية', labelEn: 'Privacy' },
              { to: '/terms', labelAr: 'الشروط', labelEn: 'Terms' },
              { to: '/help', labelAr: 'الدعم', labelEn: 'Support' },
            ].map((l) => (
              <Link
                key={l.to}
                to={l.to}
                className={cn(
                  'transition-colors',
                  isDark ? 'text-slate-400 hover:text-teal-400' : 'text-slate-500 hover:text-teal-600'
                )}
              >
                {isAr ? l.labelAr : l.labelEn}
              </Link>
            ))}
          </nav>

          <p className={cn('shrink-0 text-[11px]', isDark ? 'text-slate-500' : 'text-slate-400')}>
            © 2026 PulseOps
          </p>
        </div>
      </footer>
    </div>
  );
}

/* ------------------------------------------------------------------ */
/*  Bento card shell — icon, title, one-liner, optional mock content  */
/* ------------------------------------------------------------------ */

interface BentoCardProps {
  id?: string;
  className?: string;
  icon: React.ComponentType<{ size?: number; className?: string }>;
  tint: string;
  title: string;
  desc: string;
  children?: React.ReactNode;
}

function BentoCard({ id, className, icon: Icon, tint, title, desc, children }: BentoCardProps) {
  return (
    <div
      id={id}
      className={cn(
        'glass-02 relative flex min-w-0 flex-col overflow-hidden rounded-3xl p-5 transition-all sm:p-6',
        'hover:-translate-y-1 hover:shadow-xl',
        className
      )}
    >
      <div className="flex items-center gap-3">
        <span className={cn('flex h-10 w-10 shrink-0 items-center justify-center rounded-xl', tint)}>
          <Icon size={18} />
        </span>
        <h3 className="min-w-0 text-sm font-black leading-snug sm:text-base">{title}</h3>
      </div>
      <p className="mt-2.5 text-xs leading-relaxed text-slate-500 sm:text-[13px] dark:text-slate-400">
        {desc}
      </p>
      {children && <div className="mt-4 flex-1">{children}</div>}
    </div>
  );
}
