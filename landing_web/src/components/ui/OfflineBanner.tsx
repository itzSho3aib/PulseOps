import { useEffect, useState } from 'react';
import { useT } from '@/i18n';
import { cn } from '@/lib/utils';

type ConnState = 'online' | 'offline' | 'reconnected';

/**
 * Global connection status pill. Shows "Connection lost" when the browser
 * goes offline and a brief "Back online" confirmation when it returns.
 * Renders nothing while the connection is healthy and settled.
 */
export function OfflineBanner() {
  const t = useT();
  const [state, setState] = useState<ConnState>('online');

  useEffect(() => {
    const goOffline = () => setState('offline');
    const goOnline = () => {
      setState((prev) => (prev === 'offline' ? 'reconnected' : prev));
      if (state === 'offline') {
        setTimeout(() => setState('online'), 2600);
      }
    };
    window.addEventListener('offline', goOffline);
    window.addEventListener('online', goOnline);
    // Initialize from the actual current state (e.g. page loaded offline).
    if (!navigator.onLine) setState('offline');
    return () => {
      window.removeEventListener('offline', goOffline);
      window.removeEventListener('online', goOnline);
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  useEffect(() => {
    if (state !== 'reconnected') return;
    const timer = setTimeout(() => setState('online'), 2600);
    return () => clearTimeout(timer);
  }, [state]);

  if (state === 'online') return null;

  const offline = state === 'offline';
  return (
    <div
      role="status"
      aria-live="polite"
      className={cn(
        'fixed top-[4.75rem] z-[55] flex w-full justify-center px-3 animate-fade-in-up motion-reduce:animate-none sm:top-[5.25rem]',
      )}
    >
      <div
        className={cn(
          'flex items-center gap-2 rounded-full border px-4 py-1.5 text-xs font-semibold shadow-lg backdrop-blur-xl',
          offline
            ? 'border-amber-500/30 bg-amber-50/95 text-amber-800 dark:bg-amber-500/15 dark:text-amber-200'
            : 'border-emerald-500/30 bg-emerald-50/95 text-emerald-800 dark:bg-emerald-500/15 dark:text-emerald-200',
        )}
      >
        <span className={cn('h-2 w-2 rounded-full', offline ? 'bg-amber-500' : 'bg-emerald-500 animate-pulse')} />
        {offline ? t('common.connectionLost') : t('common.backOnline')}
      </div>
    </div>
  );
}
