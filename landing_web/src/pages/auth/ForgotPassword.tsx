import { useState } from 'react';
import { Link, useLocation, useNavigate } from 'react-router-dom';
import { useMutation } from '@tanstack/react-query';
import { useLang } from '@/i18n';
import { authApi } from '@/api/auth';
import { Button } from '@/components/ui/Button';
import { AuthShell } from './AuthShell';
import { Input } from '@/components/ui/Input';
import { getFriendlyErrorMessage } from '@/lib/apiErrors';
import { IconArrowRight, IconMail, IconAlertCircle } from '@/components/ui/icons';

const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const PHONE_REGEX = /^(\+?[0-9\s\-()]{8,20})$/;

export default function ForgotPassword() {
  const { lang } = useLang();
  const navigate = useNavigate();
  const location = useLocation();
  const initialTarget =
    (location.state as { identifier?: string; email?: string } | undefined)?.identifier ||
    (location.state as { identifier?: string; email?: string } | undefined)?.email ||
    new URLSearchParams(location.search).get('target') ||
    new URLSearchParams(location.search).get('email') ||
    '';
  const [identifier, setIdentifier] = useState(initialTarget);
  const [clientError, setClientError] = useState<string | null>(null);
  const isAr = lang === 'ar';

  const mutation = useMutation({
    mutationFn: () => authApi.passwordForgot(identifier.trim()),
    onSuccess: (data) => {
      navigate(`/reset-password?sent=1&target=${encodeURIComponent(identifier.trim())}`, {
        state: {
          identifier: identifier.trim(),
          email: data?.target || identifier.trim(),
          channel: data?.channel,
          phone_masked: data?.phone_masked,
          email_masked: data?.email_masked,
          message: data?.message,
        },
      });
    },
  });

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setClientError(null);
    const trimmed = identifier.trim();
    if (!trimmed) {
      setClientError(isAr ? 'يرجى إدخال رقم الهاتف أو البريد الإلكتروني' : 'Please enter your mobile number or email address');
      return;
    }
    const isEmail = EMAIL_REGEX.test(trimmed);
    const isPhone = PHONE_REGEX.test(trimmed.replace(/\s+/g, ''));
    if (!isEmail && !isPhone) {
      setClientError(
        isAr
          ? 'يرجى إدخال رقم هاتف محمول صالح (مثال: 01012345678) أو بريد إلكتروني صحيح'
          : 'Please enter a valid mobile number (e.g. 01012345678) or email'
      );
      return;
    }
    mutation.mutate();
  };

  const errorMessage = clientError || (mutation.isError ? getFriendlyErrorMessage(mutation.error, lang) : null);

  return (
    <AuthShell
      title={isAr ? 'استعادة كلمة المرور' : 'Reset your password'}
      subtitle={
        isAr
          ? 'أدخل رقم هاتفك المحمول أو بريدك الإلكتروني، وسنرسل لك كود تحقق مكوّن من 6 أرقام لإعادة تعيين كلمة المرور.'
          : 'Enter your mobile number or email, and we will send a 6-digit verification code to reset your password.'
      }
    >
      <form onSubmit={handleSubmit} className="mt-6 space-y-4">
        {errorMessage && (
          <div className="rounded-xl border border-red-500/40 bg-red-50 dark:bg-red-950/40 p-3 text-xs font-semibold text-red-700 dark:text-red-200 flex items-start gap-2.5 animate-fade-in">
            <span className="shrink-0 text-red-500 mt-0.5">
              <IconAlertCircle size={16} />
            </span>
            <div className="flex-1 leading-relaxed">
              {errorMessage}
            </div>
          </div>
        )}

        <Input
          type="text"
          required
          label={isAr ? 'رقم الهاتف المحمول أو البريد الإلكتروني' : 'Mobile number or Email address'}
          placeholder={isAr ? '01012345678 أو name@example.com' : '01012345678 or name@example.com'}
          value={identifier}
          onChange={(e) => {
            setIdentifier(e.target.value);
            if (clientError) setClientError(null);
          }}
          leading={<IconMail size={15} />}
          error={clientError}
        />

        <Button
          type="submit"
          loading={mutation.isPending}
          className="w-full rounded-xl bg-gradient-to-r from-teal-500 via-cyan-500 to-blue-600 text-xs font-black text-white shadow-[0_4px_18px_rgba(20,184,166,0.35)] hover:brightness-105 active:scale-95"
        >
          {isAr ? 'إرسال كود التحقق' : 'Send verification code'} <IconArrowRight size={14} />
        </Button>

        <p className="text-center text-xs text-slate-500 dark:text-slate-400">
          {isAr ? 'تذكرت كلمة المرور؟' : 'Remembered it?'}{' '}
          <Link to="/login" className="font-bold text-teal-600 hover:text-teal-700 dark:text-cyan-400 dark:hover:text-cyan-300 hover:underline">
            {isAr ? 'تسجيل الدخول' : 'Sign in'}
          </Link>
        </p>
      </form>
    </AuthShell>
  );
}
