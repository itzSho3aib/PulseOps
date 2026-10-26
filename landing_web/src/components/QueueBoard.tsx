import { useMutation, useQuery, useQueryClient, type UseMutationResult } from '@tanstack/react-query';
import { useEffect, useMemo, useState } from 'react';
import { departmentsApi } from '@/api/departments';
import { queuesApi } from '@/api/queues';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { Card, CardContent } from '@/components/ui/Card';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { Select } from '@/components/ui/Input';
import { Skeleton } from '@/components/ui/Skeleton';
import { useToast } from '@/components/ui/Toast';
import { QueueStatusBadge } from '@/components/StatusBadge';
import { useAuth } from '@/auth/AuthContext';
import { useT } from '@/i18n';
import { useLang } from '@/i18n';
import { localizeDepartment } from '@/i18n/helpers';
import { cn, formatTime, relativeTime } from '@/lib/utils';
import type { Queue, QueueEntry, QueueEntryStatus } from '@/types/api';

export function QueueBoard({ className }: { className?: string }) {
  const { hasRole, managedDepartmentId } = useAuth();
  const isManager = hasRole('DEPARTMENT_MANAGER') && !hasRole('HOSPITAL_ADMIN', 'SYSTEM_ADMIN');
  const t = useT();
  const toast = useToast();
  const queryClient = useQueryClient();
  const [departmentId, setDepartmentId] = useState<string>(isManager && managedDepartmentId ? managedDepartmentId : '');

  useEffect(() => {
    if (isManager && managedDepartmentId) {
      setDepartmentId(managedDepartmentId);
    }
  }, [isManager, managedDepartmentId]);

  const hospitalId = useAuth().activeHospital?.id ?? '';

  const departmentsQuery = useQuery({
    queryKey: ['departments', hospitalId],
    queryFn: () => departmentsApi.list(hospitalId),
    enabled: Boolean(hospitalId),
    staleTime: 5 * 60_000,
  });

  const effectiveDeptId = isManager && managedDepartmentId ? managedDepartmentId : departmentId;

  const queuesQuery = useQuery({
    queryKey: ['queues', 'board', effectiveDeptId || 'all'],
    queryFn: () => queuesApi.list(effectiveDeptId ? { department_id: effectiveDeptId } : {}),
    refetchInterval: 30_000,
  });

  const queues = (queuesQuery.data ?? []).filter(
    (q) => !isManager || !managedDepartmentId || q.department?.id === managedDepartmentId,
  );

  const act = useMutation({
    mutationFn: ({ entryId, action }: { entryId: string; action: 'call' | 'start' | 'complete' | 'skip' }) => {
      switch (action) {
        case 'call':
          return queuesApi.callEntry(entryId);
        case 'start':
          return queuesApi.startEntry(entryId);
        case 'complete':
          return queuesApi.completeEntry(entryId);
        case 'skip':
          return queuesApi.skipEntry(entryId);
      }
    },
    onSuccess: (_data, vars) => {
      void queryClient.invalidateQueries({ queryKey: ['queues'] });
      toast.success(
        vars.action === 'call' ? t('queue.patientCalled') : vars.action === 'start' ? t('common.consultationStarted') : vars.action === 'complete' ? t('queue.entryCompleted') : t('queue.entrySkipped'),
      );
    },
    onError: (e) => toast.error(t('queue.actionFailed'), e instanceof Error ? e.message : undefined),
  });

  const { lang } = useLang();

  const callNextMutation = useMutation({
    mutationFn: () => queuesApi.callNext(departmentId || undefined),
    onSuccess: (data: any) => {
      void queryClient.invalidateQueries({ queryKey: ['queues'] });
      void queryClient.invalidateQueries({ queryKey: ['appointments'] });
      if (data?.ticket_number) {
        toast.success(
          lang === 'ar'
            ? `تم استدعاء تذكرة #${data.ticket_number} (${data.patient?.name ?? 'مريض'}) بنجاح`
            : `Ticket #${data.ticket_number} called successfully`
        );
      } else {
        toast.info(lang === 'ar' ? 'لا يوجد مرضى في الانتظار' : 'No patients waiting');
      }
    },
    onError: (e: any) => {
      toast.error(lang === 'ar' ? 'فشل استدعاء المريض' : 'Call failed', e?.message);
    },
  });

  const can = (action: 'call' | 'start' | 'complete' | 'skip', status: QueueEntryStatus): boolean => {
    if (action === 'call') return hasRole('NURSE', 'DOCTOR', 'RECEPTIONIST') && status === 'WAITING';
    if (action === 'start') return hasRole('DOCTOR') && (status === 'CALLED' || status === 'WAITING');
    if (action === 'complete') return hasRole('DOCTOR', 'NURSE') && (status === 'CALLED' || status === 'IN_SERVICE');
    if (action === 'skip') return hasRole('NURSE', 'RECEPTIONIST', 'DOCTOR') && (status === 'WAITING' || status === 'CALLED');
    return false;
  };

  const departments = departmentsQuery.data ?? [];

  const grouped = useMemo(() => {
    const all: Array<QueueEntry & { queue: Queue }> = [];
    for (const q of queues) for (const e of q.entries) all.push({ ...e, queue: q });
    const byStatus = (s: QueueEntryStatus) => all.filter((e) => e.status === s);
    return {
      now: [...byStatus('CALLED'), ...byStatus('IN_SERVICE')],
      waiting: byStatus('WAITING'),
      done: [...byStatus('DONE'), ...byStatus('SKIPPED')],
    };
  }, [queues]);

  if (queuesQuery.isError) {
    return (
      <div className={cn('space-y-4', className)}>
        <Card>
          <CardContent>
            <ErrorState
              title={lang === 'ar' ? 'تعذر تحميل لوحة الطابور' : 'Could not load the queue board'}
              description={
                lang === 'ar'
                  ? 'حدث خطأ أثناء جلب أقسام الطابور. أعد المحاولة.'
                  : 'Something went wrong while loading the queue. Please try again.'
              }
              onRetry={() => void queuesQuery.refetch()}
              retryLabel={lang === 'ar' ? 'إعادة المحاولة' : 'Retry'}
            />
          </CardContent>
        </Card>
      </div>
    );
  }

  if (queuesQuery.isLoading || departmentsQuery.isLoading) {
    return (
      <div className={cn('space-y-4', className)}>
        <Skeleton className="h-10 w-64" />
        <div className="grid gap-4 md:grid-cols-3">
          {Array.from({ length: 3 }).map((_, i) => (
            <Skeleton key={i} className="h-64" />
          ))}
        </div>
      </div>
    );
  }

  if (queues.length === 0) {
    return (
      <div className={className}>
        <Card>
          <CardContent className="p-0">
            <EmptyState
              title={t('queue.noActiveQueues')}
              description={departments.length === 0 ? t('queue.noDepartmentsYet') : t('queue.noEntriesYet')}
            />
          </CardContent>
        </Card>
      </div>
    );
  }

  return (
    <div className={cn('space-y-4', className)}>
      <div className="flex flex-wrap items-end gap-3">
        {isManager ? (
          <div className="w-full sm:w-64">
            <label className="mb-1 block text-xs font-semibold text-slate-700 dark:text-slate-300">
              {t('common.department')}
            </label>
            <div className="flex h-10 items-center justify-between rounded-xl border border-teal-500/30 bg-teal-500/10 px-3 text-xs font-bold text-teal-800 dark:text-teal-200">
              <span className="truncate">
                {departments.find((d) => d.id === managedDepartmentId)
                  ? localizeDepartment(departments.find((d) => d.id === managedDepartmentId)!.name, t)
                  : lang === 'ar'
                  ? 'قسمك المُدار'
                  : 'Your department'}
              </span>
              <span className="shrink-0 rounded bg-teal-500/20 px-1.5 py-0.5 text-[10px] font-mono">
                {lang === 'ar' ? 'نطاق القسم' : 'Scoped'}
              </span>
            </div>
          </div>
        ) : (
          <div className="w-full sm:w-64">
            <Select
              label={t('common.department')}
              value={departmentId}
              onChange={(e) => setDepartmentId(e.target.value)}
              placeholder={t('queue.allDepartments')}
            >
              {departments.map((d) => (
                <option key={d.id} value={d.id}>
                  {localizeDepartment(d.name, t)}
                </option>
              ))}
            </Select>
          </div>
        )}
        <Badge variant="teal" dot pulse>
          {t('queue.liveAutoRefresh')}
        </Badge>
        {hasRole('DOCTOR', 'NURSE', 'RECEPTIONIST') && (
          <Button
            size="sm"
            variant="primary"
            disabled={callNextMutation.isPending || grouped.waiting.length === 0}
            loading={callNextMutation.isPending}
            onClick={() => callNextMutation.mutate()}
            className="min-h-11 w-full rounded-xl text-xs gap-1.5 sm:w-auto sm:min-h-8"
          >
            📢 {lang === 'ar' ? 'استدعاء المريض التالي' : 'Call Next Patient'}
          </Button>
        )}
      </div>

      <div className="grid gap-4 md:grid-cols-3">
        <QueueColumn title={t('queue.nowServing')} tone="violet" entries={grouped.now} can={can} act={act} />
        <QueueColumn title={t('queue.waiting')} tone="amber" entries={grouped.waiting} can={can} act={act} />
        <QueueColumn title={t('queue.completedSkipped')} tone="gray" entries={grouped.done} can={can} act={act} />
      </div>
    </div>
  );
}

function QueueColumn({
  title,
  tone,
  entries,
  can,
  act,
}: {
  title: string;
  tone: 'violet' | 'amber' | 'gray';
  entries: Array<QueueEntry & { queue: Queue }>;
  can: (action: 'call' | 'start' | 'complete' | 'skip', status: QueueEntryStatus) => boolean;
  act: UseMutationResult<unknown, Error, { entryId: string; action: 'call' | 'start' | 'complete' | 'skip' }>;
}) {
  const t = useT();
  const { lang } = useLang();
  const toneClasses = {
    violet: 'border-t-violet-500',
    amber: 'border-t-amber-500',
    gray: 'border-t-slate-300',
  };

  return (
    <Card className={cn('border-t-4', toneClasses[tone])}>
      <CardContent>
        <div className="mb-3 flex items-center justify-between">
          <h3 className="text-base font-bold text-slate-900 dark:text-slate-100 sm:text-sm sm:font-semibold">{title}</h3>
          <Badge variant={tone === 'violet' ? 'violet' : tone === 'amber' ? 'amber' : 'gray'}>{entries.length}</Badge>
        </div>
        {entries.length === 0 ? (
          <p className="py-6 text-center text-xs text-slate-400 dark:text-slate-500">{t('queue.nothingHere')}</p>
        ) : (
          <ul className="space-y-2">
            {entries.map((e) => (
              <li key={e.id} className="rounded-xl border border-slate-200/90 bg-white p-3.5 shadow-sm transition-all duration-150 hover:-translate-y-0.5 hover:shadow-md dark:border-slate-800 dark:bg-slate-800/40">
                <div className="flex items-start justify-between gap-2">
                  <div className="min-w-0">
                    <div className="flex items-center gap-2">
                      <span className="inline-flex h-8 min-w-9 shrink-0 items-center justify-center rounded-md bg-slate-800 px-1.5 text-sm font-bold text-white dark:bg-slate-700 sm:h-6 sm:min-w-[2rem] sm:text-xs">
                        {String(e.ticket_number).padStart(2, '0')}
                      </span>
                      <span className="truncate text-[15px] font-bold text-slate-800 dark:text-slate-100 sm:text-sm" dir="auto">
                        {e.patient?.name ?? t('queue.walkIn')}
                      </span>
                    </div>
                    <p className="mt-1 break-words text-[11px] leading-relaxed text-slate-500 dark:text-slate-400">
                      {e.queue.department ? localizeDepartment(e.queue.department.name, t) : '—'}
                      {e.doctor?.name ? ` · ${lang === 'ar' ? `د. ${e.doctor.name}` : `Dr. ${e.doctor.name}`}` : ''}
                      {' · '}{t('queue.arrivedAt', { time: relativeTime(e.arrival_time, lang) })}
                      {e.called_time ? ` · ${t('queue.calledAt', { time: formatTime(e.called_time) })}` : ''}
                      {e.estimated_wait_minutes !== null && e.estimated_wait_minutes !== undefined && e.status === 'WAITING'
                        ? ` · ${t('queue.waitMinutes', { minutes: e.estimated_wait_minutes })}`
                        : ''}
                    </p>
                  </div>
                  <div className="shrink-0 pt-0.5">
                    <QueueStatusBadge status={e.status} />
                  </div>
                </div>
                <div className="mt-2 flex flex-wrap justify-end gap-1.5 [&>button]:min-h-11 [&>button]:flex-1 sm:[&>button]:min-h-8 sm:[&>button]:flex-none">
                  {can('call', e.status) && (
                    <Button size="sm" variant="primary" disabled={act.isPending} onClick={() => act.mutate({ entryId: e.id, action: 'call' })}>
                      {t('queue.call')}
                    </Button>
                  )}
                  {can('start', e.status) && (
                    <Button size="sm" variant="primary" disabled={act.isPending} onClick={() => act.mutate({ entryId: e.id, action: 'start' })}>
                      {t('common.start')}
                    </Button>
                  )}
                  {can('complete', e.status) && (
                    <Button size="sm" variant="subtle" disabled={act.isPending} onClick={() => act.mutate({ entryId: e.id, action: 'complete' })}>
                      {t('common.complete')}
                    </Button>
                  )}
                  {can('skip', e.status) && (
                    <Button size="sm" variant="ghost" disabled={act.isPending} onClick={() => act.mutate({ entryId: e.id, action: 'skip' })}>
                      {t('queue.skip')}
                    </Button>
                  )}
                </div>
              </li>
            ))}
          </ul>
        )}
      </CardContent>
    </Card>
  );
}
