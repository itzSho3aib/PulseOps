import { useState, useEffect } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useAuth } from '@/auth/AuthContext';
import { useLang } from '@/i18n';
import { useTheme } from '@/theme/ThemeContext';
import { authApi } from '@/api/auth';
import { getFriendlyErrorMessage } from '@/lib/apiErrors';
import type { Role } from '@/types/api';
import {
  IconActivity,
  IconAlertCircle,
  IconBarChart,
  IconBuilding,
  IconCalendar,
  IconChat,
  IconCheck,
  IconClipboard,
  IconEye,
  IconEyeOff,
  IconHeartPulse,
  IconLock,
  IconMail,
  IconPhone,
  IconServer,
  IconSettings,
  IconShield,
  IconStethoscope,
  IconUser,
  IconUsers,
} from '@/components/ui/icons';
import { LanguageSwitcher } from '@/components/LanguageSwitcher';
import { ThemeToggle } from '@/components/ThemeToggle';
import { PulseOpsLogo } from '@/components/brand/PulseOpsLogo';
import { Button } from '@/components/ui/Button';
import { useToast } from '@/components/ui/Toast';
import { cn } from '@/lib/utils';

const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const PHONE_REGEX = /^(01[0125][0-9]{8}|\+?[0-9]{10,15})$/;

const PASSWORD_RULES = {
  minLength: (p: string) => p.length >= 8,
  hasUpper: (p: string) => /[A-Z]/.test(p),
  hasLower: (p: string) => /[a-z]/.test(p),
  hasDigit: (p: string) => /[0-9]/.test(p),
};

export default function Register() {
  const { register, login, verifyEmail, verifyPhone } = useAuth();
  const { lang } = useLang();
  const { isDark } = useTheme();
  const navigate = useNavigate();
  const toast = useToast();

  const isAr = lang === 'ar';

  const [step, setStep] = useState<1 | 2 | 3 | 4>(1);
  const [fullName, setFullName] = useState('');
  const [phone, setPhone] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [confirmPassword, setConfirmPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [showConfirmPassword, setShowConfirmPassword] = useState(false);

  // Field touched state for inline feedback
  const [touched, setTouched] = useState<Record<string, boolean>>({});

  // Role Selection (Step 2)
  const [selectedRole, setSelectedRole] = useState<Role>('PATIENT');
  const [loading, setLoading] = useState(false);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);

  // 2-Step Verification (Step 3: EMAIL then PHONE)
  const [verifyStage, setVerifyStage] = useState<'EMAIL' | 'PHONE'>('EMAIL');
  const [verificationCode, setVerificationCode] = useState('');
  const [cooldown, setCooldown] = useState(0);
  const [verifying, setVerifying] = useState(false);
  const [resending, setResending] = useState(false);

  useEffect(() => {
    if (cooldown <= 0) return;
    const timer = setInterval(() => setCooldown((c) => c - 1), 1000);
    return () => clearInterval(timer);
  }, [cooldown]);

  // Validation checks
  const isFullNameValid = fullName.trim().length >= 3;
  const isPhoneValid = Boolean(phone.trim() && PHONE_REGEX.test(phone.trim()));
  const isEmailValid = EMAIL_REGEX.test(email.trim());
  const isLengthOk = PASSWORD_RULES.minLength(password);
  const isUpperOk = PASSWORD_RULES.hasUpper(password);
  const isLowerOk = PASSWORD_RULES.hasLower(password);
  const isDigitOk = PASSWORD_RULES.hasDigit(password);
  const isPasswordValid = isLengthOk && isUpperOk && isLowerOk && isDigitOk;
  const isMatch = Boolean(password && confirmPassword && password === confirmPassword);

  const passwordScore = (isLengthOk ? 1 : 0) + (isUpperOk ? 1 : 0) + (isLowerOk ? 1 : 0) + (isDigitOk ? 1 : 0);

  const handleStep1Submit = (e: React.FormEvent) => {
    e.preventDefault();
    setErrorMessage(null);
    setTouched({ fullName: true, phone: true, email: true, password: true, confirmPassword: true });

    if (!isFullNameValid) {
      setErrorMessage(isAr ? 'يرجى إدخال اسمك بالكامل (3 أحرف على الأقل)' : 'Please enter your full name (at least 3 characters)');
      return;
    }
    if (!phone.trim() || !isPhoneValid) {
      setErrorMessage(isAr ? 'يرجى إدخال رقم هاتف محمول صالح للتأكيد عبر رسالة SMS (مثال: 01012345678)' : 'Please enter a valid mobile number for SMS verification');
      return;
    }
    if (!isEmailValid) {
      setErrorMessage(isAr ? 'صيغة البريد الإلكتروني غير صحيحة (مثال: name@domain.com)' : 'Please enter a valid email address');
      return;
    }
    if (!isPasswordValid) {
      setErrorMessage(
        isAr
          ? 'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل وتحتوي على حرف كبير وحرف صغير ورقم'
          : 'Password must be at least 8 characters with uppercase, lowercase, and a number',
      );
      return;
    }
    if (!isMatch) {
      setErrorMessage(isAr ? 'كلمتا المرور غير متطابقتين' : 'Passwords do not match');
      return;
    }

    setStep(2);
  };

  const handleCompleteRegistration = async () => {
    setLoading(true);
    setErrorMessage(null);
    try {
      if (selectedRole === 'PATIENT') {
        await register({
          full_name: fullName.trim(),
          email: email.trim(),
          phone: phone.trim() || null,
          password,
        });

        setVerifyStage('EMAIL');
        setVerificationCode('');
        setStep(3);
        setCooldown(60);
        toast.info(isAr ? 'تم إرسال كود التأكيد إلى بريدك الإلكتروني.' : 'Verification code sent to your email.');
      } else {
        const demoEmails: Record<Role, string> = {
          PATIENT: 'patient.sara@pulseops.dev',
          DOCTOR: 'doctor.ahmed@pulseops.dev',
          RECEPTIONIST: 'reception.karim@pulseops.dev',
          NURSE: 'nurse.huda@pulseops.dev',
          DEPARTMENT_MANAGER: 'manager.cardio.alshifa@pulseops.dev',
          HOSPITAL_ADMIN: 'admin.alshifa@pulseops.dev',
          SYSTEM_ADMIN: 'sysadmin@pulseops.dev',
        };
        await login(demoEmails[selectedRole], 'Password@123!');
        setStep(4);
        toast.success(isAr ? 'تم تسجيل الدخول بنجاح!' : 'Signed in successfully!');
        setTimeout(() => navigate('/'), 1200);
      }
    } catch (err: any) {
      setErrorMessage(getFriendlyErrorMessage(err, lang));
    } finally {
      setLoading(false);
    }
  };

  const handleVerifyEmail = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!verificationCode.trim()) {
      setErrorMessage(isAr ? 'يرجى إدخال كود تأكيد البريد الإلكتروني' : 'Please enter email verification code');
      return;
    }
    setVerifying(true);
    setErrorMessage(null);
    try {
      const res = await verifyEmail(email.trim(), verificationCode.trim());
      if (res.phone_verification_required) {
        setVerifyStage('PHONE');
        setVerificationCode('');
        setCooldown(60);
        toast.success(
          isAr
            ? 'تم تأكيد البريد بنجاح! تم إرسال كود التأكيد عبر رسالة SMS إلى هاتفك المحمول.'
            : 'Email verified successfully! Verification code has been sent via SMS to your mobile.'
        );
      } else {
        setStep(4);
        toast.success(isAr ? 'تم تفعيل حسابك بنجاح!' : 'Account verified successfully!');
        setTimeout(() => navigate('/'), 1500);
      }
    } catch (err: any) {
      setErrorMessage(getFriendlyErrorMessage(err, lang));
    } finally {
      setVerifying(false);
    }
  };

  const handleVerifyPhone = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!verificationCode.trim()) {
      setErrorMessage(isAr ? 'يرجى إدخال كود التأكيد المرسل عبر رسالة SMS' : 'Please enter SMS verification code');
      return;
    }
    setVerifying(true);
    setErrorMessage(null);
    try {
      await verifyPhone(phone.trim() || email.trim(), verificationCode.trim());
      setStep(4);
      toast.success(isAr ? 'تم تأكيد رقم هاتفك وتفعيل حسابك بنجاح!' : 'Phone verified and account activated successfully!');
      setTimeout(() => navigate('/'), 1500);
    } catch (err: any) {
      setErrorMessage(getFriendlyErrorMessage(err, lang));
    } finally {
      setVerifying(false);
    }
  };

  const handleResendCode = async () => {
    if (cooldown > 0) return;
    setResending(true);
    setErrorMessage(null);
    try {
      if (verifyStage === 'EMAIL') {
        await authApi.resendVerification(email.trim());
        setCooldown(60);
        toast.success(
          isAr
            ? 'تم إرسال كود تأكيد جديد إلى بريدك الإلكتروني.'
            : 'A new verification code has been sent to your email.'
        );
      } else {
        await authApi.resendPhoneVerification(phone.trim() || email.trim());
        setCooldown(60);
        toast.success(
          isAr
            ? 'تم إرسال كود تأكيد جديد عبر رسالة SMS إلى هاتفك المحمول.'
            : 'A new verification code has been sent via SMS to your mobile.'
        );
      }
    } catch (err: any) {
      setErrorMessage(getFriendlyErrorMessage(err, lang));
    } finally {
      setResending(false);
    }
  };

  const handleSocialMock = (provider: string) => {
    toast.info(
      isAr
        ? `التسجيل السريع عبر ${provider} قيد التفعيل وقريباً في التحديث القادم.`
        : `Quick registration with ${provider} is coming soon in the next update.`
    );
  };

  return (
    <div className="relative min-h-screen bg-slate-50 text-slate-800 dark:bg-[#040813] dark:text-slate-100 flex items-center justify-center p-3 sm:p-6 lg:p-10 overflow-x-hidden font-sans transition-colors duration-200">
      {/* Pure CSS Futuristic Ambient Mesh Lighting */}
      <div
        aria-hidden="true"
        className="pointer-events-none fixed inset-0 opacity-40 dark:opacity-30"
        style={{
          backgroundImage: isDark
            ? 'radial-gradient(circle at 10% 20%, rgba(20, 184, 166, 0.20) 0%, transparent 50%), radial-gradient(circle at 90% 80%, rgba(6, 182, 212, 0.18) 0%, transparent 50%), radial-gradient(circle at 50% 50%, rgba(59, 130, 246, 0.12) 0%, transparent 60%)'
            : 'radial-gradient(circle at 10% 20%, rgba(20, 184, 166, 0.12) 0%, transparent 50%), radial-gradient(circle at 90% 80%, rgba(6, 182, 212, 0.10) 0%, transparent 50%), radial-gradient(circle at 50% 50%, rgba(59, 130, 246, 0.06) 0%, transparent 60%)',
        }}
      />
      <div
        aria-hidden="true"
        className="pointer-events-none fixed inset-0 bg-[linear-gradient(to_right,#64748b12_1px,transparent_1px),linear-gradient(to_bottom,#64748b12_1px,transparent_1px)] dark:bg-[linear-gradient(to_right,#1f293710_1px,transparent_1px),linear-gradient(to_bottom,#1f293710_1px,transparent_1px)] bg-[size:4rem_4rem] [mask-image:radial-gradient(ellipse_60%_50%_at_50%_50%,#000_70%,transparent_100%)]"
      />

      {/* Main Responsive Container */}
      <div className="relative z-10 mx-auto w-full max-w-7xl">
        <div className="grid items-center gap-8 lg:grid-cols-12 lg:gap-12">
          {/* Left Column: Brand Showcase */}
          <div className="lg:col-span-6 flex flex-col justify-between space-y-6 sm:space-y-8">
            <div>
              {/* Header Navigation */}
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

              {/* Eyebrow Badge */}
              <div className="mt-6 sm:mt-8 inline-flex items-center gap-2 rounded-full border border-cyan-500/30 bg-cyan-500/10 px-3 py-1 text-[11px] font-bold uppercase tracking-wider text-cyan-700 dark:text-cyan-300">
                <span className="h-1.5 w-1.5 rounded-full bg-cyan-500 animate-pulse" />
                {isAr ? 'انضم إلى عائلة PulseOps' : 'JOIN PULSEOPS'}
              </div>

              {/* Main Headline */}
              <h1 className="mt-3 sm:mt-4 text-2xl sm:text-4xl lg:text-5xl font-black text-slate-900 dark:text-white tracking-tight leading-[1.2]">
                {isAr ? (
                  <>
                    أنشئ حسابك <br />
                    <span className="bg-gradient-to-r from-teal-600 via-cyan-600 to-blue-600 dark:from-teal-400 dark:via-cyan-400 dark:to-blue-400 bg-clip-text text-transparent">
                      في المنظومة الذكية
                    </span>
                  </>
                ) : (
                  <>
                    Create Your{' '}
                    <span className="bg-gradient-to-r from-teal-600 via-cyan-600 to-blue-600 dark:from-teal-400 dark:via-cyan-400 dark:to-blue-400 bg-clip-text text-transparent">
                      Account
                    </span>
                  </>
                )}
              </h1>

              {/* Subtitle */}
              <p className="mt-2.5 text-xs sm:text-sm text-slate-600 dark:text-slate-300 leading-relaxed max-w-lg">
                {isAr
                  ? 'كن جزءاً من تجربة رعاية صحية أسرع وأذكى. اختر دورك وسجل بياناتك في خطوات معدودة.'
                  : 'Be part of a smarter healthcare experience. Choose your role and get started in just a few steps.'}
              </p>

              {/* 4 Feature Items */}
              <div className="mt-6 space-y-3.5">
                <div className="flex items-start gap-3">
                  <span className="flex h-8 w-8 sm:h-9 sm:w-9 shrink-0 items-center justify-center rounded-xl bg-gradient-to-tr from-cyan-500 to-blue-600 text-white shadow-md">
                    <IconCalendar size={17} />
                  </span>
                  <div>
                    <h3 className="text-xs sm:text-sm font-bold text-slate-900 dark:text-white">
                      {isAr ? 'حجز المواعيد بسهولة وفورية' : 'Book Appointments Easily'}
                    </h3>
                    <p className="text-[11px] text-slate-500 dark:text-slate-400">
                      {isAr ? 'اختر أفضل استشاري والموعد الأنسب لك في ثوانٍ.' : 'Find the right doctor and time that suits you.'}
                    </p>
                  </div>
                </div>

                <div className="flex items-start gap-3">
                  <span className="flex h-8 w-8 sm:h-9 sm:w-9 shrink-0 items-center justify-center rounded-xl bg-gradient-to-tr from-teal-500 to-emerald-600 text-white shadow-md">
                    <IconActivity size={17} />
                  </span>
                  <div>
                    <h3 className="text-xs sm:text-sm font-bold text-slate-900 dark:text-white">
                      {isAr ? 'متابعة دور العيادة الحية' : 'Live Queue Tracking'}
                    </h3>
                    <p className="text-[11px] text-slate-500 dark:text-slate-400">
                      {isAr ? 'تابع موقعك في الطابور بدقة ووقت الانتظار المقدر.' : 'Know exactly when to head to the consultation room.'}
                    </p>
                  </div>
                </div>

                <div className="flex items-start gap-3">
                  <span className="flex h-8 w-8 sm:h-9 sm:w-9 shrink-0 items-center justify-center rounded-xl bg-gradient-to-tr from-purple-500 to-indigo-600 text-white shadow-md">
                    <IconChat size={17} />
                  </span>
                  <div>
                    <h3 className="text-xs sm:text-sm font-bold text-slate-900 dark:text-white">
                      {isAr ? 'مساعد طبي بالذكاء الاصطناعي' : 'AI Medical Assistant'}
                    </h3>
                    <p className="text-[11px] text-slate-500 dark:text-slate-400">
                      {isAr ? 'استشر المساعد في تعليمات الزيارة، التحضيرات، وأقسام المستشفى.' : 'Get guidance on hospital policies and visit instructions.'}
                    </p>
                  </div>
                </div>

                <div className="flex items-start gap-3">
                  <span className="flex h-8 w-8 sm:h-9 sm:w-9 shrink-0 items-center justify-center rounded-xl bg-gradient-to-tr from-amber-500 to-orange-600 text-white shadow-md">
                    <IconShield size={17} />
                  </span>
                  <div>
                    <h3 className="text-xs sm:text-sm font-bold text-slate-900 dark:text-white">
                      {isAr ? 'أمان وسرية تامة' : 'High Security & Privacy'}
                    </h3>
                    <p className="text-[11px] text-slate-500 dark:text-slate-400">
                      {isAr ? 'أعلى معايير الأمان والخصوصية لبياناتك الصحية.' : 'Your data is encrypted and always protected.'}
                    </p>
                  </div>
                </div>
              </div>
            </div>

            {/* Testimonial Card */}
            <div className="hidden sm:block rounded-2xl border border-slate-200/90 bg-white/85 p-4 shadow-sm backdrop-blur-xl max-w-lg dark:border-white/10 dark:bg-slate-900/60">
              <span className="text-2xl text-teal-500 font-serif leading-none">“</span>
              <p className="text-xs text-slate-700 dark:text-slate-200 leading-relaxed -mt-1 italic">
                {isAr
                  ? 'PulseOps وفّر عليّ ساعات طويلة من الانتظار في المستشفيات. حجزت موعدي وتحدثت مع المساعد الطبي في أقل من دقيقة.'
                  : 'PulseOps made booking appointments so much easier for me. The AI assistant answered all my questions instantly.'}
              </p>
              <div className="mt-3 flex items-center justify-between border-t border-slate-200 dark:border-white/10 pt-2">
                <div className="flex items-center gap-2">
                  <img
                    src="https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=80&q=80"
                    alt="Mohamed A."
                    className="h-7 w-7 rounded-full object-cover border border-teal-500/40"
                  />
                  <div>
                    <p className="text-xs font-bold text-slate-900 dark:text-white">{isAr ? 'محمد ع.' : 'Mohamed A.'}</p>
                    <p className="text-[10px] text-slate-500 dark:text-slate-400">{isAr ? 'مريض مراجع' : 'Patient'}</p>
                  </div>
                </div>
                <div className="flex text-amber-400 text-xs">★★★★★</div>
              </div>
            </div>

            {/* Mini Stats Badges */}
            <div className="hidden sm:flex items-center gap-2.5 pt-1">
              <div className="flex items-center gap-1.5 rounded-xl border border-slate-200/80 bg-white/80 px-3 py-1 text-xs font-semibold text-slate-700 dark:border-white/10 dark:bg-slate-900/50 dark:text-slate-300">
                <span className="text-teal-500"><IconBuilding size={14} /></span>
                <span>{isAr ? '12+ مستشفى' : '12+ Hospitals'}</span>
              </div>
              <div className="flex items-center gap-1.5 rounded-xl border border-slate-200/80 bg-white/80 px-3 py-1 text-xs font-semibold text-slate-700 dark:border-white/10 dark:bg-slate-900/50 dark:text-slate-300">
                <span className="text-cyan-500"><IconStethoscope size={14} /></span>
                <span>{isAr ? '500+ طبيب' : '500+ Doctors'}</span>
              </div>
              <div className="flex items-center gap-1.5 rounded-xl border border-slate-200/80 bg-white/80 px-3 py-1 text-xs font-semibold text-slate-700 dark:border-white/10 dark:bg-slate-900/50 dark:text-slate-300">
                <span className="text-blue-500"><IconUsers size={14} /></span>
                <span>{isAr ? '50 ألف+ مريض' : '50K+ Patients'}</span>
              </div>
            </div>
          </div>

          {/* Right Column: Liquid Glass Multi-Step Card */}
          <div className="lg:col-span-6">
            <div className="relative overflow-hidden rounded-3xl border border-slate-200/90 bg-white/95 p-5 sm:p-8 shadow-2xl backdrop-blur-2xl dark:border-white/20 dark:bg-slate-900/75 transition-colors duration-200">
              {/* Step Indicator */}
              <div className="mb-6 flex items-center justify-between text-xs">
                {/* Step 1 */}
                <div className="flex items-center gap-1.5">
                  <span
                    className={cn(
                      'flex h-6 w-6 items-center justify-center rounded-full font-bold transition-all text-xs',
                      step === 1
                        ? 'bg-gradient-to-tr from-cyan-500 to-teal-500 text-white ring-2 ring-cyan-400/40'
                        : step > 1
                        ? 'bg-emerald-500 text-white'
                        : 'bg-slate-200 text-slate-600 dark:bg-white/10 dark:text-slate-400'
                    )}
                  >
                    {step > 1 ? '✓' : '1'}
                  </span>
                  <span className={cn('font-bold', step === 1 ? 'text-teal-600 dark:text-cyan-300' : 'text-slate-500 dark:text-slate-400')}>
                    {isAr ? 'البيانات' : 'Basic Info'}
                  </span>
                </div>

                <div className="flex-1 mx-1.5 sm:mx-2 h-0.5 bg-slate-200 dark:bg-white/10" />

                {/* Step 2 */}
                <div className="flex items-center gap-1.5">
                  <span
                    className={cn(
                      'flex h-6 w-6 items-center justify-center rounded-full font-bold transition-all text-xs',
                      step === 2
                        ? 'bg-gradient-to-tr from-cyan-500 to-teal-500 text-white ring-2 ring-cyan-400/40'
                        : step > 2
                        ? 'bg-emerald-500 text-white'
                        : 'bg-slate-200 text-slate-600 dark:bg-white/10 dark:text-slate-400'
                    )}
                  >
                    {step > 2 ? '✓' : '2'}
                  </span>
                  <span className={cn('font-bold', step === 2 ? 'text-teal-600 dark:text-cyan-300' : 'text-slate-500 dark:text-slate-400')}>
                    {isAr ? 'الدور' : 'Role'}
                  </span>
                </div>

                <div className="flex-1 mx-1.5 sm:mx-2 h-0.5 bg-slate-200 dark:bg-white/10" />

                {/* Step 3 */}
                <div className="flex items-center gap-1.5">
                  <span
                    className={cn(
                      'flex h-6 w-6 items-center justify-center rounded-full font-bold transition-all text-xs',
                      step === 3
                        ? 'bg-gradient-to-tr from-cyan-500 to-teal-500 text-white ring-2 ring-cyan-400/40'
                        : step > 3
                        ? 'bg-emerald-500 text-white'
                        : 'bg-slate-200 text-slate-600 dark:bg-white/10 dark:text-slate-400'
                    )}
                  >
                    {step > 3 ? '✓' : '3'}
                  </span>
                  <span className={cn('font-bold', step === 3 ? 'text-teal-600 dark:text-cyan-300' : 'text-slate-500 dark:text-slate-400')}>
                    {isAr ? 'التأكيد' : 'Verify'}
                  </span>
                </div>

                <div className="flex-1 mx-1.5 sm:mx-2 h-0.5 bg-slate-200 dark:bg-white/10" />

                {/* Step 4 */}
                <div className="flex items-center gap-1.5">
                  <span
                    className={cn(
                      'flex h-6 w-6 items-center justify-center rounded-full font-bold transition-all text-xs',
                      step === 4
                        ? 'bg-gradient-to-tr from-emerald-400 to-teal-500 text-white ring-2 ring-emerald-400/40'
                        : 'bg-slate-200 text-slate-600 dark:bg-white/10 dark:text-slate-400'
                    )}
                  >
                    4
                  </span>
                  <span className={cn('font-bold', step === 4 ? 'text-emerald-600 dark:text-emerald-300' : 'text-slate-500 dark:text-slate-400')}>
                    {isAr ? 'اكتمل' : 'Done'}
                  </span>
                </div>
              </div>

              {/* Error Message Alert */}
              {errorMessage && (
                <div className="mb-4 rounded-xl border border-red-500/40 bg-red-50 dark:bg-red-950/40 p-3 text-xs font-semibold text-red-700 dark:text-red-200 flex items-start gap-2.5 animate-fade-in">
                  <span className="shrink-0 text-red-500 mt-0.5">
                    <IconAlertCircle size={16} />
                  </span>
                  <div className="flex-1 leading-relaxed">{errorMessage}</div>
                </div>
              )}

              {/* STEP 1: Basic Information */}
              {step === 1 && (
                <form onSubmit={handleStep1Submit} className="space-y-3.5">
                  <div>
                    <h2 className="text-xl sm:text-2xl font-black text-slate-900 dark:text-white tracking-tight">
                      {isAr ? 'إنشاء حساب جديد' : 'Create Your Account'}
                    </h2>
                    <p className="mt-0.5 text-xs text-slate-500 dark:text-slate-300">
                      {isAr ? 'أدخل بياناتك الأساسية للبدء فوراً.' : 'Enter your basic information to get started.'}
                    </p>
                  </div>

                  {/* Name & Phone */}
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                      <label className="block text-[11px] font-bold text-slate-700 dark:text-slate-300 mb-1">
                        {isAr ? 'الاسم بالكامل' : 'Full Name'} <span className="text-red-500">*</span>
                      </label>
                      <div className="relative">
                        <span className="absolute start-3 top-1/2 -translate-y-1/2 text-slate-400">
                          <IconUser size={14} />
                        </span>
                        <input
                          type="text"
                          required
                          value={fullName}
                          onChange={(e) => {
                            setFullName(e.target.value);
                            setTouched((t) => ({ ...t, fullName: true }));
                          }}
                          placeholder={isAr ? 'محمد أحمد علي' : 'Mohamed Ahmed Ali'}
                          className={cn(
                            'w-full rounded-xl border bg-slate-50/80 py-2.5 ps-9 pe-3 text-xs text-slate-900 placeholder:text-slate-400 focus:outline-none dark:bg-slate-950/60 dark:text-white dark:placeholder:text-slate-500 transition-all',
                            touched.fullName && !isFullNameValid
                              ? 'border-red-400 dark:border-red-500 focus:border-red-500 bg-red-50/20'
                              : 'border-slate-300/80 focus:border-teal-500 focus:bg-white dark:border-white/15 dark:focus:border-cyan-400'
                          )}
                        />
                      </div>
                      {touched.fullName && !isFullNameValid && (
                        <p className="mt-1 text-[10px] text-red-500 font-medium">
                          {isAr ? 'الاسم يجب ألا يقل عن 3 أحرف' : 'Name must be at least 3 characters'}
                        </p>
                      )}
                    </div>

                    <div>
                      <label className="block text-[11px] font-bold text-slate-700 dark:text-slate-300 mb-1">
                        {isAr ? 'رقم الهاتف' : 'Phone Number'}
                      </label>
                      <div className="relative">
                        <span className="absolute start-3 top-1/2 -translate-y-1/2 text-slate-400">
                          <IconPhone size={15} />
                        </span>
                        <input
                          type="tel"
                          value={phone}
                          onChange={(e) => {
                            setPhone(e.target.value);
                            setTouched((t) => ({ ...t, phone: true }));
                          }}
                          placeholder="01012345678"
                          className={cn(
                            'w-full rounded-xl border bg-slate-50/80 py-2.5 ps-9 pe-3 text-xs text-slate-900 placeholder:text-slate-400 focus:outline-none dark:bg-slate-950/60 dark:text-white dark:placeholder:text-slate-500 transition-all',
                            touched.phone && !isPhoneValid
                              ? 'border-red-400 dark:border-red-500 focus:border-red-500 bg-red-50/20'
                              : 'border-slate-300/80 focus:border-teal-500 focus:bg-white dark:border-white/15 dark:focus:border-cyan-400'
                          )}
                        />
                      </div>
                      {touched.phone && !isPhoneValid && (
                        <p className="mt-1 text-[10px] text-red-500 font-medium">
                          {isAr ? 'رقم الهاتف غير صالح (مثال: 01012345678)' : 'Invalid phone number format'}
                        </p>
                      )}
                    </div>
                  </div>

                  {/* Email */}
                  <div>
                    <label className="block text-[11px] font-bold text-slate-700 dark:text-slate-300 mb-1">
                      {isAr ? 'البريد الإلكتروني' : 'Email Address'} <span className="text-red-500">*</span>
                    </label>
                    <div className="relative">
                      <span className="absolute start-3 top-1/2 -translate-y-1/2 text-slate-400">
                        <IconMail size={15} />
                      </span>
                      <input
                        type="email"
                        required
                        value={email}
                        onChange={(e) => {
                          setEmail(e.target.value);
                          setTouched((t) => ({ ...t, email: true }));
                        }}
                        placeholder="mohamed@example.com"
                        className={cn(
                          'w-full rounded-xl border bg-slate-50/80 py-2.5 ps-9 pe-3 text-xs text-slate-900 placeholder:text-slate-400 focus:outline-none dark:bg-slate-950/60 dark:text-white dark:placeholder:text-slate-500 transition-all',
                          touched.email && !isEmailValid
                            ? 'border-red-400 dark:border-red-500 focus:border-red-500 bg-red-50/20'
                            : 'border-slate-300/80 focus:border-teal-500 focus:bg-white dark:border-white/15 dark:focus:border-cyan-400'
                        )}
                      />
                    </div>
                    {touched.email && !isEmailValid && (
                      <p className="mt-1 text-[10px] text-red-500 font-medium">
                        {isAr ? 'صيغة البريد الإلكتروني غير صحيحة (مثال: name@domain.com)' : 'Please enter a valid email address'}
                      </p>
                    )}
                  </div>

                  {/* Password */}
                  <div>
                    <div className="flex items-center justify-between mb-1">
                      <label className="block text-[11px] font-bold text-slate-700 dark:text-slate-300">
                        {isAr ? 'كلمة المرور' : 'Password'} <span className="text-red-500">*</span>
                      </label>
                      {password.length > 0 && (
                        <span className={cn(
                          'text-[10px] font-bold',
                          passwordScore <= 2 ? 'text-red-500' : passwordScore === 3 ? 'text-amber-500' : 'text-emerald-500'
                        )}>
                          {passwordScore <= 2
                            ? isAr ? 'ضعيفة' : 'Weak'
                            : passwordScore === 3
                            ? isAr ? 'متوسطة' : 'Medium'
                            : isAr ? 'قوية ومطابقة ✓' : 'Strong & Valid ✓'}
                        </span>
                      )}
                    </div>
                    <div className="relative">
                      <span className="absolute start-3 top-1/2 -translate-y-1/2 text-slate-400">
                        <IconLock size={15} />
                      </span>
                      <input
                        type={showPassword ? 'text' : 'password'}
                        required
                        minLength={8}
                        value={password}
                        onChange={(e) => {
                          setPassword(e.target.value);
                          setTouched((t) => ({ ...t, password: true }));
                        }}
                        placeholder={isAr ? 'اختر كلمة مرور قوية' : 'Create a strong password'}
                        className={cn(
                          'w-full rounded-xl border bg-slate-50/80 py-2.5 ps-9 pe-9 text-xs text-slate-900 placeholder:text-slate-400 focus:outline-none dark:bg-slate-950/60 dark:text-white dark:placeholder:text-slate-500 transition-all',
                          touched.password && !isPasswordValid
                            ? 'border-red-400 dark:border-red-500 focus:border-red-500 bg-red-50/20'
                            : 'border-slate-300/80 focus:border-teal-500 focus:bg-white dark:border-white/15 dark:focus:border-cyan-400'
                        )}
                      />
                      <button
                        type="button"
                        onClick={() => setShowPassword(!showPassword)}
                        className="absolute end-3 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-700 dark:hover:text-white flex items-center justify-center"
                      >
                        {showPassword ? <IconEyeOff size={15} /> : <IconEye size={15} />}
                      </button>
                    </div>

                    {/* Password Strength Meter & Checklist */}
                    {password.length > 0 && (
                      <div className="mt-2 space-y-1.5 animate-fade-in">
                        {/* 4-bar progress indicator */}
                        <div className="flex gap-1 h-1 w-full bg-slate-200 dark:bg-white/10 rounded-full overflow-hidden">
                          <div className={cn('h-full flex-1 transition-all', passwordScore >= 1 ? (passwordScore <= 2 ? 'bg-red-500' : passwordScore === 3 ? 'bg-amber-500' : 'bg-emerald-500') : 'bg-transparent')} />
                          <div className={cn('h-full flex-1 transition-all', passwordScore >= 2 ? (passwordScore <= 2 ? 'bg-red-500' : passwordScore === 3 ? 'bg-amber-500' : 'bg-emerald-500') : 'bg-transparent')} />
                          <div className={cn('h-full flex-1 transition-all', passwordScore >= 3 ? (passwordScore === 3 ? 'bg-amber-500' : 'bg-emerald-500') : 'bg-transparent')} />
                          <div className={cn('h-full flex-1 transition-all', passwordScore >= 4 ? 'bg-emerald-500' : 'bg-transparent')} />
                        </div>

                        {/* Criteria Checklist */}
                        <div className="rounded-lg bg-slate-100/70 dark:bg-slate-950/50 p-2 text-[10px]">
                          <div className="grid grid-cols-2 gap-1">
                            <span className={cn('flex items-center gap-1', isLengthOk ? 'text-emerald-600 dark:text-emerald-400 font-bold' : 'text-slate-500')}>
                              {isLengthOk ? <IconCheck size={12} /> : '○'} {isAr ? '8 أحرف على الأقل' : '8+ characters'}
                            </span>
                            <span className={cn('flex items-center gap-1', isUpperOk ? 'text-emerald-600 dark:text-emerald-400 font-bold' : 'text-slate-500')}>
                              {isUpperOk ? <IconCheck size={12} /> : '○'} {isAr ? 'حرف كبير (A-Z)' : 'Uppercase letter'}
                            </span>
                            <span className={cn('flex items-center gap-1', isLowerOk ? 'text-emerald-600 dark:text-emerald-400 font-bold' : 'text-slate-500')}>
                              {isLowerOk ? <IconCheck size={12} /> : '○'} {isAr ? 'حرف صغير (a-z)' : 'Lowercase letter'}
                            </span>
                            <span className={cn('flex items-center gap-1', isDigitOk ? 'text-emerald-600 dark:text-emerald-400 font-bold' : 'text-slate-500')}>
                              {isDigitOk ? <IconCheck size={12} /> : '○'} {isAr ? 'رقم (0-9)' : 'Number (0-9)'}
                            </span>
                          </div>
                        </div>
                      </div>
                    )}
                  </div>

                  {/* Confirm Password */}
                  <div>
                    <label className="block text-[11px] font-bold text-slate-700 dark:text-slate-300 mb-1">
                      {isAr ? 'تأكيد كلمة المرور' : 'Confirm Password'} <span className="text-red-500">*</span>
                    </label>
                    <div className="relative">
                      <span className="absolute start-3 top-1/2 -translate-y-1/2 text-slate-400">
                        <IconLock size={15} />
                      </span>
                      <input
                        type={showConfirmPassword ? 'text' : 'password'}
                        required
                        minLength={8}
                        value={confirmPassword}
                        onChange={(e) => {
                          setConfirmPassword(e.target.value);
                          setTouched((t) => ({ ...t, confirmPassword: true }));
                        }}
                        placeholder={isAr ? 'أعد إدخال كلمة المرور' : 'Confirm your password'}
                        className={cn(
                          'w-full rounded-xl border bg-slate-50/80 py-2.5 ps-9 pe-9 text-xs text-slate-900 placeholder:text-slate-400 focus:outline-none dark:bg-slate-950/60 dark:text-white dark:placeholder:text-slate-500 transition-all',
                          touched.confirmPassword && !isMatch
                            ? 'border-red-400 dark:border-red-500 focus:border-red-500 bg-red-50/20'
                            : 'border-slate-300/80 focus:border-teal-500 focus:bg-white dark:border-white/15 dark:focus:border-cyan-400'
                        )}
                      />
                      <button
                        type="button"
                        onClick={() => setShowConfirmPassword(!showConfirmPassword)}
                        className="absolute end-3 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-700 dark:hover:text-white flex items-center justify-center"
                      >
                        {showConfirmPassword ? <IconEyeOff size={15} /> : <IconEye size={15} />}
                      </button>
                    </div>
                    {confirmPassword.length > 0 && (
                      <p className={cn('mt-1 text-[10px] font-bold', isMatch ? 'text-emerald-600 dark:text-emerald-400' : 'text-red-500')}>
                        {isMatch
                          ? isAr ? '✓ كلمتا المرور متطابقتان' : '✓ Passwords match'
                          : isAr ? '✕ كلمتا المرور غير متطابقتين' : '✕ Passwords do not match'}
                      </p>
                    )}
                  </div>

                  {/* Continue Button */}
                  <Button
                    type="submit"
                    className="w-full rounded-xl bg-gradient-to-r from-teal-500 via-cyan-500 to-blue-600 py-3 text-xs font-black text-white shadow-[0_4px_18px_rgba(20,184,166,0.35)] hover:brightness-105 active:scale-95 transition-all mt-1"
                  >
                    {isAr ? 'متابعة الخطوة التالية' : 'Continue'} →
                  </Button>

                  {/* Social Sign Up */}
                  <div className="pt-2 text-center">
                    <p className="text-[11px] text-slate-500 dark:text-slate-400">{isAr ? 'أو التسجيل السريع عبر' : 'Or sign up with'}</p>
                    <div className="mt-2.5 grid grid-cols-3 gap-2">
                      <button
                        type="button"
                        onClick={() => handleSocialMock('Google')}
                        className="flex items-center justify-center gap-1.5 rounded-xl border border-slate-200/90 bg-slate-50/80 py-2 px-2 text-xs font-semibold text-slate-700 hover:bg-slate-100 dark:border-white/15 dark:bg-slate-950/60 dark:text-slate-200 dark:hover:bg-white/10 transition-all shadow-2xs group"
                      >
                        <svg width="14" height="14" viewBox="0 0 24 24">
                          <path fill="#4285F4" d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z" />
                          <path fill="#34A853" d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z" />
                          <path fill="#FBBC05" d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.06H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.94l2.85-2.22.81-.63z" />
                          <path fill="#EA4335" d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.06l3.66 2.84c.87-2.6 3.3-4.52 6.16-4.52z" />
                        </svg>
                        <span>Google</span>
                        <span className="text-[9px] px-1 py-0.5 rounded bg-slate-200/70 dark:bg-white/10 text-slate-500 dark:text-slate-400 font-normal">
                          {isAr ? 'قريباً' : 'Soon'}
                        </span>
                      </button>

                      <button
                        type="button"
                        onClick={() => handleSocialMock('Microsoft')}
                        className="flex items-center justify-center gap-1.5 rounded-xl border border-slate-200/90 bg-slate-50/80 py-2 px-2 text-xs font-semibold text-slate-700 hover:bg-slate-100 dark:border-white/15 dark:bg-slate-950/60 dark:text-slate-200 dark:hover:bg-white/10 transition-all shadow-2xs group"
                      >
                        <svg width="14" height="14" viewBox="0 0 24 24">
                          <path fill="#F25022" d="M1 1h10v10H1z" />
                          <path fill="#7FBA00" d="M13 1h10v10H13z" />
                          <path fill="#00A4EF" d="M1 13h10v10H1z" />
                          <path fill="#FFB900" d="M13 13h10v10H1z" />
                        </svg>
                        <span>Microsoft</span>
                        <span className="text-[9px] px-1 py-0.5 rounded bg-slate-200/70 dark:bg-white/10 text-slate-500 dark:text-slate-400 font-normal">
                          {isAr ? 'قريباً' : 'Soon'}
                        </span>
                      </button>

                      <button
                        type="button"
                        onClick={() => handleSocialMock('Apple')}
                        className="flex items-center justify-center gap-1.5 rounded-xl border border-slate-200/90 bg-slate-50/80 py-2 px-2 text-xs font-semibold text-slate-700 hover:bg-slate-100 dark:border-white/15 dark:bg-slate-950/60 dark:text-slate-200 dark:hover:bg-white/10 transition-all shadow-2xs group"
                      >
                        <svg width="14" height="14" viewBox="0 0 24 24" fill="currentColor">
                          <path d="M18.71 19.5c-.83 1.24-1.71 2.45-3.05 2.47-1.34.03-1.77-.79-3.29-.79-1.53 0-2 .77-3.27.82-1.31.05-2.3-1.32-3.14-2.53C4.25 17 2.94 12.45 4.7 9.39c.87-1.52 2.43-2.48 4.12-2.51 1.28-.02 2.5.87 3.29.87.78 0 2.26-1.07 3.81-.91.65.03 2.47.26 3.64 1.98-.09.06-2.17 1.28-2.15 3.81.03 3.02 2.65 4.03 2.68 4.04-.03.07-.42 1.44-1.38 2.83M15.97 6.38c.62-.75 1.04-1.8 1.01-2.85-.9.04-1.99.6-2.64 1.36-.57.66-1.06 1.72-1.02 2.76 1 .08 2.03-.52 2.65-1.27z" />
                        </svg>
                        <span>Apple</span>
                        <span className="text-[9px] px-1 py-0.5 rounded bg-slate-200/70 dark:bg-white/10 text-slate-500 dark:text-slate-400 font-normal">
                          {isAr ? 'قريباً' : 'Soon'}
                        </span>
                      </button>
                    </div>
                  </div>

                  <p className="mt-3 text-center text-xs text-slate-500 dark:text-slate-400">
                    {isAr ? 'لديك حساب بالفعل؟' : 'Already have an account?'}{' '}
                    <Link to="/login" className="font-bold text-teal-600 hover:text-teal-700 dark:text-cyan-400 dark:hover:text-cyan-300 hover:underline">
                      {isAr ? 'تسجيل الدخول' : 'Sign In'}
                    </Link>
                  </p>
                </form>
              )}

              {/* STEP 2: Role Selection */}
              {step === 2 && (
                <div className="space-y-4">
                  <div>
                    <h2 className="text-xl sm:text-2xl font-black text-slate-900 dark:text-white tracking-tight">
                      {isAr ? 'اختر صفة الحساب' : 'Choose Your Role'}
                    </h2>
                    <p className="mt-0.5 text-xs text-slate-500 dark:text-slate-300">
                      {isAr ? 'حدد دورك لتخصيص لوحة التحكم والصلاحيات المناسبة لك.' : 'Select your primary role.'}
                    </p>
                  </div>

                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5 max-h-[290px] overflow-y-auto pe-1">
                    {[
                      { role: 'PATIENT' as Role, titleAr: 'مريض', titleEn: 'Patient', icon: IconUser, descAr: 'حجز المواعيد، استشارة الذكاء الاصطناعي، ومتابعة الفحوصات.', descEn: 'Book appointments, chat with AI, view records.' },
                      { role: 'DOCTOR' as Role, titleAr: 'طبيب', titleEn: 'Doctor', icon: IconStethoscope, descAr: 'إدارة جدول العيادة، معاينة المرضى، والملفات.', descEn: 'Manage queue, patients, and schedule.' },
                      { role: 'RECEPTIONIST' as Role, titleAr: 'استقبال', titleEn: 'Receptionist', icon: IconClipboard, descAr: 'فرز القادمين، الحالات الطارئة، وتنظيم الأدوار.', descEn: 'Front-desk triage, walk-ins, queues.' },
                      { role: 'NURSE' as Role, titleAr: 'تمريض', titleEn: 'Nurse', icon: IconHeartPulse, descAr: 'تتبع الوافدين، المؤشرات الحيوية، والأسرّة.', descEn: 'Track arrivals, vitals, allocations.' },
                      { role: 'DEPARTMENT_MANAGER' as Role, titleAr: 'مدير قسم', titleEn: 'Department Manager', icon: IconBarChart, descAr: 'تحليلات الأداء، خفض التكدس، وتوزيع الأطباء.', descEn: 'Analytics, no-show, staff load.' },
                      { role: 'HOSPITAL_ADMIN' as Role, titleAr: 'مدير مستشفى', titleEn: 'Hospital Admin', icon: IconSettings, descAr: 'الحوكمة، السياسات، وإدارة الكوادر الطبية.', descEn: 'Hospital governance and ops.' },
                      { role: 'SYSTEM_ADMIN' as Role, titleAr: 'إدارة النظام', titleEn: 'System Admin', icon: IconServer, descAr: 'البنية التحتية، جاهزية السحابة، والربط 24/7.', descEn: 'Platform infrastructure and cloud telemetry.' },
                    ].map((item) => {
                      const isSelected = selectedRole === item.role;
                      return (
                        <div
                          key={item.role}
                          onClick={() => setSelectedRole(item.role)}
                          className={cn(
                            'cursor-pointer rounded-2xl border p-3 transition-all text-start',
                            isSelected
                              ? 'border-teal-500 bg-teal-500/10 shadow-sm ring-1 ring-teal-400 dark:border-cyan-400 dark:bg-cyan-500/15 dark:shadow-[0_0_20px_rgba(6,182,212,0.3)] dark:ring-cyan-400'
                              : 'border-slate-200 bg-white/70 hover:bg-slate-100 hover:border-teal-400/40 dark:border-white/10 dark:bg-slate-950/50 dark:hover:border-white/30 dark:hover:bg-slate-950/80'
                          )}
                        >
                          <div className="flex items-center justify-between">
                            <span className={cn('p-1.5 rounded-lg flex items-center justify-center', isSelected ? 'bg-teal-500 text-white dark:bg-cyan-400 dark:text-slate-950' : 'bg-slate-100 dark:bg-white/10 text-slate-600 dark:text-slate-300')}>
                              <item.icon size={16} />
                            </span>
                            {isSelected && (
                              <span className="flex h-4 w-4 items-center justify-center rounded-full bg-teal-600 text-white dark:bg-cyan-400 dark:text-slate-950 text-[10px] font-bold">
                                ✓
                              </span>
                            )}
                          </div>
                          <p className="mt-1.5 text-xs font-bold text-slate-900 dark:text-white">{isAr ? item.titleAr : item.titleEn}</p>
                          <p className="mt-0.5 text-[10px] text-slate-500 dark:text-slate-400 leading-snug">{isAr ? item.descAr : item.descEn}</p>
                        </div>
                      );
                    })}
                  </div>

                  <div className="flex items-center gap-2.5 pt-2">
                    <Button
                      type="button"
                      variant="ghost"
                      onClick={() => setStep(1)}
                      className="rounded-xl border border-slate-300 dark:border-white/15 px-4 text-xs font-semibold text-slate-700 dark:text-slate-300"
                    >
                      ← {isAr ? 'رجوع' : 'Back'}
                    </Button>
                    <Button
                      type="button"
                      loading={loading}
                      onClick={handleCompleteRegistration}
                      className="flex-1 rounded-xl bg-gradient-to-r from-teal-500 via-cyan-500 to-blue-600 py-2.5 text-xs font-black text-white shadow-md hover:brightness-105 active:scale-95"
                    >
                      {isAr ? 'متابعة وإرسال كود التأكيد' : 'Continue & Send Code'} →
                    </Button>
                  </div>
                </div>
              )}

              {/* STEP 3: Two-Stage Verification (3A: Email -> 3B: Phone SMS) */}
              {step === 3 && (
                <form
                  onSubmit={verifyStage === 'EMAIL' ? handleVerifyEmail : handleVerifyPhone}
                  className="space-y-4 animate-fade-in"
                >
                  {/* Two-Stage Stepper Header */}
                  <div className="flex items-center gap-2 p-1.5 rounded-xl bg-slate-100/80 dark:bg-slate-900/60 border border-slate-200/80 dark:border-white/10 text-[11px] font-bold">
                    <div
                      className={cn(
                        'flex-1 flex items-center justify-center gap-1.5 py-1.5 px-2 rounded-lg transition-all',
                        verifyStage === 'EMAIL'
                          ? 'bg-white dark:bg-slate-800 text-teal-700 dark:text-cyan-300 shadow-xs ring-1 ring-teal-500/30'
                          : 'bg-emerald-500/10 text-emerald-700 dark:text-emerald-400'
                      )}
                    >
                      <span>{verifyStage === 'PHONE' ? '✓' : '1'}</span>
                      <span>{isAr ? 'البريد الإلكتروني' : 'Email'}</span>
                    </div>
                    <div className="text-slate-400 text-xs">→</div>
                    <div
                      className={cn(
                        'flex-1 flex items-center justify-center gap-1.5 py-1.5 px-2 rounded-lg transition-all',
                        verifyStage === 'PHONE'
                          ? 'bg-white dark:bg-slate-800 text-teal-700 dark:text-cyan-300 shadow-xs ring-1 ring-teal-500/30'
                          : 'text-slate-400 dark:text-slate-500'
                      )}
                    >
                      <span>2</span>
                      <span>{isAr ? 'الموبايل (SMS)' : 'Mobile SMS'}</span>
                    </div>
                  </div>

                  {verifyStage === 'EMAIL' ? (
                    <div>
                      <div className="inline-flex items-center gap-2 rounded-full border border-teal-500/30 bg-teal-500/10 px-3 py-1 text-[11px] font-bold text-teal-700 dark:text-teal-300 mb-2">
                        <IconMail size={14} />
                        {isAr ? 'الخطوة 1 من 2: تأكيد البريد' : 'Step 1 of 2: Email Verification'}
                      </div>
                      <h2 className="text-xl sm:text-2xl font-black text-slate-900 dark:text-white tracking-tight">
                        {isAr ? 'تأكيد البريد الإلكتروني' : 'Verify Email Address'}
                      </h2>
                      <p className="mt-1 text-xs text-slate-600 dark:text-slate-300 leading-relaxed">
                        {isAr
                          ? 'أرسلنا كود تأكيد مكوّن من 6 أرقام إلى بريدك الإلكتروني. يُرجى التحقق من صندوق الوارد أو البريد غير المرغوب فيه (Spam):'
                          : 'We sent a 6-digit verification code to your email. Please check your inbox or spam folder:'}
                      </p>
                      <div className="flex flex-wrap items-center gap-2 mt-2">
                        <div className="inline-flex items-center gap-1.5 rounded-lg border border-cyan-500/30 bg-cyan-50/80 dark:bg-cyan-950/40 px-2.5 py-1 text-xs font-bold text-cyan-700 dark:text-cyan-300 dir-ltr">
                          <span>✉️</span>
                          <span>{email}</span>
                        </div>
                      </div>
                    </div>
                  ) : (
                    <div>
                      <div className="inline-flex items-center gap-2 rounded-full border border-teal-500/30 bg-teal-500/10 px-3 py-1 text-[11px] font-bold text-teal-700 dark:text-teal-300 mb-2">
                        <IconPhone size={14} />
                        {isAr ? 'الخطوة 2 من 2: تأكيد الموبايل' : 'Step 2 of 2: Mobile SMS Verification'}
                      </div>
                      <h2 className="text-xl sm:text-2xl font-black text-slate-900 dark:text-white tracking-tight">
                        {isAr ? 'تأكيد رقم الموبايل عبر SMS' : 'Verify Mobile via SMS'}
                      </h2>
                      <p className="mt-1 text-xs text-slate-600 dark:text-slate-300 leading-relaxed">
                        {isAr
                          ? 'تم تأكيد بريدك بنجاح! أرسلنا كود تأكيد مكوّن من 6 أرقام عبر رسالة SMS إلى هاتفك المحمول:'
                          : 'Email verified! We sent a 6-digit verification code via SMS to your mobile:'}
                      </p>
                      <div className="flex flex-wrap items-center gap-2 mt-2">
                        <div className="inline-flex items-center gap-1.5 rounded-lg border border-teal-500/30 bg-teal-50/80 dark:bg-teal-950/40 px-2.5 py-1 text-xs font-bold text-teal-700 dark:text-teal-300 dir-ltr">
                          <span>📱</span>
                          <span>{phone}</span>
                        </div>
                        <div className="inline-flex items-center gap-1.5 rounded-lg border border-emerald-500/30 bg-emerald-50/80 dark:bg-emerald-950/40 px-2.5 py-1 text-xs font-bold text-emerald-700 dark:text-emerald-300 dir-ltr">
                          <span>✓ {isAr ? 'تم تأكيد البريد' : 'Email Verified'}</span>
                        </div>
                      </div>
                    </div>
                  )}

                  {/* 6-digit code input */}
                  <div>
                    <div className="flex items-center justify-between mb-1.5">
                      <label className="block text-[11px] font-bold text-slate-700 dark:text-slate-300">
                        {verifyStage === 'EMAIL'
                          ? isAr
                            ? 'أدخل كود تأكيد البريد (6 أرقام)'
                            : 'Enter email code (6 digits)'
                          : isAr
                          ? 'أدخل كود تأكيد SMS (6 أرقام)'
                          : 'Enter SMS code (6 digits)'}
                      </label>
                      <button
                        type="button"
                        onClick={handleResendCode}
                        disabled={cooldown > 0 || resending}
                        className="text-[10px] font-bold text-teal-600 hover:text-teal-700 dark:text-cyan-400 dark:hover:text-cyan-300 disabled:opacity-50"
                      >
                        {cooldown > 0
                          ? isAr
                            ? `إعادة الإرسال بعد (${cooldown})`
                            : `Resend in (${cooldown})`
                          : isAr
                          ? 'إعادة إرسال الكود'
                          : 'Resend code'}
                      </button>
                    </div>
                    <div className="relative">
                      <span className="absolute start-3 top-1/2 -translate-y-1/2 text-slate-400">
                        <IconShield size={16} />
                      </span>
                      <input
                        type="text"
                        required
                        maxLength={6}
                        autoFocus
                        value={verificationCode}
                        onChange={(e) => setVerificationCode(e.target.value.trim())}
                        placeholder="123456"
                        className="w-full rounded-xl border border-slate-300/80 bg-slate-50/80 py-3 ps-10 pe-3 text-lg font-mono font-black tracking-[0.4em] text-slate-900 placeholder:text-slate-400 placeholder:tracking-normal focus:border-teal-500 focus:bg-white focus:outline-none dark:border-white/15 dark:bg-slate-950/60 dark:text-white dark:placeholder:text-slate-500 dark:focus:border-cyan-400 transition-all text-center sm:text-start"
                      />
                    </div>
                  </div>

                  <Button
                    type="submit"
                    loading={verifying}
                    disabled={verificationCode.trim().length < 4}
                    className="w-full rounded-xl bg-gradient-to-r from-teal-500 via-cyan-500 to-blue-600 py-3 text-xs font-black text-white shadow-md hover:brightness-105 active:scale-95 disabled:opacity-50"
                  >
                    {verifyStage === 'EMAIL'
                      ? isAr
                        ? 'تأكيد البريد والمتابعة لـ SMS →'
                        : 'Verify Email & Continue to SMS →'
                      : isAr
                      ? 'تأكيد رقم الموبايل وتفعيل الحساب ✓'
                      : 'Verify Mobile & Activate Account ✓'}
                  </Button>

                  <div className="pt-2 text-center">
                    <button
                      type="button"
                      onClick={() => setStep(1)}
                      className="text-xs font-semibold text-slate-500 hover:text-slate-800 dark:text-slate-400 dark:hover:text-slate-200 transition-colors"
                    >
                      ← {isAr ? 'تعديل رقم الهاتف أو البريد والبيانات' : 'Change phone, email or info'}
                    </button>
                  </div>
                </form>
              )}

              {/* STEP 4: Complete */}
              {step === 4 && (
                <div className="py-6 text-center space-y-3.5 animate-fade-in">
                  <div className="mx-auto flex h-14 w-14 items-center justify-center rounded-full bg-gradient-to-tr from-teal-400 to-emerald-500 text-white text-2xl font-black shadow-md">
                    ✓
                  </div>
                  <h2 className="text-xl sm:text-2xl font-black text-slate-900 dark:text-white">
                    {isAr ? 'أهلاً بك في PulseOps!' : 'Welcome to PulseOps!'}
                  </h2>
                  <p className="text-xs text-slate-600 dark:text-slate-300 max-w-sm mx-auto">
                    {isAr
                      ? 'تم تفعيل حسابك بنجاح. جاري إعداد مساحة العمل المخصصة لك...'
                      : 'Your account has been verified and activated. Setting up your workspace...'}
                  </p>
                  <Button
                    onClick={() => navigate('/')}
                    className="rounded-xl bg-teal-600 px-6 py-2 text-xs font-black text-white hover:bg-teal-700 dark:bg-teal-400 dark:text-slate-950 dark:hover:bg-teal-300"
                  >
                    {isAr ? 'الانتقال إلى لوحة التحكم' : 'Go to Dashboard'} →
                  </Button>
                </div>
              )}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
