import { useMutation } from '@tanstack/react-query';
import { useState } from 'react';
import { Link, useLocation, useNavigate } from 'react-router-dom';
import { useAuth } from '@/auth/AuthContext';
import { useLang } from '@/i18n';
import { useTheme } from '@/theme/ThemeContext';
import type { Role } from '@/types/api';
import {
  IconBarChart,
  IconEye,
  IconEyeOff,
  IconHeart,
  IconLock,
  IconMail,
  IconServer,
  IconSettings,
  IconShield,
  IconStethoscope,
  IconUser,
  IconUsers,
  IconZap,
} from '@/components/ui/icons';
import { LanguageSwitcher } from '@/components/LanguageSwitcher';
import { ThemeToggle } from '@/components/ThemeToggle';
import { PulseOpsLogo, PulseOpsMark } from '@/components/brand/PulseOpsLogo';
import { Button } from '@/components/ui/Button';
import { useToast } from '@/components/ui/Toast';
import { cn } from '@/lib/utils';

export const ROLE_PRESETS: Array<{
  role: Role;
  email: string;
  nameAr: string;
  nameEn: string;
  labelAr: string;
  labelEn: string;
  icon: React.ComponentType<{ size?: number; className?: string }>;
  tagAr: string;
  tagEn: string;
}> = [
  {
    role: 'PATIENT',
    email: 'patient.sara@pulseops.dev',
    nameAr: 'سارة مصطفى',
    nameEn: 'Sara Mostafa',
    labelAr: 'مريض',
    labelEn: 'Patient',
    icon: IconUser,
    tagAr: 'حجز ودور مباشر',
    tagEn: 'Booking & Queue',
  },
  {
    role: 'DOCTOR',
    email: 'doctor.ahmed@pulseops.dev',
    nameAr: 'د. أحمد حسن',
    nameEn: 'Dr. Ahmed Hassan',
    labelAr: 'طبيب',
    labelEn: 'Doctor',
    icon: IconStethoscope,
    tagAr: 'عيادات واستدعاء',
    tagEn: 'Clinics & Calling',
  },
  {
    role: 'NURSE',
    email: 'nurse.huda@pulseops.dev',
    nameAr: 'هدى مصطفى',
    nameEn: 'Huda Mostafa',
    labelAr: 'تمريض',
    labelEn: 'Nurse',
    icon: IconHeart,
    tagAr: 'وصول وتدفق المرضى',
    tagEn: 'Arrivals & Vitals',
  },
  {
    role: 'RECEPTIONIST',
    email: 'reception.karim@pulseops.dev',
    nameAr: 'كريم محمود',
    nameEn: 'Karim Mahmoud',
    labelAr: 'استقبال',
    labelEn: 'Reception',
    icon: IconUsers,
    tagAr: 'تسجيل وفوري',
    tagEn: 'Desk & Walk-ins',
  },
  {
    role: 'DEPARTMENT_MANAGER',
    email: 'manager.cardio.alshifa@pulseops.dev',
    nameAr: 'د. طارق كامل',
    nameEn: 'Dr. Tarek Kamel',
    labelAr: 'مدير قسم',
    labelEn: 'Dept Mgr',
    icon: IconBarChart,
    tagAr: 'اختناقات وتوقعات',
    tagEn: 'Bottlenecks & Load',
  },
  {
    role: 'HOSPITAL_ADMIN',
    email: 'admin.alshifa@pulseops.dev',
    nameAr: 'أ. د. تامر الشناوي',
    nameEn: 'Dr. Tamer El-Shennawy',
    labelAr: 'مدير مستشفى',
    labelEn: 'Hospital',
    icon: IconSettings,
    tagAr: 'تشغيل المستشفى بالكامل',
    tagEn: 'Operations & Control',
  },
  {
    role: 'SYSTEM_ADMIN',
    email: 'sysadmin@pulseops.dev',
    nameAr: 'م. يحيى زكريا',
    nameEn: 'Eng. Yehia Zakaria',
    labelAr: 'إدارة النظام',
    labelEn: 'Sys Admin',
    icon: IconServer,
    tagAr: 'المنصة والسحابة 24/7',
    tagEn: 'Cloud & Telemetry',
  },
];

export default function Login() {
  const { login } = useAuth();
  const { lang } = useLang();
  const { isDark } = useTheme();
  const navigate = useNavigate();
  const location = useLocation();
  const toast = useToast();

  const isAr = lang === 'ar';

  const [selectedRole, setSelectedRole] = useState<Role>('PATIENT');
  const [email, setEmail] = useState('patient.sara@pulseops.dev');
  const [password, setPassword] = useState('Password@123!');
  const [rememberMe, setRememberMe] = useState(true);
  const [showPassword, setShowPassword] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const from = (location.state as { from?: string } | undefined)?.from || '/';

  const activePreset = ROLE_PRESETS.find((p) => p.role === selectedRole) || ROLE_PRESETS[0];

  const handleSelectRole = (preset: (typeof ROLE_PRESETS)[0]) => {
    setSelectedRole(preset.role);
    setEmail(preset.email);
    setPassword('Password@123!');
    setError(null);
  };

  const loginMutation = useMutation({
    mutationFn: (targetEmail?: string) => login((targetEmail || email).trim(), password),
    onSuccess: () => {
      toast.success(isAr ? 'تم تسجيل الدخول بنجاح!' : 'Signed in successfully!');
      navigate(from, { replace: true });
    },
    onError: (e: any) => {
      setError(e?.message || (isAr ? 'بيانات الدخول غير صحيحة، يرجى التأكد' : 'Invalid email or password'));
    },
  });

  const handleInstantDemoLogin = (preset: (typeof ROLE_PRESETS)[0]) => {
    handleSelectRole(preset);
    loginMutation.mutate(preset.email);
  };

  const handleSocialMock = (provider: string) => {
    toast.info(isAr ? `جاري المتابعة عبر ${provider}...` : `Continuing with ${provider}...`);
    setTimeout(async () => {
      try {
        await login(email, 'Password@123!');
        toast.success(isAr ? `تم الاتصال بنجاح عبر ${provider}` : `Connected via ${provider}`);
        navigate(from, { replace: true });
      } catch {
        setError(isAr ? 'فشل تسجيل الدخول' : 'Sign in failed');
      }
    }, 600);
  };

  return (
    <div className="relative min-h-screen bg-slate-50 text-slate-800 dark:bg-[#040813] dark:text-slate-100 flex flex-col justify-center p-3 sm:p-5 lg:py-6 lg:px-8 overflow-x-hidden font-sans transition-colors duration-200">
      {/* Pure CSS Futuristic Ambient Mesh Lighting (Adaptive Light/Dark) */}
      <div
        aria-hidden="true"
        className="pointer-events-none fixed inset-0 opacity-40 dark:opacity-30"
        style={{
          backgroundImage: isDark
            ? 'radial-gradient(circle at 15% 25%, rgba(20, 184, 166, 0.22) 0%, transparent 50%), radial-gradient(circle at 85% 75%, rgba(6, 182, 212, 0.20) 0%, transparent 50%), radial-gradient(circle at 50% 50%, rgba(59, 130, 246, 0.12) 0%, transparent 60%)'
            : 'radial-gradient(circle at 15% 25%, rgba(20, 184, 166, 0.12) 0%, transparent 50%), radial-gradient(circle at 85% 75%, rgba(6, 182, 212, 0.10) 0%, transparent 50%), radial-gradient(circle at 50% 50%, rgba(59, 130, 246, 0.06) 0%, transparent 60%)',
        }}
      />
      <div
        aria-hidden="true"
        className="pointer-events-none fixed inset-0 bg-[linear-gradient(to_right,#64748b12_1px,transparent_1px),linear-gradient(to_bottom,#64748b12_1px,transparent_1px)] dark:bg-[linear-gradient(to_right,#1f293710_1px,transparent_1px),linear-gradient(to_bottom,#1f293710_1px,transparent_1px)] bg-[size:4rem_4rem] [mask-image:radial-gradient(ellipse_60%_50%_at_50%_50%,#000_70%,transparent_100%)]"
      />

      {/* Main Container */}
      <div className="relative z-10 mx-auto w-full max-w-7xl min-w-0 px-1 sm:px-0">
        {/* Mobile-Only Top Navigation Bar (Shown on screens < lg) */}
        <div className="flex lg:hidden items-center justify-between w-full mb-3 px-1">
          <Link to="/" className="transition-transform hover:scale-105 shrink-0">
            <PulseOpsLogo size="sm" theme={isDark ? 'dark' : 'light'} showSubtitle={false} />
          </Link>
          <div className="flex items-center gap-1.5 sm:gap-2">
            <Link
              to="/"
              className="flex items-center gap-1 rounded-full border border-slate-300/80 bg-white/80 px-2.5 py-1 text-[11px] font-semibold text-slate-700 backdrop-blur-md hover:bg-slate-100 hover:text-slate-900 dark:border-white/15 dark:bg-slate-900/60 dark:text-slate-200 dark:hover:bg-white/10 dark:hover:text-white transition-all shadow-xs"
            >
              ← {isAr ? 'الرئيسية' : 'Home'}
            </Link>
            <LanguageSwitcher />
            <ThemeToggle />
          </div>
        </div>

        <div className="grid items-center gap-6 lg:grid-cols-12 lg:gap-12 w-full min-w-0">
          {/* Left Column: Brand Showcase & Illuminated Cross Monument (Visible on lg+) */}
          <div className="hidden lg:flex lg:col-span-6 flex-col justify-between space-y-8 min-w-0">
            <div>
              {/* Desktop Header Navigation */}
              <div className="flex items-center justify-between">
                <Link to="/" className="transition-transform hover:scale-105 shrink-0">
                  <PulseOpsLogo size="md" theme={isDark ? 'dark' : 'light'} showSubtitle={false} />
                </Link>
                <div className="flex items-center gap-2">
                  <Link
                    to="/"
                    className="flex items-center gap-1.5 rounded-full border border-slate-300/80 bg-white/80 px-3.5 py-1.5 text-xs font-semibold text-slate-700 backdrop-blur-md hover:bg-slate-100 hover:text-slate-900 dark:border-white/15 dark:bg-slate-900/60 dark:text-slate-200 dark:hover:bg-white/10 dark:hover:text-white transition-all shadow-xs"
                  >
                    ← {isAr ? 'الرئيسية' : 'Home'}
                  </Link>
                  <LanguageSwitcher />
                  <ThemeToggle />
                </div>
              </div>

              {/* Main Headline */}
              <h1 className="mt-6 text-3xl sm:text-4xl lg:text-5xl font-black text-slate-900 dark:text-white tracking-tight leading-[1.2]">
                {isAr ? (
                  <>
                    مرحباً بك مجدداً في <br />
                    <span className="bg-gradient-to-r from-teal-600 via-cyan-600 to-blue-600 dark:from-teal-400 dark:via-cyan-400 dark:to-blue-400 bg-clip-text text-transparent">
                      PulseOps
                    </span>
                  </>
                ) : (
                  <>
                    Welcome Back <br />
                    to <span className="bg-gradient-to-r from-teal-600 via-cyan-600 to-blue-600 dark:from-teal-400 dark:via-cyan-400 dark:to-blue-400 bg-clip-text text-transparent">PulseOps</span>
                  </>
                )}
              </h1>

              {/* Subtitle */}
              <p className="mt-2.5 text-xs sm:text-sm text-slate-600 dark:text-slate-300 leading-relaxed max-w-lg">
                {isAr
                  ? 'سجّل دخولك لمتابعة إدارة رعاية صحية أذكى وأكثر تطوراً — منظومة موحدة لجميع الأدوار.'
                  : 'Sign in to continue managing a healthier tomorrow — one intelligent operating system for all roles.'}
              </p>

              {/* 4 Feature Pills Dock */}
              <div className="mt-6 grid grid-cols-2 sm:grid-cols-4 gap-2.5 max-w-lg">
                <div className="rounded-2xl border border-slate-200/90 bg-white/85 p-3 text-center shadow-xs backdrop-blur-md dark:border-white/10 dark:bg-slate-900/60 transition-transform hover:-translate-y-0.5">
                  <span className="flex justify-center text-teal-600 dark:text-teal-400 mb-1">
                    <IconStethoscope size={20} />
                  </span>
                  <p className="text-[11px] font-bold text-slate-900 dark:text-white">{isAr ? 'تشغيل أذكى' : 'Smarter Operations'}</p>
                </div>
                <div className="rounded-2xl border border-slate-200/90 bg-white/85 p-3 text-center shadow-xs backdrop-blur-md dark:border-white/10 dark:bg-slate-900/60 transition-transform hover:-translate-y-0.5">
                  <span className="flex justify-center text-rose-500 mb-1">
                    <IconHeart size={20} />
                  </span>
                  <p className="text-[11px] font-bold text-slate-900 dark:text-white">{isAr ? 'رعاية أفضل' : 'Better Patient Care'}</p>
                </div>
                <div className="rounded-2xl border border-slate-200/90 bg-white/85 p-3 text-center shadow-xs backdrop-blur-md dark:border-white/10 dark:bg-slate-900/60 transition-transform hover:-translate-y-0.5">
                  <span className="flex justify-center text-cyan-500 mb-1">
                    <IconBarChart size={20} />
                  </span>
                  <p className="text-[11px] font-bold text-slate-900 dark:text-white">{isAr ? 'رؤى فورية' : 'Real-time Insights'}</p>
                </div>
                <div className="rounded-2xl border border-slate-200/90 bg-white/85 p-3 text-center shadow-xs backdrop-blur-md dark:border-white/10 dark:bg-slate-900/60 transition-transform hover:-translate-y-0.5">
                  <span className="flex justify-center text-indigo-500 mb-1">
                    <IconUsers size={20} />
                  </span>
                  <p className="text-[11px] font-bold text-slate-900 dark:text-white">{isAr ? 'أطقم متصلة' : 'Connected Teams'}</p>
                </div>
              </div>

              {/* Decorative Illuminated 3D Glass Cross Monument (Pure CSS) */}
              <div className="mt-6 flex items-center gap-5 rounded-3xl border border-teal-500/25 bg-gradient-to-r from-teal-50/80 via-white/80 to-cyan-50/80 dark:from-teal-950/40 dark:via-slate-900/60 dark:to-cyan-950/40 p-4 shadow-sm backdrop-blur-xl">
                <div className="flex h-16 w-16 shrink-0 items-center justify-center rounded-2xl border border-teal-500/30 bg-teal-500/10 shadow-[0_0_30px_rgba(20,184,166,0.25)]">
                  <PulseOpsMark size={36} className="animate-pulse-gentle" />
                </div>
                <div>
                  <p className="text-xs font-bold text-slate-900 dark:text-white">
                    {isAr ? 'منظومة واحدة، لخدمة الجميع.' : 'One Platform. Many People. A Healthier Tomorrow.'}
                  </p>
                  <p className="text-[11px] text-teal-600 dark:text-teal-400 mt-0.5 font-medium">
                    {isAr ? 'رعاية اليوم، لمستقبل أكثر صحة.' : 'Care Today • A Healthier Tomorrow'}
                  </p>
                </div>
              </div>
            </div>

            {/* Bottom mini stats */}
            <div className="flex items-center gap-3 pt-2 text-xs text-slate-500 dark:text-slate-400">
              <span className="flex items-center gap-1.5">
                <span className="h-2 w-2 rounded-full bg-emerald-500 animate-pulse" />
                {isAr ? 'الخدمة تعمل بكفاءة 99.9%' : 'System Operational 99.9%'}
              </span>
              <span>•</span>
              <Link to="/register" className="text-teal-600 hover:text-teal-700 dark:text-teal-400 dark:hover:text-teal-300 font-medium transition-colors">
                {isAr ? 'طلب حساب جديد' : 'New Account'}
              </Link>
            </div>
          </div>

          {/* Right Column: Liquid Glass Sign In Card */}
          <div className="w-full min-w-0 max-w-full lg:col-span-6 sm:max-w-xl mx-auto lg:max-w-none">
            <div className="relative w-full min-w-0 max-w-full overflow-hidden rounded-2xl sm:rounded-3xl border border-slate-200/90 bg-white/95 p-4 sm:p-6 lg:p-6 shadow-2xl backdrop-blur-2xl dark:border-white/20 dark:bg-slate-900/75 transition-colors duration-200">
              <div>
                <div className="flex items-center justify-between gap-2">
                  <h2 className="text-xl sm:text-2xl font-black text-slate-900 dark:text-white tracking-tight">
                    {isAr ? 'تسجيل الدخول' : 'Sign In'}
                  </h2>
                  <span className="rounded-full bg-teal-500/10 px-2.5 py-0.5 text-[10px] sm:text-[11px] font-bold text-teal-700 dark:text-teal-300 ring-1 ring-teal-500/20 shrink-0">
                    {isAr ? '٧ أدوار تجريبية' : '7 Demo Roles'}
                  </span>
                </div>
                <p className="mt-1 text-xs text-slate-500 dark:text-slate-300 leading-snug">
                  {isAr ? 'اختر دورك لتجربة المنظومة فوراً، أو أدخل بياناتك للدخول' : 'Choose any role for instant exploration, or enter your credentials'}
                </p>
              </div>

              {/* Error Message */}
              {error && (
                <div className="mt-3.5 rounded-xl border border-red-500/40 bg-red-50 dark:bg-red-950/40 p-2.5 text-xs text-red-700 dark:text-red-200 flex items-center gap-2">
                  <span>⚠️</span>
                  <span>{error}</span>
                </div>
              )}

              {/* 7-Role Quick Switcher Tabs (Fluid Horizontal Snap-Scroll on Mobile, Responsive Grid on Desktop) */}
              <div className="mt-4">
                <div className="p-1 rounded-2xl border border-slate-200 bg-slate-100/80 dark:border-white/10 dark:bg-slate-950/60">
                  <div className="flex overflow-x-auto no-scrollbar gap-1.5 p-0.5 sm:grid sm:grid-cols-7 sm:gap-1">
                    {ROLE_PRESETS.map((p) => {
                      const isActive = selectedRole === p.role;
                      return (
                        <button
                          key={p.role}
                          type="button"
                          onClick={() => handleSelectRole(p)}
                          className={cn(
                            'flex shrink-0 items-center gap-1.5 sm:flex-col sm:justify-center sm:gap-1 px-3 py-2 sm:px-1 sm:py-2.5 rounded-xl text-xs font-bold transition-all active:scale-95 whitespace-nowrap',
                            isActive
                              ? 'bg-gradient-to-tr from-cyan-500 to-teal-500 text-white shadow-md ring-1 ring-cyan-400'
                              : 'text-slate-600 hover:text-slate-900 hover:bg-white/60 dark:text-slate-400 dark:hover:text-white dark:hover:bg-white/5'
                          )}
                        >
                          <span className={cn('p-0.5 transition-colors shrink-0', isActive ? 'text-white' : 'text-slate-500 dark:text-slate-400')}>
                            <p.icon size={15} />
                          </span>
                          <span className="text-[11px] sm:text-[10px] leading-tight font-extrabold">
                            {isAr ? p.labelAr : p.labelEn}
                          </span>
                        </button>
                      );
                    })}
                  </div>
                </div>

                {/* Instant Persona Status Bar & 1-Click Login Action */}
                <div className="mt-2.5 flex flex-col sm:flex-row sm:items-center justify-between gap-2 p-2.5 rounded-xl bg-teal-500/10 border border-teal-500/20 text-xs">
                  <div className="min-w-0 flex items-center gap-2">
                    <span className="flex h-2 w-2 rounded-full bg-teal-500 animate-pulse shrink-0" />
                    <p className="text-[11px] font-bold text-teal-900 dark:text-teal-200 truncate">
                      {isAr
                        ? `${activePreset.nameAr} (${activePreset.labelAr}) • ${activePreset.tagAr}`
                        : `${activePreset.nameEn} (${activePreset.labelEn}) • ${activePreset.tagEn}`}
                    </p>
                  </div>
                  <Button
                    size="sm"
                    loading={loginMutation.isPending && email === activePreset.email}
                    onClick={() => handleInstantDemoLogin(activePreset)}
                    className="w-full sm:w-auto shrink-0 rounded-full bg-gradient-to-r from-teal-500 to-cyan-500 px-3.5 py-1 text-[11px] font-black text-slate-950 shadow-xs hover:brightness-105 active:scale-95"
                  >
                    <IconZap size={12} className="me-1 inline" />
                    {isAr ? 'دخول فوري ⚡' : 'Instant Demo ⚡'}
                  </Button>
                </div>
              </div>

              {/* Form */}
              <form
                onSubmit={(e) => {
                  e.preventDefault();
                  setError(null);
                  loginMutation.mutate();
                }}
                className="mt-3 space-y-3"
              >
                {/* Email Address */}
                <div>
                  <label className="block text-[11px] font-bold text-slate-700 dark:text-slate-300 mb-1">
                    {isAr ? 'البريد الإلكتروني' : 'Email address'}
                  </label>
                  <div className="relative">
                    <span className="absolute start-3 top-1/2 -translate-y-1/2 text-slate-400">
                      <IconMail size={16} />
                    </span>
                    <input
                      type="email"
                      required
                      value={email}
                      onChange={(e) => setEmail(e.target.value)}
                      placeholder="user@pulseops.dev"
                      className="w-full rounded-xl border border-slate-300/80 bg-slate-50/80 py-2 ps-9 pe-3 text-sm sm:text-xs text-slate-900 placeholder:text-slate-400 focus:border-teal-500 focus:bg-white focus:outline-none dark:border-white/15 dark:bg-slate-950/60 dark:text-white dark:placeholder:text-slate-500 dark:focus:border-cyan-400 transition-all"
                    />
                  </div>
                </div>

                {/* Password */}
                <div>
                  <div className="flex items-center justify-between mb-1">
                    <label className="text-[11px] font-bold text-slate-700 dark:text-slate-300">
                      {isAr ? 'كلمة المرور' : 'Password'}
                    </label>
                  </div>
                  <div className="relative">
                    <span className="absolute start-3 top-1/2 -translate-y-1/2 text-slate-400">
                      <IconLock size={16} />
                    </span>
                    <input
                      type={showPassword ? 'text' : 'password'}
                      required
                      value={password}
                      onChange={(e) => setPassword(e.target.value)}
                      placeholder="••••••••"
                      className="w-full rounded-xl border border-slate-300/80 bg-slate-50/80 py-2 ps-9 pe-9 text-sm sm:text-xs text-slate-900 placeholder:text-slate-400 focus:border-teal-500 focus:bg-white focus:outline-none dark:border-white/15 dark:bg-slate-950/60 dark:text-white dark:placeholder:text-slate-500 dark:focus:border-cyan-400 transition-all"
                    />
                    <button
                      type="button"
                      onClick={() => setShowPassword(!showPassword)}
                      className="absolute end-3 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-700 dark:hover:text-white p-1"
                    >
                      {showPassword ? <IconEyeOff size={16} /> : <IconEye size={16} />}
                    </button>
                  </div>
                </div>

                {/* Remember Me & Forgot Password */}
                <div className="flex flex-wrap items-center justify-between gap-2 text-xs pt-0.5">
                  <label className="flex items-center gap-2 cursor-pointer text-slate-600 dark:text-slate-300">
                    <input
                      type="checkbox"
                      checked={rememberMe}
                      onChange={(e) => setRememberMe(e.target.checked)}
                      className="rounded border-slate-300 text-teal-600 focus:ring-teal-500 dark:border-white/20 dark:bg-slate-950 dark:text-teal-500 dark:focus:ring-teal-400"
                    />
                    <span className="text-[11px] font-medium">{isAr ? 'تذكرني' : 'Remember me'}</span>
                  </label>

                  <Link
                    to="/forgot-password"
                    state={{ email: email.trim() }}
                    className="text-[11px] font-semibold text-teal-600 hover:text-teal-700 dark:text-cyan-400 dark:hover:text-cyan-300 hover:underline"
                  >
                    {isAr ? 'نسيت كلمة المرور؟' : 'Forgot password?'}
                  </Link>
                </div>

                {/* Submit Button */}
                <Button
                  type="submit"
                  loading={loginMutation.isPending}
                  className="w-full rounded-xl bg-gradient-to-r from-teal-500 via-cyan-500 to-blue-600 py-2.5 text-xs sm:text-sm font-black text-white shadow-[0_4px_18px_rgba(20,184,166,0.35)] hover:brightness-105 active:scale-95 transition-all mt-0.5"
                >
                  {isAr ? 'تسجيل الدخول' : 'Sign In'} →
                </Button>

                {/* Security Badge */}
                <p className="flex items-center justify-center gap-1.5 pt-0.5 text-[10px] font-medium text-slate-400 dark:text-slate-500">
                  <IconShield size={12} className="text-teal-500 dark:text-teal-400" />
                  {isAr ? 'جلسة مشفرة ومؤمنة بالكامل • PulseOps OS' : 'End-to-End Secure Session • PulseOps OS'}
                </p>
              </form>

              {/* Social Logins */}
              <div className="mt-3 text-center border-t border-slate-200 dark:border-white/10 pt-2.5">
                <p className="text-[10px] text-slate-500 dark:text-slate-400">{isAr ? 'أو المتابعة عبر' : 'Or continue with'}</p>
                <div className="mt-1.5 grid grid-cols-3 gap-2">
                  <button
                    type="button"
                    onClick={() => handleSocialMock('Google')}
                    className="flex items-center justify-center gap-1 sm:gap-1.5 rounded-xl border border-slate-200/90 bg-slate-50/80 py-1.5 px-1 text-[11px] sm:text-xs font-semibold text-slate-700 hover:bg-slate-100 dark:border-white/15 dark:bg-slate-950/60 dark:text-slate-200 dark:hover:bg-white/10 transition-all shadow-2xs"
                  >
                    <svg width="14" height="14" viewBox="0 0 24 24" className="shrink-0">
                      <path fill="#4285F4" d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z" />
                      <path fill="#34A853" d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z" />
                      <path fill="#FBBC05" d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.06H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.94l2.85-2.22.81-.63z" />
                      <path fill="#EA4335" d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.06l3.66 2.84c.87-2.6 3.3-4.52 6.16-4.52z" />
                    </svg>
                    <span className="truncate">Google</span>
                  </button>

                  <button
                    type="button"
                    onClick={() => handleSocialMock('Microsoft')}
                    className="flex items-center justify-center gap-1 sm:gap-1.5 rounded-xl border border-slate-200/90 bg-slate-50/80 py-1.5 px-1 text-[11px] sm:text-xs font-semibold text-slate-700 hover:bg-slate-100 dark:border-white/15 dark:bg-slate-950/60 dark:text-slate-200 dark:hover:bg-white/10 transition-all shadow-2xs"
                  >
                    <svg width="14" height="14" viewBox="0 0 24 24" className="shrink-0">
                      <path fill="#F25022" d="M1 1h10v10H1z" />
                      <path fill="#7FBA00" d="M13 1h10v10H13z" />
                      <path fill="#00A4EF" d="M1 13h10v10H1z" />
                      <path fill="#FFB900" d="M13 13h10v10H1z" />
                    </svg>
                    <span className="truncate">Microsoft</span>
                  </button>

                  <button
                    type="button"
                    onClick={() => handleSocialMock('Apple')}
                    className="flex items-center justify-center gap-1 sm:gap-1.5 rounded-xl border border-slate-200/90 bg-slate-50/80 py-1.5 px-1 text-[11px] sm:text-xs font-semibold text-slate-700 hover:bg-slate-100 dark:border-white/15 dark:bg-slate-950/60 dark:text-slate-200 dark:hover:bg-white/10 transition-all shadow-2xs"
                  >
                    <svg width="14" height="14" viewBox="0 0 24 24" fill="currentColor" className="shrink-0">
                      <path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.81-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M15.97 6.38c.62-.75 1.04-1.8 1.01-2.85-.9.04-1.99.6-2.64 1.36-.57.66-1.06 1.72-1.02 2.76 1 .08 2.03-.52 2.65-1.27z" />
                    </svg>
                    <span className="truncate">Apple</span>
                  </button>
                </div>
              </div>

              {/* Link to Register */}
              <p className="mt-3 text-center text-xs text-slate-500 dark:text-slate-400">
                {isAr ? 'ليس لديك حساب بعد؟' : "Don't have an account?"}{' '}
                <Link to="/register" className="font-bold text-teal-600 hover:text-teal-700 dark:text-cyan-400 dark:hover:text-cyan-300 hover:underline">
                  {isAr ? 'إنشاء حساب جديد' : 'Create one'}
                </Link>
              </p>
            </div>

            {/* Mobile Feature Pills Dock (Shown under card on screens < lg) */}
            <div className="lg:hidden mt-6 w-full min-w-0 max-w-full">
              <div className="grid grid-cols-2 gap-2 w-full min-w-0 max-w-full sm:max-w-md mx-auto">
                <div className="rounded-xl border border-slate-200/90 bg-white/85 p-2.5 text-center shadow-xs backdrop-blur-md dark:border-white/10 dark:bg-slate-900/60">
                  <span className="flex justify-center text-teal-600 dark:text-teal-400 mb-0.5">
                    <IconStethoscope size={18} />
                  </span>
                  <p className="text-[10px] font-bold text-slate-900 dark:text-white">{isAr ? 'تشغيل أذكى' : 'Smarter Ops'}</p>
                </div>
                <div className="rounded-xl border border-slate-200/90 bg-white/85 p-2.5 text-center shadow-xs backdrop-blur-md dark:border-white/10 dark:bg-slate-900/60">
                  <span className="flex justify-center text-rose-500 mb-0.5">
                    <IconHeart size={18} />
                  </span>
                  <p className="text-[10px] font-bold text-slate-900 dark:text-white">{isAr ? 'رعاية أفضل' : 'Better Care'}</p>
                </div>
                <div className="rounded-xl border border-slate-200/90 bg-white/85 p-2.5 text-center shadow-xs backdrop-blur-md dark:border-white/10 dark:bg-slate-900/60">
                  <span className="flex justify-center text-cyan-500 mb-0.5">
                    <IconBarChart size={18} />
                  </span>
                  <p className="text-[10px] font-bold text-slate-900 dark:text-white">{isAr ? 'رؤى فورية' : 'Insights'}</p>
                </div>
                <div className="rounded-xl border border-slate-200/90 bg-white/85 p-2.5 text-center shadow-xs backdrop-blur-md dark:border-white/10 dark:bg-slate-900/60">
                  <span className="flex justify-center text-indigo-500 mb-0.5">
                    <IconUsers size={18} />
                  </span>
                  <p className="text-[10px] font-bold text-slate-900 dark:text-white">{isAr ? 'أطقم متصلة' : 'Connected'}</p>
                </div>
              </div>

              {/* Bottom mini status for mobile */}
              <div className="flex items-center justify-center gap-3 pt-4 text-[11px] text-slate-500 dark:text-slate-400">
                <span className="flex items-center gap-1.5">
                  <span className="h-2 w-2 rounded-full bg-emerald-500 animate-pulse" />
                  {isAr ? 'الخدمة تعمل بكفاءة 99.9%' : 'Operational 99.9%'}
                </span>
                <span>•</span>
                <Link to="/register" className="text-teal-600 hover:text-teal-700 dark:text-teal-400 dark:hover:text-teal-300 font-medium">
                  {isAr ? 'حساب جديد' : 'New Account'}
                </Link>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
