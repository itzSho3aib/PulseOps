import { useQuery } from '@tanstack/react-query';
import { useState } from 'react';
import { auditApi } from '@/api/audit';
import { PageHeader } from '@/components/PageHeader';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { Input } from '@/components/ui/Input';
import { Skeleton } from '@/components/ui/Skeleton';
import { TBody, TD, TH, THead, TR, Table, TableRowCard } from '@/components/ui/Table';
import { useT, useLang, safeEnumT } from '@/i18n';
import type { AiAuditLog } from '@/types/api';

export default function AiAuditPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const [userId, setUserId] = useState('');
  const [tool, setTool] = useState('');
  const [status, setStatus] = useState('');
  const [dateFrom, setDateFrom] = useState('');
  const [dateTo, setDateTo] = useState('');
  const [page, setPage] = useState(1);

  const query = useQuery({
    queryKey: ['audit', 'ai', { userId, tool, status, dateFrom, dateTo, page }],
    queryFn: () =>
      auditApi.aiLogs({
        user_id: userId || undefined,
        tool: tool || undefined,
        status: status || undefined,
        date_from: dateFrom || undefined,
        date_to: dateTo || undefined,
        page,
        page_size: 25,
      }),
  });

  const items = query.data?.items ?? [];
  const total = query.data?.total ?? 0;
  const totalPages = Math.max(1, Math.ceil(total / 25));

  return (
    <div className="space-y-6">
      <PageHeader
        title={t('nav.aiAuditLogs')}
        description={t('audit.aiDesc')}
      />

      {/* Filter Toolbar */}
      <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl p-4 sm:p-5 shadow-xs">
        <div className="grid gap-3 grid-cols-1 sm:grid-cols-2 md:grid-cols-3 lg:grid-cols-5">
          <Input label={t('audit.userId')} value={userId} onChange={(e) => { setUserId(e.target.value); setPage(1); }} placeholder="uuid" />
          <Input label={t('audit.toolLabel')} value={tool} onChange={(e) => { setTool(e.target.value); setPage(1); }} placeholder="e.g. book_appointment" />
          <Input label={t('common.status')} value={status} onChange={(e) => { setStatus(e.target.value); setPage(1); }} placeholder="e.g. OK" />
          <Input label={t('common.from')} type="date" value={dateFrom} onChange={(e) => { setDateFrom(e.target.value); setPage(1); }} />
          <Input label={t('common.to')} type="date" value={dateTo} onChange={(e) => { setDateTo(e.target.value); setPage(1); }} />
        </div>
      </div>

      <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl shadow-xs overflow-hidden">
        {query.isLoading ? (
          <div className="space-y-2 p-5">
            {Array.from({ length: 6 }).map((_, i) => (
              <Skeleton key={i} className="h-12 rounded-xl" />
            ))}
          </div>
        ) : query.isError ? (
          <div className="p-6">
            <ErrorState
              title={isAr ? 'تعذر تحميل سجلات التدقيق' : 'Failed to load audit logs'}
              description={query.error instanceof Error ? query.error.message : undefined}
              onRetry={() => query.refetch()}
              retryLabel={t('common.retry')}
            />
          </div>
        ) : items.length === 0 ? (
          <div className="p-8">
            <EmptyState title={t('audit.noAiLogs')} description={t('audit.willBeRecorded')} />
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
                    <TH>{t('audit.thSafety')}</TH>
                    <TH>{t('common.status')}</TH>
                    <TH>{t('audit.thLatency')}</TH>
                  </TR>
                </THead>
                <TBody>
                  {items.map((log) => <Row key={log.id} log={log} />)}
                </TBody>
              </Table>
            </div>

            <div className="space-y-2 p-4 md:hidden">
              {items.map((log) => (
                <TableRowCard
                  key={log.id}
                  title={log.intent ?? log.tool_requested ?? '—'}
                  subtitle={log.user_email ?? log.user_id?.slice(0, 8) ?? '—'}
                  fields={[
                    { label: t('audit.thTime'), value: new Date(log.created_at).toLocaleString() },
                    { label: t('audit.thTool'), value: log.tool_requested ?? '—' },
                    { label: t('audit.thLatency'), value: log.latency_ms != null ? `${log.latency_ms} ms` : '—' },
                  ]}
                  badge={<ExecutionBadge log={log} />}
                />
              ))}
            </div>

            <div className="flex flex-wrap items-center justify-between gap-2 border-t border-slate-200/80 dark:border-white/10 px-5 py-4 bg-slate-50/50 dark:bg-white/[0.02]">
              <p className="min-w-0 text-xs font-medium text-slate-500 dark:text-slate-400">
                {t('audit.pageInfo', { page: query.data?.page ?? 1, totalPages, total })}
              </p>
              <div className="flex gap-2">
                <Button size="sm" className="h-9 px-4 rounded-xl" variant="secondary" disabled={page <= 1} onClick={() => setPage((p) => p - 1)}>
                  {t('common.previous')}
                </Button>
                <Button size="sm" className="h-9 px-4 rounded-xl" variant="secondary" disabled={page >= totalPages} onClick={() => setPage((p) => p + 1)}>
                  {t('common.next')}
                </Button>
              </div>
            </div>
          </>
        )}
      </div>
    </div>
  );
}

function Row({ log }: { log: AiAuditLog }) {
  const t = useT();
  const statusVariant = log.execution_status === 'OK' || log.execution_status === 'SUCCESS' ? 'green' : log.execution_status === 'DEGRADED' ? 'amber' : 'red';
  return (
    <TR>
      <TD className="whitespace-nowrap text-xs">{new Date(log.created_at).toLocaleString()}</TD>
      <TD className="text-xs">{log.user_email ?? log.user_id?.slice(0, 8) ?? '—'}</TD>
      <TD className="text-xs">{log.intent ?? '—'}</TD>
      <TD className="font-mono text-[11px]">{log.tool_requested ?? '—'}</TD>
      <TD>
        {log.safety_result ? (
          <Badge variant={log.safety_result === 'PASS' ? 'green' : 'amber'}>{safeEnumT(t, 'status', log.safety_result)}</Badge>
        ) : (
          '—'
        )}
      </TD>
      <TD>
        <Badge variant={statusVariant}>{safeEnumT(t, 'status', log.execution_status)}</Badge>
      </TD>
      <TD className="text-xs">{log.latency_ms != null ? `${log.latency_ms} ms` : '—'}</TD>
    </TR>
  );
}

function ExecutionBadge({ log }: { log: AiAuditLog }) {
  const t = useT();
  const statusVariant = log.execution_status === 'OK' || log.execution_status === 'SUCCESS' ? 'green' : log.execution_status === 'DEGRADED' ? 'amber' : 'red';
  return <Badge variant={statusVariant}>{safeEnumT(t, 'status', log.execution_status)}</Badge>;
}
