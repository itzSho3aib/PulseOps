import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useEffect, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import { notificationsApi } from '@/api/notifications';
import { Badge } from '@/components/ui/Badge';
import { useT } from '@/i18n';
import { useLang } from '@/i18n';
import { localizeNotification } from '@/i18n/helpers';
import { relativeTime } from '@/lib/utils';
import { IconBell } from '@/components/ui/icons';

export function NotificationsDropdown() {
  const [open, setOpen] = useState(false);
  const containerRef = useRef<HTMLDivElement>(null);
  const queryClient = useQueryClient();
  const t = useT();
  const { lang } = useLang();

  const unreadQuery = useQuery({
    queryKey: ['notifications', 'dropdown'],
    queryFn: () => notificationsApi.list({ page_size: 8 }),
    refetchInterval: 60_000, // poll unread every 60s
  });

  const notifications = unreadQuery.data?.items ?? [];
  const unreadCount = notifications.filter((n) => !n.is_read).length;

  const markRead = useMutation({
    mutationFn: (id: string) => notificationsApi.markRead(id),
    onSuccess: () => void queryClient.invalidateQueries({ queryKey: ['notifications'] }),
  });

  const markAll = useMutation({
    mutationFn: () => notificationsApi.markAllRead(),
    onSuccess: () => void queryClient.invalidateQueries({ queryKey: ['notifications'] }),
  });

  useEffect(() => {
    if (!open) return;
    const handler = (e: MouseEvent | TouchEvent) => {
      if (containerRef.current && !containerRef.current.contains(e.target as Node)) setOpen(false);
    };
    const handleKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setOpen(false);
    };
    document.addEventListener('mousedown', handler);
    document.addEventListener('touchstart', handler, { passive: true });
    document.addEventListener('keydown', handleKeyDown);
    return () => {
      document.removeEventListener('mousedown', handler);
      document.removeEventListener('touchstart', handler);
      document.removeEventListener('keydown', handleKeyDown);
    };
  }, [open]);

  return (
    <div className="relative" ref={containerRef}>
      <button
        type="button"
        aria-label={
          unreadCount > 0
            ? `${t('common.notifications')} (${t('common.unreadCount', { count: unreadCount })})`
            : t('common.notifications')
        }
        aria-expanded={open}
        onClick={() => setOpen((o) => !o)}
        className="relative rounded-lg p-1.5 sm:p-2 text-slate-500 hover:bg-slate-100 hover:text-slate-700 dark:text-slate-400 dark:hover:bg-slate-800 dark:hover:text-slate-200 transition-colors focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary-600"
      >
        <IconBell size={18} />
        {unreadCount > 0 && (
          <span className="absolute -end-0.5 -top-0.5 flex h-4 min-w-4 items-center justify-center rounded-full bg-red-500 px-1 text-[10px] font-semibold text-white animate-pulse">
            {unreadCount > 9 ? '9+' : unreadCount}
          </span>
        )}
      </button>

      {open && (
        <div className="absolute end-0 top-full z-50 mt-2.5 w-80 max-w-[calc(100vw-1.5rem)] rtl:left-0 rtl:right-auto ltr:right-0 ltr:left-auto overflow-hidden rounded-2xl border border-slate-200/90 dark:border-slate-800 bg-white dark:bg-[#0c182c] shadow-2xl animate-scale-in origin-top motion-reduce:animate-none ring-1 ring-slate-900/10 dark:ring-white/10">
          <div className="flex items-center justify-between border-b border-slate-100 dark:border-slate-800/80 px-4 py-2.5">
            <span className="text-sm font-semibold text-slate-800 dark:text-slate-100">{t("common.notifications")}</span>
            {unreadCount > 0 && (
              <button
                type="button"
                onClick={() => markAll.mutate()}
                className="text-xs font-medium text-primary-700 dark:text-primary-300 hover:underline"
              >
                {t('common.markAllRead')}
              </button>
            )}
          </div>
          <ul className="max-h-80 overflow-y-auto divide-y divide-slate-100 dark:divide-slate-800/60">
            {notifications.length === 0 ? (
              <li className="px-4 py-8 text-center text-xs text-slate-400 dark:text-slate-500">{t('common.noNotificationsYet')}</li>
            ) : (
              notifications.map((n) => {
                const loc = localizeNotification(n.title, n.body, lang);
                return (
                  <li key={n.id} className={n.is_read ? "" : "bg-primary-50/40 dark:bg-primary-500/10"}>
                    <button
                      type="button"
                      onClick={() => {
                        if (!n.is_read) markRead.mutate(n.id);
                      }}
                      className="w-full px-4 py-3 text-start hover:bg-slate-50 dark:hover:bg-slate-800/60 transition-colors"
                    >
                      <div className="flex items-start justify-between gap-2">
                        <span className="text-xs font-semibold text-slate-800 dark:text-slate-200">{loc.title}</span>
                        {!n.is_read && <Badge variant="teal">{t('common.new')}</Badge>}
                      </div>
                      <p className="mt-0.5 line-clamp-2 text-xs text-slate-500 dark:text-slate-400">{loc.body}</p>
                      <p className="mt-1 text-[10px] text-slate-400 dark:text-slate-500">{relativeTime(n.created_at, lang)}</p>
                    </button>
                  </li>
                );
              })
            )}
          </ul>
          <div className="border-t border-slate-100 dark:border-slate-800/80 px-4 py-2 text-center">
            <Link to="/notifications" onClick={() => setOpen(false)} className="text-xs font-medium text-primary-700 dark:text-primary-300 hover:underline">
              {t('common.viewAllNotifications')}
            </Link>
          </div>
        </div>
      )}
    </div>
  );
}
