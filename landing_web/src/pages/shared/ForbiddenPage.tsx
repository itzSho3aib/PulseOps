import { Link, useNavigate } from 'react-router-dom';
import { Button } from '@/components/ui/Button';
import { Card, CardContent } from '@/components/ui/Card';
import { IconLock } from '@/components/ui/icons';
import { useT, useLang } from '@/i18n';

export default function ForbiddenPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const navigate = useNavigate();

  return (
    <div className="flex min-h-[68vh] items-center justify-center px-2 py-10">
      <Card className="w-full max-w-md">
        <CardContent className="relative flex flex-col items-center px-6 py-12 text-center sm:py-14">
          {/* Soft ambient glow — decorative only */}
          <div aria-hidden className="pointer-events-none absolute inset-x-0 top-0 h-40 bg-gradient-to-b from-red-500/10 to-transparent" />

          <span className="relative mb-5 flex h-20 w-20 items-center justify-center rounded-3xl bg-gradient-to-br from-red-500/15 to-rose-500/10 text-red-600 ring-1 ring-red-500/25 dark:text-red-300">
            <IconLock size={32} />
          </span>

          <h1 className="text-xl font-bold text-slate-900 dark:text-white sm:text-2xl">
            {t('common.accessDenied')}
          </h1>
          <p className="mt-2 max-w-xs text-sm leading-relaxed text-slate-500 dark:text-slate-400">
            {t('common.roleNoAccess')}
          </p>
          <p className="mt-1.5 max-w-xs text-xs leading-relaxed text-slate-400 dark:text-slate-500">
            {isAr
              ? 'تحتاج صلاحية إضافية لفتح هذه الصفحة — اطلبها من مدير النظام إن كنت بحاجتها.'
              : 'This page needs extra permissions — ask a system admin if you need access.'}
          </p>

          <div className="mt-7 flex w-full flex-col gap-2.5 sm:w-auto sm:flex-row">
            <Link to="/" className="w-full sm:w-auto">
              <Button className="w-full min-h-11">{t('common.backToDashboard')}</Button>
            </Link>
            <Button
              variant="secondary"
              className="w-full min-h-11 sm:w-auto"
              onClick={() => navigate(-1)}
            >
              {isAr ? 'العودة للخلف' : 'Go back'}
            </Button>
          </div>
        </CardContent>
      </Card>
    </div>
  );
}
