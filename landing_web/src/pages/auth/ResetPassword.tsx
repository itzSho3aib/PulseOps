import { useState, useEffect } from 'react';
import { Link, useNavigate, useSearchParams, useLocation } from 'react-router-dom';
import { useMutation } from '@tanstack/react-query';
import { useLang } from '@/i18n';
import { authApi } from '@/api/auth';
import { Button } from '@/components/ui/Button';
import { Input } from '@/components/ui/Input';
import { AuthShell } from './AuthShell';
import { getFriendlyErrorMessage } from '@/lib/apiErrors';
import { useToast } from '@/components/ui/Toast';
import {
  IconAlertCircle,
  IconCheck,
  IconCheckCircle,
  IconEye,
  IconEyeOff,
  IconLock,
  IconMail,
  IconShield,
} from '@/components/ui/icons';

const PASSWORD_RULES = {
  minLength: (p: string) => p.length >= 8,
  hasUpper: (p: string) => /[A-Z]/.test(p),
  hasLower: (p: string) => /[a-z]/.test(p),
  hasDigit: (p: string) => /[0-9]/.test(p),
};

export default function ResetPassword() {
  const { lang } = useLang();
  const navigate = useNavigate();
  const location = useLocation();
  const [params] = useSearchParams();
  const toast = useToast();
  const isAr = lang === 'ar';

  const initialTarget = (location.state?.identifier || location.state?.email || params.get('target') || params.get('email') || '').trim();
  const initialPhoneMasked = location.state?.phone_masked || '';
  const initialEmailMasked = location.state?.email_masked || '';

  const [identifier, setIdentifier] = useState(initialTarget);
  const [code, setCode] = useState(params.get('token') || '');
  const [phoneMasked, setPhoneMasked] = useState(initialPhoneMasked);
  const [emailMasked, setEmailMasked] = useState(initialEmailMasked);
  const [password, setPassword] = useState('');
  const [confirm, setConfirm] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [showConfirm, setShowConfirm] = useState(false);
  const [localError, setLocalError] = useState<string | null>(null);
  const [done, setDone] = useState(false);

  // Resend cooldown timer
  const [cooldown, setCooldown] = useState(0);

  useEffect(() => {
    if (cooldown <= 0) return;
    const timer = setInterval(() => setCooldown((c) => c - 1), 1000);
    return () => clearInterval(timer);
  }, [cooldown]);

  const mutation = useMutation({
    mutationFn: () => authApi.passwordReset(code.trim(), password, identifier.trim() || undefined),
    onSuccess: () => setDone(true),
  });

  const resendMutation = useMutation({
    mutationFn: () => authApi.passwordForgot(identifier.trim()),
    onSuccess: (data) => {
      setCooldown(60);
      if (data?.phone_masked) setPhoneMasked(data.phone_masked);
      if (data?.email_masked) setEmailMasked(data.email_masked);
      toast.success(
        data?.message ||
          (isAr
            ? 'تم إرسال كود تحقق جديد.'
            : 'A new verification code has been sent.')
      );
    },
    onError: (err) => {
      toast.error(getFriendlyErrorMessage(err, lang));
    },
  });

  const handleResend = () => {
    if (cooldown > 0 || !identifier.trim()) return;
    resendMutation.mutate();
  };

  const isLengthOk = PASSWORD_RULES.minLength(password);
  const isUpperOk = PASSWORD_RULES.hasUpper(password);
  const isLowerOk = PASSWORD_RULES.hasLower(password);
  const isDigitOk = PASSWORD_RULES.hasDigit(password);
  const isPasswordValid = isLengthOk && isUpperOk && isLowerOk && isDigitOk;
  const isMatch = password && confirm && password === confirm;

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setLocalError(null);

    if (!code.trim()) {
      setLocalError(isAr ? 'يرجى إدخال كود التحقق' : 'Please enter the verification code');
      return;
    }
    if (!isPasswordValid) {
      setLocalError(
        isAr
          ? 'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل وتحتوي على حرف كبير وحرف صغير ورقم'
          : 'Password must be at least 8 characters and contain lowercase, uppercase and digits',
      );
      return;
    }
    if (password !== confirm) {
      setLocalError(isAr ? 'كلمتا المرور غير متطابقتين' : 'Passwords do not match');
      return;
    }

    mutation.mutate();
  };

  const apiErrorMessage = mutation.isError ? getFriendlyErrorMessage(mutation.error, lang) : null;
  const activeError = localError || apiErrorMessage;

  if (done) {
    return (
      <AuthShell
        title={isAr ? 'تم تغيير كلمة المرور بنجاح' : 'Password updated successfully'}
        subtitle={isAr ? 'يمكنك الآن تسجيل الدخول بكلمة المرور الجديدة.' : 'You can now sign in with your new password.'}
      >
        <div className="mt-8 flex flex-col items-center gap-4 text-center">
          <span className="flex h-16 w-16 items-center justify-center rounded-full bg-emerald-50 text-emerald-500 ring-4 ring-emerald-500/20 dark:bg-emerald-500/10 dark:text-emerald-400">
            <IconCheckCircle size={32} />
          </span>
          <p className="text-xs text-slate-600 dark:text-slate-300">
            {isAr
              ? 'تم تحديث كلمة المرور وإنهاء جميع الجلسات القديمة لأمان حسابك.'
              : 'Your password has been updated and old sessions were revoked for security.'}
          </p>
          <Button
            onClick={() => navigate('/login', { replace: true })}
            className="w-full rounded-xl bg-gradient-to-r from-teal-500 via-cyan-500 to-blue-600 py-3 text-xs font-black text-white shadow-[0_4px_18px_rgba(20,184,166,0.35)] hover:brightness-105 active:scale-95"
          >
            {isAr ? 'تسجيل الدخول الآن' : 'Sign In Now'}
          </Button>
        </div>
      </AuthShell>
    );
  }

  return (
    <AuthShell
      title={isAr ? 'تعيين كلمة مرور جديدة' : 'Set a new password'}
      subtitle={
        phoneMasked
          ? isAr
            ? `أدخل كود التحقق المكوّن من 6 أرقام المرسل عبر رسالة SMS إلى هاتفك المحمول مع كلمة المرور الجديدة.`
            : `Enter the 6-digit verification code sent via SMS to your mobile along with your new password.`
          : isAr
          ? `أدخل كود التحقق المكوّن من 6 أرقام المرسل إلى بريدك الإلكتروني مع كلمة المرور الجديدة.`
          : `Enter the 6-digit verification code sent to your email along with your new password.`
      }
    >
      <form onSubmit={handleSubmit} className="mt-6 space-y-4">
        {(phoneMasked || emailMasked) && (
          <div className="flex flex-wrap items-center gap-2">
            {phoneMasked && (
              <div className="inline-flex items-center gap-1.5 rounded-lg border border-teal-500/30 bg-teal-50/80 dark:bg-teal-950/40 px-2.5 py-1 text-xs font-bold text-teal-700 dark:text-teal-300 dir-ltr">
                <span>📱</span>
                <span>{phoneMasked}</span>
              </div>
            )}
            {emailMasked && (
              <div className="inline-flex items-center gap-1.5 rounded-lg border border-cyan-500/30 bg-cyan-50/80 dark:bg-cyan-950/40 px-2.5 py-1 text-xs font-bold text-cyan-700 dark:text-cyan-300 dir-ltr">
                <span>✉️</span>
                <span>{emailMasked}</span>
              </div>
            )}
          </div>
        )}

        {activeError && (
          <div className="rounded-xl border border-red-500/40 bg-red-50 dark:bg-red-950/40 p-3 text-xs font-semibold text-red-700 dark:text-red-200 flex items-start gap-2.5 animate-fade-in">
            <span className="shrink-0 text-red-500 mt-0.5">
              <IconAlertCircle size={16} />
            </span>
            <div className="flex-1 leading-relaxed">
              {activeError}
            </div>
          </div>
        )}

        {/* Identifier (Phone or Email) */}
        <div>
          <label className="block text-[11px] font-bold text-slate-700 dark:text-slate-300 mb-1">
            {isAr ? 'رقم الهاتف المحمول أو البريد الإلكتروني' : 'Mobile number or Email'}
          </label>
          <div className="relative">
            <span className="absolute start-3 top-1/2 -translate-y-1/2 text-slate-400">
              <IconMail size={15} />
            </span>
            <input
              type="text"
              required
              value={identifier}
              onChange={(e) => setIdentifier(e.target.value)}
              placeholder="01012345678 / user@pulseops.dev"
              className="w-full rounded-xl border border-slate-300/80 bg-slate-50/80 py-2.5 ps-9 pe-3 text-xs text-slate-900 placeholder:text-slate-400 focus:border-teal-500 focus:bg-white focus:outline-none dark:border-white/15 dark:bg-slate-950/60 dark:text-white dark:placeholder:text-slate-500 dark:focus:border-cyan-400 transition-all"
            />
          </div>
        </div>

        {/* 6-Digit Code */}
        <div>
          <div className="flex items-center justify-between mb-1">
            <label className="block text-[11px] font-bold text-slate-700 dark:text-slate-300">
              {isAr ? 'كود التحقق (6 أرقام)' : 'Verification Code (6 digits)'}
            </label>
            {identifier && (
              <button
                type="button"
                onClick={handleResend}
                disabled={cooldown > 0 || resendMutation.isPending}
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
            )}
          </div>
          <div className="relative">
            <span className="absolute start-3 top-1/2 -translate-y-1/2 text-slate-400">
              <IconShield size={15} />
            </span>
            <input
              type="text"
              required
              maxLength={10}
              value={code}
              onChange={(e) => setCode(e.target.value.trim())}
              placeholder="123456"
              className="w-full rounded-xl border border-slate-300/80 bg-slate-50/80 py-2.5 ps-9 pe-3 text-sm font-mono font-bold tracking-widest text-slate-900 placeholder:text-slate-400 focus:border-teal-500 focus:bg-white focus:outline-none dark:border-white/15 dark:bg-slate-950/60 dark:text-white dark:placeholder:text-slate-500 dark:focus:border-cyan-400 transition-all text-center sm:text-start"
            />
          </div>
        </div>

        {/* New Password */}
        <div>
          <label className="block text-[11px] font-bold text-slate-700 dark:text-slate-300 mb-1">
            {isAr ? 'كلمة المرور الجديدة' : 'New Password'}
          </label>
          <div className="relative">
            <span className="absolute start-3 top-1/2 -translate-y-1/2 text-slate-400">
              <IconLock size={15} />
            </span>
            <input
              type={showPassword ? 'text' : 'password'}
              required
              minLength={8}
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="••••••••"
              className="w-full rounded-xl border border-slate-300/80 bg-slate-50/80 py-2.5 ps-9 pe-9 text-xs text-slate-900 placeholder:text-slate-400 focus:border-teal-500 focus:bg-white focus:outline-none dark:border-white/15 dark:bg-slate-950/60 dark:text-white dark:placeholder:text-slate-500 dark:focus:border-cyan-400 transition-all"
            />
            <button
              type="button"
              onClick={() => setShowPassword(!showPassword)}
              className="absolute end-3 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-700 dark:hover:text-white"
            >
              {showPassword ? <IconEyeOff size={15} /> : <IconEye size={15} />}
            </button>
          </div>

          {/* Password Criteria Checklist */}
          {password.length > 0 && (
            <div className="mt-2 rounded-lg bg-slate-100/70 dark:bg-slate-950/50 p-2 space-y-1 text-[10px]">
              <div className="grid grid-cols-2 gap-1">
                <span className={`flex items-center gap-1 ${isLengthOk ? 'text-emerald-600 dark:text-emerald-400 font-bold' : 'text-slate-500'}`}>
                  {isLengthOk ? <IconCheck size={12} /> : '○'} {isAr ? '8 أحرف على الأقل' : 'At least 8 chars'}
                </span>
                <span className={`flex items-center gap-1 ${isUpperOk ? 'text-emerald-600 dark:text-emerald-400 font-bold' : 'text-slate-500'}`}>
                  {isUpperOk ? <IconCheck size={12} /> : '○'} {isAr ? 'حرف كبير (A-Z)' : 'Uppercase letter'}
                </span>
                <span className={`flex items-center gap-1 ${isLowerOk ? 'text-emerald-600 dark:text-emerald-400 font-bold' : 'text-slate-500'}`}>
                  {isLowerOk ? <IconCheck size={12} /> : '○'} {isAr ? 'حرف صغير (a-z)' : 'Lowercase letter'}
                </span>
                <span className={`flex items-center gap-1 ${isDigitOk ? 'text-emerald-600 dark:text-emerald-400 font-bold' : 'text-slate-500'}`}>
                  {isDigitOk ? <IconCheck size={12} /> : '○'} {isAr ? 'رقم (0-9)' : 'Number (0-9)'}
                </span>
              </div>
            </div>
          )}
        </div>

        {/* Confirm Password */}
        <div>
          <label className="block text-[11px] font-bold text-slate-700 dark:text-slate-300 mb-1">
            {isAr ? 'تأكيد كلمة المرور' : 'Confirm Password'}
          </label>
          <div className="relative">
            <span className="absolute start-3 top-1/2 -translate-y-1/2 text-slate-400">
              <IconLock size={15} />
            </span>
            <input
              type={showConfirm ? 'text' : 'password'}
              required
              minLength={8}
              value={confirm}
              onChange={(e) => setConfirm(e.target.value)}
              placeholder="••••••••"
              className="w-full rounded-xl border border-slate-300/80 bg-slate-50/80 py-2.5 ps-9 pe-9 text-xs text-slate-900 placeholder:text-slate-400 focus:border-teal-500 focus:bg-white focus:outline-none dark:border-white/15 dark:bg-slate-950/60 dark:text-white dark:placeholder:text-slate-500 dark:focus:border-cyan-400 transition-all"
            />
            <button
              type="button"
              onClick={() => setShowConfirm(!showConfirm)}
              className="absolute end-3 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-700 dark:hover:text-white"
            >
              {showConfirm ? <IconEyeOff size={15} /> : <IconEye size={15} />}
            </button>
          </div>
          {confirm.length > 0 && (
            <p className={`mt-1 text-[10px] font-bold ${isMatch ? 'text-emerald-600 dark:text-emerald-400' : 'text-red-500'}`}>
              {isMatch
                ? isAr
                  ? '✓ كلمتا المرور متطابقتان'
                  : '✓ Passwords match'
                : isAr
                ? '✕ كلمتا المرور غير متطابقتين'
                : '✕ Passwords do not match'}
            </p>
          )}
        </div>

        <Button
          type="submit"
          loading={mutation.isPending}
          disabled={!isPasswordValid || (confirm.length > 0 && !isMatch)}
          className="w-full rounded-xl bg-gradient-to-r from-teal-500 via-cyan-500 to-blue-600 py-3 text-xs font-black text-white shadow-[0_4px_18px_rgba(20,184,166,0.35)] hover:brightness-105 active:scale-95 disabled:opacity-50"
        >
          {isAr ? 'حفظ كلمة المرور الجديدة' : 'Save new password'}
        </Button>

        <p className="text-center text-xs text-slate-500 dark:text-slate-400">
          <Link to="/login" className="font-bold text-teal-600 hover:text-teal-700 dark:text-cyan-400 dark:hover:text-cyan-300 hover:underline">
            ← {isAr ? 'العودة لتسجيل الدخول' : 'Back to sign in'}
          </Link>
        </p>
      </form>
    </AuthShell>
  );
}
