import { useQuery } from '@tanstack/react-query';
import { useMemo } from 'react';
import { auditApi } from '@/api/audit';
import { PageHeader } from '@/components/PageHeader';
import { Badge } from '@/components/ui/Badge';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/Card';
import { Skeleton } from '@/components/ui/Skeleton';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { TBody, TD, TH, THead, TR, Table, TableRowCard } from '@/components/ui/Table';
import { useT, useLang, safeEnumT } from '@/i18n';
import { formatDateTime } from '@/i18n/helpers';
import type { AiAuditLog } from '@/types/api';

export default function AiUsagePage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const query = useQuery({
    queryKey: ['audit', 'ai-usage'],
    queryFn: () => auditApi.aiLogs({ page_size: 100 }),
  });

  const items = query.data?.items ?? [];

  const usage = useMemo(() => {
    const byTool = new Map<string, number>();
    const byStatus = new Map<string, number>();
    let latencySum = 0;
    let latencyCount = 0;
    for (const log of items) {
      const tool = log.tool_requested ?? 'chat_only';
      byTool.set(tool, (byTool.get(tool) ?? 0) + 1);
      byStatus.set(log.execution_status, (byStatus.get(log.execution_status) ?? 0) + 1);
      if (log.latency_ms != null) {
        latencySum += log.latency_ms;
        latencyCount += 1;
      }
    }
    const users = new Set(items.map((i) => i.user_id).filter(Boolean));
    return {
      byTool: Array.from(byTool.entries()).sort((a, b) => b[1] - a[1]),
      byStatus: Array.from(byStatus.entries()).sort((a, b) => b[1] - a[1]),
      avgLatency: latencyCount > 0 ? Math.round(latencySum / latencyCount) : null,
      uniqueUsers: users.size,
    };
  }, [items]);

  return (
    <div className="space-y-6">
      <PageHeader title={t('nav.aiUsage')} description={t('system.aiUsageDescPage')} />

      <div className="grid gap-4 grid-cols-2 lg:grid-cols-4">
        <Stat label={t('system.interactions')} value={query.isLoading ? '…' : String(items.length)} />
        <Stat label={t('system.uniqueUsers')} value={query.isLoading ? '…' : String(usage.uniqueUsers)} />
        <Stat label={t('system.avgLatency')} value={usage.avgLatency != null ? `${usage.avgLatency} ms` : '—'} />
        <Stat
          label={t('system.successRate')}
          value={
            items.length > 0
              ? `${Math.round(
                  (items.filter((i) => i.execution_status === 'OK' || i.execution_status === 'SUCCESS').length / items.length) * 100,
                )}%`
              : '—'
          }
        />
      </div>

      {query.isError && (
        <ErrorState
          title={isAr ? 'تعذر تحميل بيانات الاستخدام' : 'Failed to load AI usage'}
          description={query.error instanceof Error ? query.error.message : undefined}
          onRetry={() => query.refetch()}
          retryLabel={t('common.retry')}
        />
      )}

      <div className="grid gap-4 md:grid-cols-2">
        <Card>
          <CardHeader>
            <CardTitle>{t('system.toolCalls')}</CardTitle>
          </CardHeader>
          <CardContent>
            {query.isLoading ? (
              <Skeleton className="h-32" />
            ) : usage.byTool.length === 0 ? (
              <EmptyState title={t('system.noToolUsage')} />
            ) : (
              <ul className="space-y-2">
                {usage.byTool.map(([tool, count]) => (
                  <li key={tool} className="flex items-center justify-between text-sm">
                    <span className="font-mono text-xs text-slate-700 dark:text-slate-300">{tool}</span>
                    <Badge variant="teal">{count}</Badge>
                  </li>
                ))}
              </ul>
            )}
          </CardContent>
        </Card>

        <Card>
          <CardHeader>
            <CardTitle>{t('system.executionOutcomes')}</CardTitle>
          </CardHeader>
          <CardContent>
            {query.isLoading ? (
              <Skeleton className="h-32" />
            ) : usage.byStatus.length === 0 ? (
              <EmptyState title={t('manager.noData')} />
            ) : (
              <ul className="space-y-2">
                {usage.byStatus.map(([status, count]) => (
                  <li key={status} className="flex items-center justify-between text-sm">
                    <Badge variant={status === 'OK' || status === 'SUCCESS' ? 'green' : status === 'DEGRADED' ? 'amber' : 'red'}>
                      {safeEnumT(t, 'status', status)}
                    </Badge>
                    <span className="text-sm font-semibold text-slate-700 dark:text-slate-300">{count}</span>
                  </li>
                ))}
              </ul>
            )}
          </CardContent>
        </Card>
      </div>

      <Card className="rounded-2xl border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl shadow-xs overflow-hidden">
        <CardHeader className="border-b border-slate-100 dark:border-white/[0.06] pb-4">
          <CardTitle className="text-base font-bold text-slate-900 dark:text-white">{t('system.latestInteractions')}</CardTitle>
        </CardHeader>
        <CardContent className="p-0">
          {query.isLoading ? (
            <div className="space-y-2 p-5">
              {Array.from({ length: 5 }).map((_, i) => (
                <Skeleton key={i} className="h-12 rounded-xl" />
              ))}
            </div>
          ) : items.length === 0 ? (
            <div className="p-8">
              <EmptyState title={t('system.noAiActivity')} description={t('system.conversationsSummarized')} />
            </div>
          ) : (
            <>
              <div className="hidden md:block">
                <Table>
                  <THead>
                    <TR className="hover:bg-transparent">
                      <TH>{t('audit.thTime')}</TH>
                      <TH>{t('audit.thUser')}</TH>
                      <TH>{t('audit.thIntent')}</TH>
                      <TH>{t('audit.thTool')}</TH>
                      <TH>{t('common.status')}</TH>
                    </TR>
                  </THead>
                  <TBody>
                    {items.slice(0, 20).map((log: AiAuditLog) => (
                      <TR key={log.id}>
                        <TD className="whitespace-nowrap text-xs font-mono text-slate-500 dark:text-slate-400">{formatDateTime(log.created_at, lang)}</TD>
                        <TD className="text-xs font-medium text-slate-700 dark:text-slate-300">{log.user_email ?? '—'}</TD>
                        <TD className="text-xs font-semibold text-slate-800 dark:text-slate-200">{log.intent ?? '—'}</TD>
                        <TD className="font-mono text-xs text-teal-600 dark:text-teal-400">{log.tool_requested ?? 'chat'}</TD>
                        <TD>
                          <Badge variant={log.execution_status === 'OK' ? 'green' : 'amber'}>{log.execution_status}</Badge>
                        </TD>
                      </TR>
                    ))}
                  </TBody>
                </Table>
              </div>

              <div className="space-y-2 p-4 md:hidden">
                {items.slice(0, 20).map((log: AiAuditLog) => (
                  <TableRowCard
                    key={log.id}
                    title={log.intent ?? log.tool_requested ?? '—'}
                    subtitle={log.user_email ?? '—'}
                    fields={[
                      { label: t('audit.thTime'), value: formatDateTime(log.created_at, lang) },
                      { label: t('audit.thTool'), value: log.tool_requested ?? '—' },
                    ]}
                    badge={<Badge variant={log.execution_status === 'OK' ? 'green' : 'amber'}>{log.execution_status}</Badge>}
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

function Stat({ label, value }: { label: string; value: string }) {
  return (
    <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl p-5 shadow-xs">
      <p className="truncate text-2xl font-black tabular-nums text-slate-900 dark:text-slate-100">{value}</p>
      <p className="mt-1 text-xs font-bold uppercase tracking-wide text-slate-500 dark:text-slate-400">{label}</p>
    </div>
  );
}
