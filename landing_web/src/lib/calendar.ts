/**
 * Calendar export helpers for appointments (.ics and Google Calendar)
 */

export interface CalendarEventData {
  id?: string;
  doctorName?: string;
  departmentName?: string;
  hospitalName?: string;
  date: string; // YYYY-MM-DD
  startTime: string; // HH:mm:ss or HH:mm
  endTime?: string; // HH:mm:ss or HH:mm
}

function normalizeTime(t: string): string {
  const parts = t.trim().split(':');
  const h = parts[0]?.padStart(2, '0') || '09';
  const m = parts[1]?.padStart(2, '0') || '00';
  return `${h}${m}00`;
}

export function createGoogleCalendarUrl(evt: CalendarEventData): string {
  const cleanDate = evt.date.replace(/-/g, '');
  const start = `${cleanDate}T${normalizeTime(evt.startTime)}`;
  const end = evt.endTime ? `${cleanDate}T${normalizeTime(evt.endTime)}` : start;
  const title = encodeURIComponent(`PulseOps: موعد طبي مع ${evt.doctorName || 'الطبيب'}`);
  const details = encodeURIComponent(
    `كشف واستشارة طبية في ${evt.departmentName || 'العيادة'}\nالمستشفى: ${evt.hospitalName || 'PulseOps'}\nتم الحجز عبر منصة PulseOps`
  );
  const location = encodeURIComponent(evt.hospitalName || 'PulseOps Hospital');
  return `https://calendar.google.com/calendar/render?action=TEMPLATE&text=${title}&dates=${start}/${end}&details=${details}&location=${location}`;
}

export function downloadIcsFile(evt: CalendarEventData): void {
  const cleanDate = evt.date.replace(/-/g, '');
  const start = `${cleanDate}T${normalizeTime(evt.startTime)}`;
  const end = evt.endTime ? `${cleanDate}T${normalizeTime(evt.endTime)}` : start;
  const summary = `PulseOps: موعد طبي مع ${evt.doctorName || 'الطبيب'}`;
  const description = `كشف طبي - قسم ${evt.departmentName || ''} في ${evt.hospitalName || ''}`;
  const location = evt.hospitalName || 'PulseOps Hospital';

  const icsLines = [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//PulseOps Healthcare//Appointment//AR',
    'CALSCALE:GREGORIAN',
    'METHOD:PUBLISH',
    'BEGIN:VEVENT',
    `UID:${evt.id || Date.now()}@pulseops.dev`,
    `DTSTAMP:${new Date().toISOString().replace(/[-:]/g, '').split('.')[0]}Z`,
    `DTSTART:${start}`,
    `DTEND:${end}`,
    `SUMMARY:${summary}`,
    `DESCRIPTION:${description}`,
    `LOCATION:${location}`,
    'STATUS:CONFIRMED',
    'END:VEVENT',
    'END:VCALENDAR',
  ];

  const blob = new Blob([icsLines.join('\r\n')], { type: 'text/calendar;charset=utf-8' });
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = `appointment-${evt.date}.ics`;
  document.body.appendChild(link);
  link.click();
  document.body.removeChild(link);
  URL.revokeObjectURL(url);
}
