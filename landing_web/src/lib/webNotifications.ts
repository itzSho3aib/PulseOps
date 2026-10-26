import { formatTime } from './utils';

export type NotificationPermissionState = NotificationPermission | 'unsupported';

export function isNotificationSupported(): boolean {
  return typeof window !== 'undefined' && 'Notification' in window;
}

export function getNotificationPermission(): NotificationPermissionState {
  if (!isNotificationSupported()) return 'unsupported';
  return Notification.permission;
}

/**
 * Register service worker for persistent background notifications across tabs.
 */
export async function registerServiceWorker(): Promise<ServiceWorkerRegistration | null> {
  if (typeof window === 'undefined' || !('serviceWorker' in navigator)) {
    return null;
  }
  try {
    const reg = await navigator.serviceWorker.register('/sw.js', { scope: '/' });
    return reg;
  } catch (err) {
    console.warn('Service worker registration failed:', err);
    return null;
  }
}

/**
 * Request notification permission from the browser.
 * NOTE: Must be called directly on user gesture without prior async waits!
 */
export async function requestNotificationPermission(): Promise<NotificationPermissionState> {
  if (!isNotificationSupported()) return 'unsupported';
  try {
    // 1. MUST request permission directly on the user gesture
    let permission: NotificationPermission;
    try {
      permission = await Notification.requestPermission();
    } catch {
      // Legacy callback signature fallback
      permission = await new Promise<NotificationPermission>((resolve) => {
        Notification.requestPermission((p) => resolve(p));
      });
    }

    // 2. Register service worker in background without blocking
    void registerServiceWorker().catch(() => {});

    // 3. If granted, send an instant test notification & chime
    if (permission === 'granted') {
      const isAr = (localStorage.getItem('pulseops.lang') || 'ar').startsWith('ar');
      void showBrowserNotification({
        title: isAr ? 'تم تفعيل الإشعارات بنجاح ✅' : 'Notifications Enabled ✅',
        body: isAr
          ? 'ستصلك تنبيهات فورية لتذكيرك بموعد التحرك للمستشفى وتنبيهات دورك في العيادة.'
          : 'You will receive timely reminders when to head to the hospital and live queue alerts.',
        tag: 'pulseops-welcome',
        sound: 'chime',
      });
    }

    return permission;
  } catch (err) {
    console.warn('Notification permission error:', err);
    return getNotificationPermission();
  }
}

/**
 * Synthesize a soft, clean alert sound via Web Audio API (no external mp3 files needed).
 */
export function playNotificationSound(type: 'urgent' | 'chime' = 'chime') {
  try {
    const AudioContextClass = window.AudioContext || (window as any).webkitAudioContext;
    if (!AudioContextClass) return;
    const ctx = new AudioContextClass();

    if (type === 'urgent') {
      // 2-tone pleasant alert for "Your Turn Now!"
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = 'sine';
      osc.connect(gain);
      gain.connect(ctx.destination);

      const now = ctx.currentTime;
      osc.frequency.setValueAtTime(880, now); // A5
      osc.frequency.setValueAtTime(1174.66, now + 0.18); // D6
      gain.gain.setValueAtTime(0.28, now);
      gain.gain.exponentialRampToValueAtTime(0.01, now + 0.45);
      osc.start(now);
      osc.stop(now + 0.45);
    } else {
      // Soft chime for departure reminder / approaching turn
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = 'triangle';
      osc.connect(gain);
      gain.connect(ctx.destination);

      const now = ctx.currentTime;
      osc.frequency.setValueAtTime(587.33, now); // D5
      osc.frequency.setValueAtTime(880, now + 0.15); // A5
      gain.gain.setValueAtTime(0.2, now);
      gain.gain.exponentialRampToValueAtTime(0.01, now + 0.5);
      osc.start(now);
      osc.stop(now + 0.5);
    }
  } catch {
    // Audio context may be restricted before user gesture
  }
}

export interface ShowBrowserNotificationOptions {
  title: string;
  body: string;
  tag?: string;
  url?: string;
  sound?: 'urgent' | 'chime';
}

/**
 * Show a native OS/browser notification fast without hanging on service worker promises.
 */
export async function showBrowserNotification(opts: ShowBrowserNotificationOptions): Promise<void> {
  if (getNotificationPermission() !== 'granted') return;

  playNotificationSound(opts.sound ?? 'chime');

  const options: NotificationOptions = {
    body: opts.body,
    icon: '/favicon.svg',
    badge: '/favicon.svg',
    tag: opts.tag || 'pulseops-notification',
    data: { url: opts.url || window.location.href },
  };

  // Direct Window Notification: instant, zero lag, reliable on desktop browsers
  try {
    const notif = new Notification(opts.title, options);
    notif.onclick = () => {
      window.focus();
      if (opts.url && !window.location.href.includes(opts.url)) {
        window.location.href = opts.url;
      }
      notif.close();
    };
    return;
  } catch {
    // In mobile Chrome or contexts where window.Notification requires SW registration
  }

  // Fallback to Service Worker with strict 250ms timeout to avoid hanging
  if ('serviceWorker' in navigator) {
    try {
      const reg = await Promise.race([
        navigator.serviceWorker.ready,
        new Promise<null>((res) => setTimeout(() => res(null), 250)),
      ]);
      if (reg && reg.showNotification) {
        await reg.showNotification(opts.title, options);
      }
    } catch (err) {
      console.warn('Native notification via SW failed:', err);
    }
  }
}

// --------------------------------------------------------------------------
// Specialized Hospital & Queue Alerts
// --------------------------------------------------------------------------

/**
 * 1. Reminder to head to the hospital (Departure Alarm).
 */
export async function notifyDepartureReminder(
  appt: { id: string; start_time?: string | null; doctor_name?: string | null; department_name?: string | null },
  lang: string = 'ar'
) {
  const isAr = lang.startsWith('ar');
  const timeFormatted = formatTime(appt.start_time, isAr ? 'ar' : 'en');
  const title = isAr ? '🚗 حان وقت التحرك للمستشفى!' : '🚗 Time to Head to the Hospital!';
  const body = isAr
    ? `موعدك مع ${appt.doctor_name ? `د. ${appt.doctor_name}` : 'طبيبك'} في ${appt.department_name || 'العيادة'} الساعة ${timeFormatted}. يرجى التحرك الآن لتصل في الوقت المناسب.`
    : `Your appointment with ${appt.doctor_name ? `Dr. ${appt.doctor_name}` : 'your doctor'} at ${appt.department_name || 'the clinic'} is at ${timeFormatted}. Please head to the hospital now.`;

  await showBrowserNotification({
    title,
    body,
    tag: `depart-${appt.id}`,
    url: '/appointments',
    sound: 'chime',
  });
}

/**
 * 2. Queue turn approaching reminder (Your Turn is Soon).
 */
export async function notifyQueueApproaching(
  data: { ticket_number?: number | string; doctor_name?: string | null; department_name?: string | null },
  lang: string = 'ar'
) {
  const isAr = lang.startsWith('ar');
  const ticketStr = data.ticket_number ? `#${data.ticket_number}` : '';
  const title = isAr ? '⏳ دورك اقترب في العيادة!' : '⏳ Your Turn is Coming Up!';
  const body = isAr
    ? `تذكرة ${ticketStr}: أنت المريض التالي في عيادة ${data.department_name || 'العيادة'}${data.doctor_name ? ` (${data.doctor_name})` : ''}. يرجى التواجد أمام الغرفة الآن.`
    : `Ticket ${ticketStr}: You are next in line at ${data.department_name || 'the clinic'}. Please stay near the room.`;

  await showBrowserNotification({
    title,
    body,
    tag: `queue-ready-${data.ticket_number || 'next'}`,
    url: '/queues/mine',
    sound: 'chime',
  });
}

/**
 * 3. Queue turn arrived (Called to Room Now!).
 */
export async function notifyQueueCalled(
  data: { ticket_number?: number | string; location?: string | null; doctor_name?: string | null },
  lang: string = 'ar'
) {
  const isAr = lang.startsWith('ar');
  const ticketStr = data.ticket_number ? `#${data.ticket_number}` : '';
  const title = isAr ? '🔔 حان دورك الآن! تفضل بالدخول' : '🔔 It is Your Turn Now!';
  const place = data.location || (isAr ? 'غرفة الكشف' : 'the examination room');
  const body = isAr
    ? `تذكرة ${ticketStr}: الطبيب بانتظارك حالياً في ${place}. يرجى الدخول فوراً.`
    : `Ticket ${ticketStr}: The doctor is waiting for you at ${place}. Please proceed immediately.`;

  await showBrowserNotification({
    title,
    body,
    tag: `queue-called-${data.ticket_number || 'now'}`,
    url: '/queues/mine',
    sound: 'urgent',
  });
}
