import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { notificationsApi } from '@/api/notifications';
import { PageHeader } from '@/components/PageHeader';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { Card, CardContent } from '@/components/ui/Card';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { Skeleton } from '@/components/ui/Skeleton';
import { useToast } from '@/components/ui/Toast';
import { useT, useLang } from '@/i18n';
import { localizeNotification } from '@/i18n/helpers';
import { relativeTime } from '@/lib/utils';

export default function NotificationsPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const queryClient = useQueryClient();
  const toast = useToast();

  const query = useQuery({
    queryKey: ['notifications', 'page'],
    queryFn: () => notificationsApi.list({ page_size: 50 }),
  });

  const markRead = useMutation({
    mutationFn: (id: string) => notificationsApi.markRead(id),
    onSuccess: () => void queryClient.invalidateQueries({ queryKey: ['notifications'] }),
  });

  const markAll = useMutation({
    mutationFn: () => notificationsApi.markAllRead(),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['notifications'] });
      toast.success(t('common.allMarkedRead'));
    },
  });

  const [filter, setFilter] = useState<'all' | 'unread'>('all');

  const rawItems = query.data?.items ?? [];
  const unread = rawItems.filter((n) => !n.is_read).length;
  const items = filter === 'unread' ? rawItems.filter((n) => !n.is_read) : rawItems;

  return (
    <div className="mx-auto max-w-4xl space-y-6">
      <PageHeader
        title={t('common.notifications')}
        description={unread > 0 ? t('common.unreadCount', { count: unread }) : t('common.allCaughtUp')}
        actions={
          unread > 0 ? (
            <Button size="sm" className="min-h-10 rounded-xl px-4" variant="secondary" onClick={() => markAll.mutate()} loading={markAll.isPending}>
              {t('common.markAllRead')}
            </Button>
          ) : undefined
        }
      />

      {/* Filter Tabs */}
      <div className="flex items-center gap-2">
        <button
          type="button"
          onClick={() => setFilter('all')}
          className={`rounded-xl px-4 py-2 text-xs font-bold transition-all ${
            filter === 'all'
              ? 'bg-teal-600 text-white shadow-xs'
              : 'border border-slate-200/90 dark:border-white/10 bg-white/80 dark:bg-[#0c182c]/80 text-slate-600 dark:text-slate-400'
          }`}
        >
          {isAr ? 'كافة التنبيهات' : 'All Notifications'} ({rawItems.length})
        </button>
        <button
          type="button"
          onClick={() => setFilter('unread')}
          className={`rounded-xl px-4 py-2 text-xs font-bold transition-all ${
            filter === 'unread'
              ? 'bg-teal-600 text-white shadow-xs'
              : 'border border-slate-200/90 dark:border-white/10 bg-white/80 dark:bg-[#0c182c]/80 text-slate-600 dark:text-slate-400'
          }`}
        >
          {isAr ? 'غير المقروءة' : 'Unread'} ({unread})
        </button>
      </div>

      <Card className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl overflow-hidden">
        <CardContent className="p-0">
          {query.isLoading ? (
            <div className="space-y-3 p-5">
              {Array.from({ length: 5 }).map((_, i) => (
                <Skeleton key={i} className="h-16 rounded-xl" />
              ))}
            </div>
          ) : query.isError ? (
            <ErrorState
              title={isAr ? 'تعذر تحميل الإشعارات' : 'Failed to load notifications'}
              description={query.error instanceof Error ? query.error.message : undefined}
              onRetry={() => query.refetch()}
              retryLabel={t('common.retry')}
            />
          ) : items.length === 0 ? (
            <EmptyState
              title={filter === 'unread' ? (isAr ? 'لا توجد إشعارات غير مقروءة' : 'No unread notifications') : t('common.noNotifications')}
              description={t('common.remindersWillAppear')}
            />
          ) : (
            <ul className="divide-y divide-slate-100 dark:divide-white/5">
              {items.map((n) => {
                const loc = localizeNotification(n.title, n.body, lang);
                return (
                  <li key={n.id} className={n.is_read ? '' : 'bg-teal-50/30 dark:bg-teal-950/20'}>
                    <button
                      type="button"
                      onClick={() => {
                        if (!n.is_read) markRead.mutate(n.id);
                      }}
                      className="flex w-full items-start gap-4 px-5 py-4 text-start hover:bg-slate-50/80 dark:hover:bg-white/[0.02] transition-colors"
                    >
                      <div
                        className={`flex h-10 w-10 shrink-0 items-center justify-center rounded-xl text-sm ${
                          n.is_read
                            ? 'bg-slate-100 dark:bg-slate-800 text-slate-400 dark:text-slate-500'
                            : 'bg-teal-100 dark:bg-teal-900/50 text-teal-600 dark:text-teal-400 font-bold border border-teal-200 dark:border-teal-800/50'
                        }`}
                      >
                        🔔
                      </div>
                      <div className="min-w-0 flex-1">
                        <div className="flex flex-wrap items-center justify-between gap-2">
                          <p dir="auto" className="min-w-0 font-bold text-sm text-slate-900 dark:text-white">{loc.title}</p>
                          <span className="text-[11px] font-mono text-slate-400 dark:text-slate-500">
                            {relativeTime(n.created_at, lang)}
                          </span>
                        </div>
                        <p dir="auto" className="mt-1 text-xs text-slate-600 dark:text-slate-300 leading-relaxed">{loc.body}</p>
                      </div>
                    </button>
                  </li>
                );
              })}
            </ul>
          )}
        </CardContent>
      </Card>
    </div>
  );
}
