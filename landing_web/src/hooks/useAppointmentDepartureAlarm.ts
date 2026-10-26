import { useEffect } from 'react';
import { useQuery } from '@tanstack/react-query';
import { appointmentsApi } from '@/api/appointments';
import { useAuth } from '@/auth/AuthContext';
import { useLang } from '@/i18n';
import { todayStr } from '@/lib/utils';
import {
  getNotificationPermission,
  notifyDepartureReminder,
  showBrowserNotification,
} from '@/lib/webNotifications';
import type { Appointment } from '@/types/api';

/**
 * Background watcher that alerts patients to start heading to the hospital
 * 45-60 minutes before their appointment time.
 */
export function useAppointmentDepartureAlarm() {
  const { user, hasRole } = useAuth();
  const { lang } = useLang();
  const isPatient = hasRole('PATIENT');

  const today = todayStr();

  // Fetch today's appointments for the patient
  const { data: appointments } = useQuery({
    queryKey: ['appointments', 'departure-alarm', today],
    queryFn: () => appointmentsApi.list({ date: today, page_size: 20 }),
    enabled: Boolean(user && isPatient),
    refetchInterval: 60_000, // re-check every minute
  });

  useEffect(() => {
    if (!isPatient || !appointments?.items?.length) return;
    if (getNotificationPermission() !== 'granted') return;

    const checkAppointments = () => {
      const now = new Date();
      const items: Appointment[] = appointments.items;

      for (const appt of items) {
        if (appt.status !== 'BOOKED' && appt.status !== 'CONFIRMED') {
          continue;
        }

        // Parse appointment datetime
        const datePart = appt.date || today;
        const timePart = appt.start_time || '00:00';
        const [hours, minutes] = timePart.split(':').map((v) => parseInt(v, 10));
        const apptDate = new Date(`${datePart}T00:00:00`);
        apptDate.setHours(hours, minutes, 0, 0);

        const diffMinutes = Math.round((apptDate.getTime() - now.getTime()) / 60_000);

        // 1. Departure reminder: 45 to 60 minutes before start time
        if (diffMinutes > 0 && diffMinutes <= 60) {
          const key = `pulseops.depart_alarm_${appt.id}`;
          if (!sessionStorage.getItem(key)) {
            sessionStorage.setItem(key, '1');
            void notifyDepartureReminder(
              {
                id: appt.id,
                start_time: appt.start_time,
                doctor_name: appt.doctor?.name,
                department_name: appt.department?.name,
              },
              lang
            );
          }
        }

        // 2. Arrival / Starting now reminder: within 5 minutes or right at start time
        if (diffMinutes >= -10 && diffMinutes <= 5) {
          const key = `pulseops.start_alarm_${appt.id}`;
          if (!sessionStorage.getItem(key)) {
            sessionStorage.setItem(key, '1');
            const isAr = lang.startsWith('ar');
            void showBrowserNotification({
              title: isAr ? '🏥 موعد كشفك الآن بالعيادة' : '🏥 Your Appointment is Now',
              body: isAr
                ? `موعدك مع د. ${appt.doctor?.name || ''} بالعيادة بدأ الآن. يرجى التوجه للاستقبال أو تسجيل الحضور.`
                : `Your appointment with Dr. ${appt.doctor?.name || ''} is now. Please proceed to reception or check in.`,
              tag: `start-${appt.id}`,
              url: '/appointments',
              sound: 'chime',
            });
          }
        }
      }
    };

    checkAppointments();
    const interval = setInterval(checkAppointments, 30_000);
    return () => clearInterval(interval);
  }, [appointments, isPatient, lang, today]);
}
