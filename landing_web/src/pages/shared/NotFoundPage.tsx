import { Link, useNavigate } from 'react-router-dom';
import { Button } from '@/components/ui/Button';
import { Card, CardContent } from '@/components/ui/Card';
import { IconSearch } from '@/components/ui/icons';
import { useT, useLang } from '@/i18n';

export default function NotFoundPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const navigate = useNavigate();

  return (
    <div className="flex min-h-[68vh] items-center justify-center px-2 py-10">
      <Card className="w-full max-w-md">
        <CardContent className="relative flex flex-col items-center px-6 py-12 text-center sm:py-14">
          {/* Soft ambient glow — decorative only */}
          <div aria-hidden className="pointer-events-none absolute inset-x-0 top-0 h-40 bg-gradient-to-b from-primary-500/10 to-transparent" />

          <span className="relative mb-5 flex h-20 w-20 items-center justify-center rounded-3xl bg-gradient-to-br from-primary-500/15 to-cyan-500/10 text-primary-600 ring-1 ring-primary-500/25 dark:text-primary-300">
            <IconSearch size={34} />
          </span>

          <p className="bg-gradient-to-r from-primary-600 to-cyan-500 bg-clip-text text-6xl font-black tabular-nums tracking-tight text-transparent sm:text-7xl">
            404
          </p>
          <h1 className="mt-3 text-xl font-bold text-slate-900 dark:text-white">{t('common.pageNotFound')}</h1>
          <p className="mt-2 max-w-xs text-sm leading-relaxed text-slate-500 dark:text-slate-400">
            {t('common.pageDoesNotExist')}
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
