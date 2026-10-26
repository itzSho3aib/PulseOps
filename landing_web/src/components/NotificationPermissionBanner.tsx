import { useState, useEffect } from 'react';
import { useAuth } from '@/auth/AuthContext';
import { Button } from '@/components/ui/Button';
import {
  getNotificationPermission,
  isNotificationSupported,
  requestNotificationPermission,
  showBrowserNotification,
  type NotificationPermissionState,
} from '@/lib/webNotifications';
import { useLang } from '@/i18n';
import { IconBell, IconCheck, IconX, IconAlertTriangle } from '@/components/ui/icons';

const DISMISS_KEY = 'pulseops.notif_banner_dismissed';

export function NotificationPermissionBanner() {
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const { hasRole } = useAuth();
  const isPatient = hasRole('PATIENT');
  const [permission, setPermission] = useState<NotificationPermissionState>('granted');
  const [dismissed, setDismissed] = useState(true);
  const [requesting, setRequesting] = useState(false);
  const [justGranted, setJustGranted] = useState(false);

  const syncPermission = () => {
    if (!isNotificationSupported()) {
      setPermission('unsupported');
      return;
    }
    const current = getNotificationPermission();
    setPermission(current);
  };

  useEffect(() => {
    syncPermission();
    const wasDismissed = localStorage.getItem(DISMISS_KEY) === '1' || sessionStorage.getItem(DISMISS_KEY) === '1';
    setDismissed(wasDismissed || window.location.pathname === '/');
  }, []);

  if (dismissed || permission === 'unsupported' || window.location.pathname === '/') {
    return null;
  }

  // If already granted and not in justGranted preview, we hide the banner
  if (permission === 'granted' && !justGranted) {
    return null;
  }

  const handleEnable = async () => {
    setRequesting(true);
    // Call directly on user click
    const result = await requestNotificationPermission();
    setRequesting(false);
    setPermission(result);

    if (result === 'granted') {
      setJustGranted(true);
      // Auto-hide after 5 seconds
      setTimeout(() => {
        setJustGranted(false);
      }, 5000);
    }
  };

  const handleTestNotification = async () => {
    await showBrowserNotification({
      title: isAr ? '🔔 تجربة إشعار PulseOps' : '🔔 PulseOps Test Notification',
      body: isPatient
        ? (isAr ? 'الإشعارات تعمل بشكل ممتاز على جهازك! ستصلك تنبيهات التحرك للمستشفى واقتراب دورك في العيادة.' : 'Notifications are working properly on your device! You will receive departure and queue alerts.')
        : (isAr ? 'الإشعارات تعمل بشكل ممتاز على جهازك! ستصلك تنبيهات العمليات وتدفق المرضى وتحديثات الطابور.' : 'Notifications are working properly on your device! You will receive operations and live queue alerts.'),
      tag: 'pulseops-test',
      sound: 'urgent',
    });
  };

  const handleDismiss = () => {
    localStorage.setItem(DISMISS_KEY, '1');
    sessionStorage.setItem(DISMISS_KEY, '1');
    setDismissed(true);
  };

  // State 1: Just granted - success confirmation
  if (justGranted || (permission === 'granted' && justGranted)) {
    return (
      <aside
        aria-label={isAr ? 'تم تفعيل الإشعارات' : 'Notifications enabled'}
        className="relative z-10 border-b border-emerald-500/20 bg-gradient-to-r from-emerald-500/10 via-teal-500/10 to-emerald-500/10 px-4 py-2.5 backdrop-blur-md animate-fade-in"
      >
        <div className="mx-auto flex max-w-7xl flex-wrap items-center justify-between gap-3 text-xs">
          <div className="flex items-center gap-2.5 text-emerald-800 dark:text-emerald-300 font-bold">
            <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-xl bg-emerald-500/20 text-emerald-600 dark:text-emerald-400">
              <IconCheck size={16} />
            </span>
            <span>
              {isPatient
                ? (isAr
                    ? 'تم تفعيل الإشعارات بنجاح! سيتم تنبيهك بصوت وإشعار عند اقتراب دورك وتذكيرك بالتحرك للمستشفى.'
                    : 'Notifications enabled! You will be alerted with sound & notifications when your turn approaches.')
                : (isAr
                    ? 'تم تفعيل الإشعارات بنجاح! ستصلك تنبيهات فورية بالنداءات الطارئة، وصول المرضى، والعمليات الحية.'
                    : 'Notifications enabled! You will be alerted for urgent calls, patient arrivals, and live operations.')}
            </span>
          </div>
          <div className="flex items-center gap-2 shrink-0">
            <Button
              size="sm"
              variant="secondary"
              onClick={handleTestNotification}
              className="rounded-xl text-xs py-1 px-3 h-auto font-bold gap-1 bg-white/80 dark:bg-slate-800/80 hover:bg-white text-emerald-700 dark:text-emerald-300 border-emerald-300 dark:border-emerald-700"
            >
              <IconBell size={13} />
              {isAr ? 'تجربة إشعار الآن' : 'Test Alert Now'}
            </Button>
            <button
              type="button"
              onClick={() => setJustGranted(false)}
              className="p-1 text-slate-400 hover:text-slate-600 dark:hover:text-slate-200"
            >
              <IconX size={15} />
            </button>
          </div>
        </div>
      </aside>
    );
  }

  // State 2: Denied in browser - helpful instructions
  if (permission === 'denied') {
    return (
      <aside
        aria-label={isAr ? 'الإشعارات محظورة' : 'Notifications blocked'}
        className="relative z-10 border-b border-amber-500/30 bg-gradient-to-r from-amber-500/15 via-orange-500/10 to-amber-500/15 px-4 py-2.5 backdrop-blur-md animate-fade-in"
      >
        <div className="mx-auto flex max-w-7xl flex-wrap items-center justify-between gap-3 text-xs">
          <div className="flex items-center gap-2.5 text-amber-900 dark:text-amber-200 font-medium">
            <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-xl bg-amber-500/20 text-amber-600 dark:text-amber-400">
              <IconAlertTriangle size={15} />
            </span>
            <span>
              {isAr ? (
                <>
                  <strong className="font-bold">الإشعارات محظورة في متصفحك:</strong> اضغط على أيقونة القفل 🔒 أو إعدادات الموقع بجوار شريط العنوان في المتصفح، ثم اختر «سماح بالإشعارات» (Allow Notifications).
                </>
              ) : (
                <>
                  <strong className="font-bold">Notifications are blocked in browser:</strong> Click the lock 🔒 or site settings icon next to the address bar and select &quot;Allow notifications&quot;.
                </>
              )}
            </span>
          </div>

          <div className="flex items-center gap-2 shrink-0">
            <Button
              size="sm"
              variant="secondary"
              onClick={syncPermission}
              className="rounded-xl text-xs py-1 px-3 h-auto font-bold bg-white dark:bg-slate-800 text-amber-800 dark:text-amber-300"
            >
              {isAr ? 'فحص بعد التفعيل 🔄' : 'Check Again 🔄'}
            </Button>
            <Button
              size="sm"
              variant="ghost"
              onClick={handleDismiss}
              className="rounded-xl text-xs py-1 px-2.5 h-auto text-slate-500 hover:text-slate-700 dark:hover:text-slate-300"
            >
              {isAr ? 'إغلاق' : 'Dismiss'}
            </Button>
          </div>
        </div>
      </aside>
    );
  }

  // State 3: Default - user needs to grant permission
  return (
    <aside
      aria-label={isAr ? 'تفعيل الإشعارات' : 'Enable notifications'}
      className="relative z-10 border-b border-teal-500/20 bg-gradient-to-r from-teal-500/10 via-cyan-500/10 to-teal-500/10 px-4 py-2.5 backdrop-blur-md transition-all animate-fadeIn"
    >
      <div className="mx-auto flex max-w-7xl flex-wrap items-center justify-between gap-3 text-xs">
        <div className="flex items-center gap-2.5 text-slate-800 dark:text-slate-100 font-medium">
          <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-xl bg-teal-500/20 text-teal-600 dark:text-teal-400">
            <IconBell size={15} className="animate-bounce" />
          </span>
          <span>
            {isPatient
              ? (isAr
                  ? 'تفعيل إشعارات المتصفح لتنبيهك بالتحرك للمستشفى قبل موعدك وتنبيهك فوراً عند اقتراب دورك في العيادة.'
                  : 'Enable browser notifications for departure reminders and live queue turn alerts.')
              : (isAr
                  ? 'تفعيل إشعارات المتصفح لتنبيهك الفوري بالنداءات الطارئة، وصول وتدفق المرضى، وتحديثات الطابور المباشرة.'
                  : 'Enable browser notifications for real-time urgent calls, patient arrivals, and queue updates.')}
          </span>
        </div>

        <div className="flex items-center gap-2 shrink-0">
          <Button
            size="sm"
            variant="primary"
            loading={requesting}
            onClick={handleEnable}
            className="rounded-xl text-xs py-1.5 px-3 h-auto font-bold gap-1.5 bg-teal-500 hover:bg-teal-400 text-slate-950 shadow-sm"
          >
            <IconCheck size={13} />
            {isAr ? 'تفعيل الإشعارات الآن' : 'Enable Notifications'}
          </Button>
          <Button
            size="sm"
            variant="ghost"
            onClick={handleDismiss}
            className="rounded-xl text-xs py-1.5 px-2.5 h-auto text-slate-500 hover:text-slate-700 dark:hover:text-slate-300"
          >
            {isAr ? 'لاحقاً' : 'Later'}
          </Button>
        </div>
      </div>
    </aside>
  );
}
