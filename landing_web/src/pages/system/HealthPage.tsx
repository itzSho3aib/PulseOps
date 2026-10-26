import { useQuery } from '@tanstack/react-query';
import { adminApi } from '@/api/admin';
import { PageHeader } from '@/components/PageHeader';
import { Badge } from '@/components/ui/Badge';
import { Card, CardContent } from '@/components/ui/Card';
import { ErrorState } from '@/components/ui/ErrorState';
import { Skeleton } from '@/components/ui/Skeleton';
import { useT, useLang } from '@/i18n';
import { formatDateTime } from '@/i18n/helpers';

export default function HealthPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const healthQuery = useQuery({
    queryKey: ['admin', 'health'],
    queryFn: () => adminApi.health(),
    refetchInterval: 30_000,
  });

  const h = healthQuery.data;

  return (
    <div className="mx-auto max-w-4xl space-y-6">
      <PageHeader title={t('nav.systemHealth')} description={t('system.healthPageDesc')} />

      {healthQuery.isError ? (
        <ErrorState
          title={isAr ? 'تعذر الوصول لخدمة الصحة' : 'Health endpoint unreachable'}
          description={t('system.healthUnreachable', { error: (healthQuery.error as Error)?.message ?? '' })}
          onRetry={() => healthQuery.refetch()}
          retryLabel={t('common.retry')}
        />
      ) : healthQuery.isLoading ? (
        <Skeleton className="h-80 rounded-2xl" />
      ) : h ? (
        <>
          {/* Status Hero Card */}
          <div className="rounded-2xl border border-emerald-500/20 bg-emerald-50/50 dark:bg-emerald-950/20 p-5 backdrop-blur-xl flex flex-wrap items-center justify-between gap-4">
            <div className="flex items-center gap-3.5">
              <div className="flex h-12 w-12 items-center justify-center rounded-2xl bg-emerald-600 text-white font-bold text-lg shadow-xs">
                <span className="h-3 w-3 rounded-full bg-white animate-ping" />
              </div>
              <div>
                <h3 className="text-base font-bold text-slate-900 dark:text-white">
                  {h.database === 'ok'
                    ? (isAr ? 'كافة الخدمات والأنظمة تعمل بكفاءة' : 'All Core Systems Operational')
                    : (isAr ? 'تنبيه: اضطراب في قاعدة البيانات' : 'Warning: Database Service Issue')}
                </h3>
                <p className="text-xs text-slate-500 dark:text-slate-400">
                  {isAr ? 'بيئة التشغيل:' : 'Environment:'} <span className="font-mono font-bold text-slate-700 dark:text-slate-300">{h.env}</span> • {isAr ? 'الإصدار:' : 'Build:'} <span className="font-mono">{h.version}</span>
                </p>
              </div>
            </div>
            <div className="flex items-center gap-2">
              <span className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-xl bg-emerald-100/80 dark:bg-emerald-900/40 text-emerald-800 dark:text-emerald-300 text-xs font-bold font-mono">
                {h.websocket_clients} {isAr ? 'عميل متصل' : 'WS Clients'}
              </span>
            </div>
          </div>

          <div className="grid gap-6 md:grid-cols-2">
            {/* Core Infrastructure */}
            <Card className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl">
              <div className="px-5 py-4 border-b border-slate-100 dark:border-white/5 font-bold text-sm text-slate-900 dark:text-white">
                {isAr ? 'البنية التحتية الأساسية' : 'Core Infrastructure'}
              </div>
              <CardContent className="divide-y divide-slate-100 dark:divide-white/5 p-0">
                <Row label={t('system.rowDatabase')} value={<Badge variant={h.database === 'ok' ? 'green' : 'red'} dot>{h.database.toUpperCase()}</Badge>} />
                <Row label={t('system.rowWebsocket')} value={<span className="font-mono text-sm font-bold text-teal-600 dark:text-teal-400">{h.websocket_clients} active</span>} />
                <Row label={t('system.rowEnvironment')} value={<Badge variant="gray">{h.env}</Badge>} />
                <Row label={t('system.rowVersion')} value={<span className="font-mono text-xs text-slate-600 dark:text-slate-400">{h.version}</span>} />
              </CardContent>
            </Card>

            {/* Integrations & Gateways */}
            <Card className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl">
              <div className="px-5 py-4 border-b border-slate-100 dark:border-white/5 font-bold text-sm text-slate-900 dark:text-white">
                {isAr ? 'التكاملات والخدمات المساعدة' : 'Integrations & External Services'}
              </div>
              <CardContent className="divide-y divide-slate-100 dark:divide-white/5 p-0">
                <Row label={t('system.rowGemini')} value={<Configured ok={h.gemini_configured} />} />
                <Row label={t('system.rowN8n')} value={<Configured ok={h.n8n_configured} />} />
                <Row label={t('system.rowSmtp')} value={<Configured ok={h.smtp_configured} />} />
                <Row
                  label={t('system.rowCheckedAt')}
                  value={<span className="text-xs tabular-nums text-slate-500 dark:text-slate-400">{formatDateTime(new Date().toISOString(), lang)}</span>}
                />
              </CardContent>
            </Card>
          </div>
        </>
      ) : null}
    </div>
  );
}

function Row({ label, value }: { label: string; value: React.ReactNode }) {
  return (
    <div className="flex items-center justify-between gap-3 px-5 py-3">
      <span className="min-w-0 shrink-0 text-sm font-medium text-slate-600 dark:text-slate-400">{label}</span>
      <span className="flex min-w-0 justify-end text-end">{value}</span>
    </div>
  );
}

function Configured({ ok }: { ok: boolean }) {
  const t = useT();
  return <Badge variant={ok ? 'green' : 'gray'} dot>{ok ? t('system.configuredBadge') : t('system.notConfiguredBadge')}</Badge>;
}
