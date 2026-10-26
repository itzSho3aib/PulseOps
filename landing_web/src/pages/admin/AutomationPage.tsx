import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { automationApi } from '@/api/automation';
import { PageHeader } from '@/components/PageHeader';
import { Alert } from '@/components/ui/Alert';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/Card';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { Skeleton } from '@/components/ui/Skeleton';
import { TBody, TD, TH, THead, TR, Table, TableRowCard } from '@/components/ui/Table';
import { useToast } from '@/components/ui/Toast';
import { useT, useLang, safeEnumT } from '@/i18n';
import { formatDateTime } from '@/i18n/helpers';

export default function AutomationPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const toast = useToast();
  const queryClient = useQueryClient();
  const [eventStatus, setEventStatus] = useState('');

  const statusQuery = useQuery({
    queryKey: ['automation', 'status'],
    queryFn: () => automationApi.status(),
  });

  const eventsQuery = useQuery({
    queryKey: ['automation', 'events', eventStatus],
    queryFn: () => automationApi.events({ status: eventStatus || undefined, page_size: 25 }),
  });

  const testMutation = useMutation({
    mutationFn: () => automationApi.test(),
    onSuccess: () => {
      toast.success(t('auto.testEventFired'), t('auto.checkEventsTable'));
      void queryClient.invalidateQueries({ queryKey: ['automation'] });
    },
    onError: (e) => toast.error(t('auto.testFailed'), e instanceof Error ? e.message : undefined),
  });

  const s = statusQuery.data;

  return (
    <div className="space-y-6">
      <PageHeader
        title={t('nav.automation')}
        description={t('auto.desc')}
        actions={
          <Button size="sm" onClick={() => testMutation.mutate()} loading={testMutation.isPending}>
            {t('auto.sendTestEvent')}
          </Button>
        }
      />

      {statusQuery.isLoading ? (
        <Skeleton className="h-28" />
      ) : statusQuery.isError ? (
        <ErrorState
          title={t('auto.failedStatus')}
          description={statusQuery.error instanceof Error ? statusQuery.error.message : undefined}
          onRetry={() => statusQuery.refetch()}
          retryLabel={t('common.retry')}
        />
      ) : s ? (
        <div className="grid gap-4 grid-cols-1 sm:grid-cols-2 lg:grid-cols-4">
          <ConfigCard label="n8n" ok={s.n8n_configured} detail={s.n8n_configured ? t('auto.webhookConfigured') : t('auto.notConfigured')} />
          <ConfigCard label={t('auto.webhookUrl')} ok={s.webhook_url_set} detail={s.webhook_url_set ? t('auto.set') : t('auto.missing')} />
          <ConfigCard label="SMTP" ok={s.smtp_configured} detail={s.smtp_configured ? t('auto.emailReady') : t('auto.emailsDisabled')} />
          <Card>
            <CardContent className="py-4">
              <p className="text-2xl font-bold tabular-nums text-slate-900 dark:text-slate-100">{s.recent_failures}</p>
              <p className="mt-0.5 text-xs font-medium uppercase tracking-wide text-slate-500 dark:text-slate-400">{t('auto.recentFailures')}</p>
              <p className="mt-1 break-words text-[11px] text-slate-400 dark:text-slate-500">
                {t('auto.pendingLast', { pending: s.pending_events, time: s.last_event_at ? formatDateTime(s.last_event_at, lang) : t('auto.never') })}
              </p>
            </CardContent>
          </Card>
        </div>
      ) : (
        <Alert variant="danger">{t('auto.failedStatus')}</Alert>
      )}

      <Card className="rounded-2xl border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl shadow-xs overflow-hidden">
        <CardHeader className="border-b border-slate-100 dark:border-white/[0.06] pb-4">
          <CardTitle className="flex flex-wrap items-center justify-between gap-3 text-base">
            <span className="font-bold text-slate-900 dark:text-white">{t('auto.recentEvents')}</span>
            <select
              value={eventStatus}
              onChange={(e) => setEventStatus(e.target.value)}
              className="h-10 rounded-xl border border-slate-200 dark:border-white/10 bg-slate-50 dark:bg-white/5 px-3 text-xs font-semibold text-slate-700 dark:text-slate-200 outline-none transition focus:border-teal-500 focus:ring-2 focus:ring-teal-500/20"
              aria-label={t('auto.filterEventsByStatus')}
            >
              <option value="">{t('auto.allStatuses')}</option>
              <option value="SENT">SENT</option>
              <option value="PENDING">PENDING</option>
              <option value="FAILED">FAILED</option>
            </select>
          </CardTitle>
        </CardHeader>
        <CardContent className="p-0">
          {eventsQuery.isLoading ? (
            <div className="space-y-2 p-5">
              {Array.from({ length: 4 }).map((_, i) => (
                <Skeleton key={i} className="h-12 rounded-xl" />
              ))}
            </div>
          ) : eventsQuery.isError ? (
            <div className="p-6">
              <ErrorState
                title={isAr ? 'تعذر تحميل الأحداث' : 'Failed to load events'}
                description={eventsQuery.error instanceof Error ? eventsQuery.error.message : undefined}
                onRetry={() => eventsQuery.refetch()}
                retryLabel={t('common.retry')}
              />
            </div>
          ) : (eventsQuery.data?.items ?? []).length === 0 ? (
            <div className="p-8">
              <EmptyState title={t('auto.noEvents')} description={t('auto.eventsWillAppear')} />
            </div>
          ) : (
            <>
              <div className="hidden md:block">
                <Table>
                  <THead>
                    <TR className="hover:bg-transparent">
                      <TH>{t('audit.thTime')}</TH>
                      <TH>{t('auto.thType')}</TH>
                      <TH>{t('common.status')}</TH>
                      <TH>{t('auto.thAttempts')}</TH>
                      <TH>{t('auto.thResponse')}</TH>
                      <TH>{t('auto.thError')}</TH>
                    </TR>
                  </THead>
                  <TBody>
                    {(eventsQuery.data?.items ?? []).map((e) => (
                      <TR key={e.id}>
                        <TD className="whitespace-nowrap text-xs font-mono text-slate-500 dark:text-slate-400">{formatDateTime(e.created_at, lang)}</TD>
                        <TD className="text-xs font-semibold text-slate-800 dark:text-slate-200">{e.event_type}</TD>
                        <TD>
                          <Badge variant={e.status === 'SENT' ? 'green' : e.status === 'FAILED' ? 'red' : 'amber'}>{safeEnumT(t, 'status', e.status)}</Badge>
                        </TD>
                        <TD className="font-mono text-xs">{e.attempts}</TD>
                        <TD className="text-xs font-mono">{e.response_code ?? '—'}</TD>
                        <TD className="max-w-64 truncate text-xs text-red-600 dark:text-red-400" title={e.last_error ?? undefined}>
                          {e.last_error ?? '—'}
                        </TD>
                      </TR>
                    ))}
                  </TBody>
                </Table>
              </div>

              <div className="space-y-2 p-4 md:hidden">
                {(eventsQuery.data?.items ?? []).map((e) => (
                  <TableRowCard
                    key={e.id}
                    title={e.event_type}
                    subtitle={e.last_error ?? undefined}
                    fields={[
                      { label: t('audit.thTime'), value: formatDateTime(e.created_at, lang) },
                      { label: t('auto.thAttempts'), value: String(e.attempts) },
                      { label: t('auto.thResponse'), value: String(e.response_code ?? '—') },
                    ]}
                    badge={
                      <Badge variant={e.status === 'SENT' ? 'green' : e.status === 'FAILED' ? 'red' : 'amber'} dot={e.status === 'PENDING'}>
                        {safeEnumT(t, 'status', e.status)}
                      </Badge>
                    }
                  />
                ))}
              </div>
            </>
          )}
        </CardContent>
      </Card>
    </div>
  );
}

function ConfigCard({ label, ok, detail }: { label: string; ok: boolean; detail: string }) {
  const t = useT();
  return (
    <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl p-5 shadow-xs">
      <div className="flex items-center justify-between">
        <p className="text-sm font-bold text-slate-800 dark:text-slate-200">{label}</p>
        <Badge variant={ok ? 'green' : 'gray'} dot>
          {ok ? t('auto.ok') : t('auto.off')}
        </Badge>
      </div>
      <p className="mt-2 text-xs text-slate-500 dark:text-slate-400 font-medium">{detail}</p>
    </div>
  );
}
