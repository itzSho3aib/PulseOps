import { useQuery } from '@tanstack/react-query';
import { useState } from 'react';
import { auditApi } from '@/api/audit';
import { PageHeader } from '@/components/PageHeader';
import { Button } from '@/components/ui/Button';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { Input } from '@/components/ui/Input';
import { Skeleton } from '@/components/ui/Skeleton';
import { TBody, TD, TH, THead, TR, Table, TableRowCard } from '@/components/ui/Table';
import { useT, useLang } from '@/i18n';
import type { AuditLog } from '@/types/api';

export default function AuditLogsPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const [action, setAction] = useState('');
  const [userId, setUserId] = useState('');
  const [dateFrom, setDateFrom] = useState('');
  const [dateTo, setDateTo] = useState('');
  const [page, setPage] = useState(1);

  const query = useQuery({
    queryKey: ['audit', 'logs', { action, userId, dateFrom, dateTo, page }],
    queryFn: () =>
      auditApi.logs({
        action: action || undefined,
        user_id: userId || undefined,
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
    <div className="space-y-4">
      <PageHeader title={t('nav.auditLogs')} description={t('audit.logsDesc')} />

      {/* Filter Toolbar */}
      <div className="grid gap-3 rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl grid-cols-1 sm:grid-cols-2 lg:grid-cols-4">
        <Input label={t('audit.actionLabel')} value={action} onChange={(e) => { setAction(e.target.value); setPage(1); }} placeholder="e.g. appointment.cancel" />
        <Input label={t('audit.userId')} value={userId} onChange={(e) => { setUserId(e.target.value); setPage(1); }} placeholder="uuid" />
        <Input label={t('common.from')} type="date" value={dateFrom} onChange={(e) => { setDateFrom(e.target.value); setPage(1); }} />
        <Input label={t('common.to')} type="date" value={dateTo} onChange={(e) => { setDateTo(e.target.value); setPage(1); }} />
      </div>

      <div>
        {query.isLoading ? (
          <div className="space-y-2 rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 backdrop-blur-xl">
            {Array.from({ length: 6 }).map((_, i) => (
              <Skeleton key={i} className="h-12 rounded-xl" />
            ))}
          </div>
        ) : query.isError ? (
          <ErrorState
            title={isAr ? 'تعذر تحميل سجلات التدقيق' : 'Failed to load audit logs'}
            description={query.error instanceof Error ? query.error.message : undefined}
            onRetry={() => query.refetch()}
            retryLabel={t('common.retry')}
          />
        ) : items.length === 0 ? (
          <EmptyState title={t('audit.noEntries')} description={t('audit.noActivityMatched')} />
        ) : (
          <>
            <div className="hidden overflow-hidden rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl md:block">
              <Table>
                <THead>
                  <TR className="hover:bg-transparent bg-slate-50/70 dark:bg-white/[0.02]">
                    <TH>{t('audit.thTime')}</TH>
                    <TH>{t('audit.thUser')}</TH>
                    <TH>{t('audit.thAction')}</TH>
                    <TH>{t('audit.thResource')}</TH>
                    <TH>{t('audit.thIp')}</TH>
                    <TH>{t('audit.thDetails')}</TH>
                  </TR>
                </THead>
                <TBody>
                  {items.map((log) => <Row key={log.id} log={log} />)}
                </TBody>
              </Table>
            </div>

            <div className="space-y-3 md:hidden">
              {items.map((log) => (
                <TableRowCard
                  key={log.id}
                  title={log.action}
                  subtitle={log.user_email ?? log.user_id?.slice(0, 8) ?? t('audit.system')}
                  fields={[
                    { label: t('audit.thTime'), value: new Date(log.created_at).toLocaleString() },
                    {
                      label: t('audit.thResource'),
                      value: log.resource_type
                        ? `${log.resource_type}${log.resource_id ? ` #${log.resource_id.slice(0, 8)}` : ''}`
                        : '—',
                    },
                    { label: t('audit.thIp'), value: log.ip_address ?? '—' },
                  ]}
                />
              ))}
            </div>

            <div className="flex flex-wrap items-center justify-between gap-3 border-t border-slate-100 dark:border-white/10 px-4 py-3.5">
              <p className="min-w-0 text-xs text-slate-500 dark:text-slate-400 font-medium">
                {t('audit.pageInfo', { page: query.data?.page ?? 1, totalPages, total })}
              </p>
              <div className="flex gap-2">
                <Button size="sm" className="rounded-xl px-4" variant="secondary" disabled={page <= 1} onClick={() => setPage((p) => p - 1)}>
                  {t('common.previous')}
                </Button>
                <Button size="sm" className="rounded-xl px-4" variant="secondary" disabled={page >= totalPages} onClick={() => setPage((p) => p + 1)}>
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

function Row({ log }: { log: AuditLog }) {
  const t = useT();
  return (
    <TR>
      <TD className="whitespace-nowrap text-xs">{new Date(log.created_at).toLocaleString()}</TD>
      <TD className="text-xs">{log.user_email ?? log.user_id?.slice(0, 8) ?? t('audit.system')}</TD>
      <TD>
        <span className="rounded bg-slate-100 dark:bg-slate-800 px-1.5 py-0.5 font-mono text-[11px] text-slate-700 dark:text-slate-300">{log.action}</span>
      </TD>
      <TD className="text-xs">
        {log.resource_type ?? '—'}
        {log.resource_id ? <span className="ms-1 font-mono text-[10px] text-slate-400 dark:text-slate-500">{log.resource_id.slice(0, 8)}</span> : null}
      </TD>
      <TD className="font-mono text-[11px]">{log.ip_address ?? '—'}</TD>
      <TD className="max-w-56 truncate text-[11px] text-slate-500 dark:text-slate-400" title={log.details ? JSON.stringify(log.details) : undefined}>
        {log.details ? JSON.stringify(log.details) : '—'}
      </TD>
    </TR>
  );
}
