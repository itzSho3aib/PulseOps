import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { Link } from 'react-router-dom';
import { queuesApi } from '@/api/queues';
import { PageHeader } from '@/components/PageHeader';
import { WalkInDialog } from '@/components/WalkInDialog';
import { Button } from '@/components/ui/Button';
import { Card, CardContent } from '@/components/ui/Card';
import { QueueStatusBadge } from '@/components/StatusBadge';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { OperationalSummary } from '@/components/ui/OperationalSummary';
import { IconUserPlus } from '@/components/ui/icons';
import { useT, useLang } from '@/i18n';
import { localizeDepartment } from '@/i18n/helpers';
import { relativeTime } from '@/lib/utils';

export default function WalkInsPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const [walkInOpen, setWalkInOpen] = useState(false);

  const queuesQuery = useQuery({
    queryKey: ['queues', 'walk-ins-board'],
    queryFn: () => queuesApi.list({}),
    refetchInterval: 30_000,
  });

  const walkIns = (queuesQuery.data ?? [])
    .flatMap((q) => q.entries.map((e) => ({ ...e, queue: q })))
    .filter((e) => e.entry_type.toUpperCase().includes('WALK') || !e.appointment_id);

  const waitingCount = walkIns.filter((e) => e.status === 'WAITING').length;
  const servedCount = walkIns.filter((e) => e.status === 'DONE' || e.status === 'SKIPPED').length;

  return (
    <div>
      <PageHeader
        title={t('nav.walkIns')}
        description={t('reception.walkInsDesc')}
        actions={
          <Button size="sm" className="min-h-11" onClick={() => setWalkInOpen(true)}>
            <IconUserPlus size={15} /> {t('reception.newWalkIn')}
          </Button>
        }
      />

      {/* Phones-only summary; the full list below stays the focus */}
      <OperationalSummary
        title={isAr ? 'الفوريون اليوم' : "Today's Walk-ins"}
        metrics={[
          {
            label: isAr ? 'إجمالي الفوريين' : 'Total walk-ins',
            value: queuesQuery.isError ? '—' : walkIns.length,
            loading: queuesQuery.isLoading,
            tone: 'info',
          },
          {
            label: isAr ? 'في الانتظار' : 'Waiting',
            value: queuesQuery.isError ? '—' : waitingCount,
            loading: queuesQuery.isLoading,
            tone: waitingCount > 0 ? 'warning' : 'good',
          },
          {
            label: isAr ? 'تمت خدمتهم / تخطيهم' : 'Served / skipped',
            value: queuesQuery.isError ? '—' : servedCount,
            loading: queuesQuery.isLoading,
            tone: 'good',
          },
        ]}
      />

      <Card>
        <CardContent className="p-0">
          {queuesQuery.isError ? (
            <ErrorState
              title={isAr ? 'تعذر تحميل قائمة الفوريين' : 'Could not load walk-ins'}
              description={
                isAr
                  ? 'حدث خطأ أثناء جلب قائمة المرضى الفوريين. أعد المحاولة.'
                  : 'Something went wrong while loading the walk-in list. Please try again.'
              }
              onRetry={() => void queuesQuery.refetch()}
              retryLabel={isAr ? 'إعادة المحاولة' : 'Retry'}
            />
          ) : queuesQuery.isLoading ? (
            <div className="space-y-2 p-4">
              {Array.from({ length: 4 }).map((_, i) => (
                <div key={i} className="h-12 animate-pulse rounded-lg bg-slate-100 dark:bg-slate-800" />
              ))}
            </div>
          ) : walkIns.length === 0 ? (
            <EmptyState
              title={t('reception.noWalkInsToday')}
              description={t('reception.walkInsWillAppear')}
              icon={<IconUserPlus size={22} />}
              action={
                <Button size="sm" className="min-h-11" onClick={() => setWalkInOpen(true)}>
                  {t('reception.registerAWalkIn')}
                </Button>
              }
            />
          ) : (
            <ul className="divide-y divide-slate-100 dark:divide-slate-800">
              {walkIns.map((e) => (
                <li key={e.id} className="flex items-center justify-between gap-3 px-4 py-3 sm:px-5">
                  <div className="flex min-w-0 items-center gap-3">
                    <span className="flex h-8 w-10 shrink-0 items-center justify-center rounded-lg bg-slate-800 text-xs font-bold text-white dark:bg-slate-700">
                      {String(e.ticket_number).padStart(2, '0')}
                    </span>
                    <div className="min-w-0">
                      <p className="truncate text-sm font-medium text-slate-800 dark:text-slate-200" dir="auto">
                        {e.patient?.name ?? t('queue.walkIn')}
                      </p>
                      <p className="truncate text-xs text-slate-500 dark:text-slate-400">
                        {e.queue.department ? localizeDepartment(e.queue.department.name, t) : '—'} · {t('queue.arrivedAt', { time: relativeTime(e.arrival_time, lang) })}
                      </p>
                    </div>
                  </div>
                  <div className="shrink-0">
                    <QueueStatusBadge status={e.status} />
                  </div>
                </li>
              ))}
            </ul>
          )}
        </CardContent>
      </Card>

      <p className="mt-3 text-xs text-slate-400 dark:text-slate-500">
        {t('reception.queuesResetPrefix')}{' '}
        <Link to="/queue" className="font-medium text-primary-700 hover:underline dark:text-primary-300">
          {t('nav.queueBoard')}
        </Link>
        .
      </p>

      <WalkInDialog open={walkInOpen} onClose={() => setWalkInOpen(false)} />
    </div>
  );
}
