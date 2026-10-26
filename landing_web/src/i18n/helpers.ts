import type { Language } from './dictionaries';

/**
 * Localized formatting helpers for DATA-driven content (dates, hospitals,
 * departments, doctor honorifics, booking sources). UI chrome strings stay in
 * the dictionaries; these helpers translate backend values per language.
 */

export type TranslateFn = (key: string, vars?: Record<string, string | number>) => string;

const DATE_LOCALES: Record<Language, string> = { ar: 'ar-EG', en: 'en-GB' };

function localeFor(lang: Language | undefined): string {
  return DATE_LOCALES[lang ?? 'en'] ?? 'en-GB';
}

/**
 * Parse a backend date value into a Date.
 * - "YYYY-MM-DD" is parsed as LOCAL midnight (avoids timezone day-shift).
 * - ISO timestamps go through `new Date`.
 * Returns null for empty/invalid input so callers can fall back to the raw value.
 */
function parseDateValue(value: string | null | undefined): Date | null {
  if (!value) return null;
  const raw = String(value).trim();
  if (!raw) return null;
  const m = /^(\d{4})-(\d{2})-(\d{2})/.exec(raw);
  if (m) {
    const d = new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3]));
    return Number.isNaN(d.getTime()) ? null : d;
  }
  const d = new Date(raw);
  return Number.isNaN(d.getTime()) ? null : d;
}

/** Weekday + full date, e.g. "الاثنين، ٥ أكتوبر ٢٠٢٦" / "Monday 5 October 2026". */
export function formatDate(value: string | null | undefined, lang: Language): string {
  if (!value) return '—';
  const d = parseDateValue(value);
  if (!d) return value;
  try {
    return new Intl.DateTimeFormat(localeFor(lang), {
      weekday: 'long',
      day: 'numeric',
      month: 'long',
      year: 'numeric',
    }).format(d);
  } catch {
    return value;
  }
}

/** Compact date for chart axes / dense tables, e.g. "٥ أكتوبر" / "5 Oct". */
export function formatDateShort(value: string | null | undefined, lang: Language): string {
  if (!value) return '—';
  const d = parseDateValue(value);
  if (!d) return value;
  try {
    return new Intl.DateTimeFormat(localeFor(lang), {
      day: 'numeric',
      month: 'short',
    }).format(d);
  } catch {
    return value;
  }
}

/** Localized date range; collapses to a single date when from === to. */
export function formatDateRange(from: string | null | undefined, to: string | null | undefined, lang: Language): string {
  const a = from ? formatDate(from, lang) : '—';
  const b = to ? formatDate(to, lang) : '—';
  if (from && to && String(from).slice(0, 10) === String(to).slice(0, 10)) return a;
  return `${a} – ${b}`;
}

/** Timestamp with localized month/day but 24h HH:mm clock, e.g. "٥ أكتوبر، 14:05". */
export function formatDateTime(value: string | null | undefined, lang: Language): string {
  if (!value) return '—';
  const d = parseDateValue(value);
  if (!d) return value;
  try {
    return new Intl.DateTimeFormat(localeFor(lang), {
      day: 'numeric',
      month: 'short',
      hour: '2-digit',
      minute: '2-digit',
      hour12: false,
    }).format(d);
  } catch {
    return value;
  }
}

/** "HH:mm" kept verbatim from the source string (no timezone math). */
function extractTime(raw: string, d: Date): string {
  const m = /(\d{1,2}):(\d{2})/.exec(raw);
  if (m) {
    return `${m[1].padStart(2, '0')}:${m[2]}`;
  }
  return `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`;
}

/** Weekday name + HH:mm time, e.g. "الاثنين · 09:30" / "Monday · 09:30". */
export function formatWeekdayTime(value: string | null | undefined, lang: Language): string {
  if (!value) return '—';
  const d = parseDateValue(value);
  if (!d) return value;
  try {
    const weekday = new Intl.DateTimeFormat(localeFor(lang), { weekday: 'long' }).format(d);
    return `${weekday} · ${extractTime(String(value), d)}`;
  } catch {
    return value;
  }
}

/** Localized weekday name from a 0=Monday index (or a specific date). */
export function weekdayName(weekday: number | null | undefined, lang: Language): string {
  if (weekday === null || weekday === undefined) return '—';
  // 2024-01-01 was a Monday.
  const base = new Date(2024, 0, 1 + weekday);
  try {
    return new Intl.DateTimeFormat(localeFor(lang), { weekday: 'long' }).format(base);
  } catch {
    return String(weekday);
  }
}

// ---------------------------------------------------------------------------
// Data localization maps (values = the English backend data itself)
// ---------------------------------------------------------------------------

const DEPARTMENT_KEYS: Record<string, string> = {
  Cardiology: 'dept.Cardiology',
  Dermatology: 'dept.Dermatology',
  Orthopedics: 'dept.Orthopedics',
  Pediatrics: 'dept.Pediatrics',
  'General Medicine': 'dept.General Medicine',
  'Ear, Nose and Throat': 'dept.Ear, Nose and Throat',
  Neurology: 'dept.Neurology',
  Ophthalmology: 'dept.Ophthalmology',
};

const HOSPITAL_KEYS: Record<string, string> = {
  'Cairo General Hospital': 'hospital.Cairo General Hospital',
  'Al-Shifa International Hospital': 'hospital.Al-Shifa International Hospital',
  'Nile Medical Center': 'hospital.Nile Medical Center',
  'Alexandria Medical Group': 'hospital.Alexandria Medical Group',
  'Delta Specialized Hospitals': 'hospital.Delta Specialized Hospitals',
  'Misr University Hospital': 'hospital.Misr University Hospital',
  // Backward compatibility
  'Al-Shifa Medical City': 'hospital.Al-Shifa International Hospital',
  'Northgate General Hospital': 'hospital.Cairo General Hospital',
  'Riverside Specialist Center': 'hospital.Nile Medical Center',
};

/**
 * Translate a seeded department name; unknown names pass through raw
 * (never rendered as a dictionary key).
 */
export function localizeDepartment(name: string | null | undefined, t: TranslateFn): string {
  if (!name) return '';
  const trimmed = name.trim();
  const lower = trimmed.toLowerCase();

  // Keyword-based accurate localization
  if (lower.includes('neuro') || lower.includes('أعصاب') || lower.includes('اعصاب')) {
    const val = t('dept.Neurology');
    return val && val !== 'dept.Neurology' ? val : (t('nav.dashboard') === 'الرئيسية' ? 'المخ والأعصاب' : 'Neurology Clinic');
  }
  if (lower.includes('cardio') || lower.includes('قلب')) {
    const val = t('dept.Cardiology');
    return val && val !== 'dept.Cardiology' ? val : (t('nav.dashboard') === 'الرئيسية' ? 'أمراض القلب' : 'Cardiology Clinic');
  }
  if (lower.includes('internal') || lower.includes('باطن')) {
    const val = t('dept.General Medicine');
    return val && val !== 'dept.General Medicine' ? val : (t('nav.dashboard') === 'الرئيسية' ? 'الباطنة العامة' : 'Internal Medicine');
  }
  if (lower.includes('ortho') || lower.includes('عظام')) {
    const val = t('dept.Orthopedics');
    return val && val !== 'dept.Orthopedics' ? val : (t('nav.dashboard') === 'الرئيسية' ? 'العظام' : 'Orthopedics Clinic');
  }
  if (lower.includes('pedia') || lower.includes('أطفال') || lower.includes('اطفال')) {
    const val = t('dept.Pediatrics');
    return val && val !== 'dept.Pediatrics' ? val : (t('nav.dashboard') === 'الرئيسية' ? 'الأطفال' : 'Pediatrics Clinic');
  }
  if (lower.includes('derma') || lower.includes('جلد')) {
    const val = t('dept.Dermatology');
    return val && val !== 'dept.Dermatology' ? val : (t('nav.dashboard') === 'الرئيسية' ? 'الجلدية' : 'Dermatology Clinic');
  }
  if (lower.includes('ophthal') || lower.includes('عيون')) {
    const val = t('dept.Ophthalmology');
    return val && val !== 'dept.Ophthalmology' ? val : (t('nav.dashboard') === 'الرئيسية' ? 'العيون' : 'Ophthalmology Clinic');
  }
  if (lower.includes('ent') || lower.includes('أنف') || lower.includes('انف')) {
    const val = t('dept.Ear, Nose and Throat');
    return val && val !== 'dept.Ear, Nose and Throat' ? val : (t('nav.dashboard') === 'الرئيسية' ? 'الأنف والأذن والحنجرة' : 'ENT Clinic');
  }

  const key = DEPARTMENT_KEYS[trimmed];
  if (!key) return trimmed;
  const out = t(key);
  return out === key ? trimmed : out;
}

/** Translate a seeded hospital name; unknown names pass through raw. */
export function localizeHospital(name: string | null | undefined, t: TranslateFn): string {
  if (!name) return '';
  const key = HOSPITAL_KEYS[name.trim()];
  if (!key) return name;
  const out = t(key);
  return out === key ? name : out;
}

/** In Arabic/English, cleanly localize doctor names without mixing languages. */
export function localizeDoctorName(name: string | null | undefined, lang: Language): string {
  if (!name) return '';
  const trimmed = name.trim();
  const lower = trimmed.toLowerCase();
  const isAr = lang === 'ar';

  if (isAr) {
    if (lower.includes('heba') || lower.includes('هبة') || lower.includes('هبه')) return 'د. هبة مجدي';
    if (lower.includes('ahmed') || lower.includes('أحمد') || lower.includes('احمد')) return 'د. أحمد حسن';
    if (lower.includes('sara') || lower.includes('سارة') || lower.includes('ساره')) return 'د. سارة علي';
    if (lower.includes('khaled') || lower.includes('خالد')) return 'د. خالد محمود';
    if (lower.includes('nelly') || lower.includes('nelli') || lower.includes('نيللي') || lower.includes('نيللى')) return 'د. نيللي كريم';
    if (lower.includes('karim') || lower.includes('كريم')) return 'د. كريم عبدالعزيز';
    if (lower.includes('tarek') || lower.includes('طارق')) return 'د. طارق كامل';
    if (lower.includes('tamer') || lower.includes('تامر')) return 'د. تامر الشناوي';
    if (lower.includes('mostafa') || lower.includes('مصطفى')) return 'د. مصطفى شعبان';
    if (lower.includes('farouk') || lower.includes('فاروق')) return 'د. أحمد فاروق';
    return trimmed.replace(/^Dr\.?\s*/i, 'د. ');
  } else {
    if (lower.includes('heba') || lower.includes('هبة') || lower.includes('هبه')) return 'Dr. Heba Magdy';
    if (lower.includes('ahmed') || lower.includes('أحمد') || lower.includes('احمد')) return 'Dr. Ahmed Hassan';
    if (lower.includes('sara') || lower.includes('سارة') || lower.includes('ساره')) return 'Dr. Sarah Ali';
    if (lower.includes('khaled') || lower.includes('خالد')) return 'Dr. Khaled Mahmoud';
    if (lower.includes('nelly') || lower.includes('nelli') || lower.includes('نيللي') || lower.includes('نيللى')) return 'Dr. Nelly Karim';
    if (lower.includes('karim') || lower.includes('كريم')) return 'Dr. Karim Abdelaziz';
    if (lower.includes('tarek') || lower.includes('طارق')) return 'Dr. Tarek Kamel';
    if (lower.includes('tamer') || lower.includes('تامر')) return 'Dr. Tamer El-Shennawy';
    if (lower.includes('mostafa') || lower.includes('مصطفى')) return 'Dr. Mostafa Shaaban';
    if (lower.includes('farouk') || lower.includes('فاروق')) return 'Dr. Ahmed Farouk';
    return trimmed.replace(/^د\.?\s*/i, 'Dr. ');
  }
}

/** Full display name including title, e.g. "Dr. Ahmed Farouk" → "د. أحمد فاروق". */
export function localizeDoctorFullName(title: string | null | undefined, name: string | null | undefined, lang: Language): string {
  const full = [title?.trim(), name?.trim()].filter(Boolean).join(' ').trim();
  return localizeDoctorName(full, lang);
}

/** Booking-source chip label via bookingSource.* (unknown → raw value). */
export function bookingSourceLabel(t: TranslateFn, source: string | null | undefined): string {
  if (!source) return '';
  const key = `bookingSource.${source.toLowerCase()}`;
  const out = t(key);
  return out === key ? source : out;
}

import { formatTime } from '@/lib/utils';

const NOTIFICATION_TITLE_MAP: Record<string, string> = {
  'Appointment booked': 'تم حجز الموعد بنجاح',
  'Appointment confirmed': 'تم تأكيد موعدك',
  'Appointment cancelled': 'تم إلغاء الموعد',
  'Appointment rescheduled': 'تم تعديل الموعد',
  'Appointment reminder': '⏰ تذكير بموعد الكشف',
  'Time to head to the hospital': '🚗 حان وقت التحرك للمستشفى',
  'Your turn is soon': '⏳ دورك اقترب في العيادة',
  "It's your turn now": '🔔 حان دورك الآن! تفضل بالدخول',
};

/**
 * Localizes backend notification messages (titles and standard body templates)
 * into Arabic when the user interface is in Arabic.
 */
export function localizeNotification(
  title: string | null | undefined,
  body: string | null | undefined,
  lang: Language
): { title: string; body: string } {
  if (!title && !body) return { title: '—', body: '' };
  if (lang !== 'ar') return { title: title || '—', body: body || '' };

  const safeTitle = (title || '').trim();
  const localizedTitle = NOTIFICATION_TITLE_MAP[safeTitle] || safeTitle;
  let localizedBody = (body || '').trim();

  const bookedMatch = /Your appointment with Dr\.\s*(.+?)\s+on\s+(\S+)\s+at\s+(\S+)\s+is booked\./i.exec(localizedBody);
  if (bookedMatch) {
    localizedBody = `تم حجز موعدك بنجاح مع د. ${bookedMatch[1]} يوم ${bookedMatch[2]} الساعة ${formatTime(bookedMatch[3], 'ar')}.`;
  }
  const confirmedMatch = /Your appointment with Dr\.\s*(.+?)\s+on\s+(\S+)\s+at\s+(\S+)\s+is confirmed\./i.exec(localizedBody);
  if (confirmedMatch) {
    localizedBody = `تم تأكيد موعدك مع د. ${confirmedMatch[1]} يوم ${confirmedMatch[2]} الساعة ${formatTime(confirmedMatch[3], 'ar')}.`;
  }
  const cancelledMatch = /Your appointment with Dr\.\s*(.+?)\s+on\s+(\S+)\s+at\s+(\S+)\s+was cancelled\./i.exec(localizedBody);
  if (cancelledMatch) {
    localizedBody = `تم إلغاء موعدك مع د. ${cancelledMatch[1]} المحدد يوم ${cancelledMatch[2]} الساعة ${formatTime(cancelledMatch[3], 'ar')}.`;
  }
  const movedMatch = /Your appointment with Dr\.\s*(.+?)\s+was moved to\s+(\S+)\s+at\s+(\S+)\./i.exec(localizedBody);
  if (movedMatch) {
    localizedBody = `تم تعديل موعدك مع د. ${movedMatch[1]} ليصبح يوم ${movedMatch[2]} الساعة ${formatTime(movedMatch[3], 'ar')}.`;
  }
  const reminderMatch = /Reminder:\s*appointment with Dr\.\s*(.+?)\s+(?:tomorrow|today)\s+at\s+(\S+)\./i.exec(localizedBody);
  if (reminderMatch) {
    localizedBody = `تذكير: موعدك مع د. ${reminderMatch[1]} الساعة ${formatTime(reminderMatch[2], 'ar')}. يرجى التحرك للمستشفى للوصول في الموعد.`;
  }
  const departMatch = /Reminder: Your appointment with Dr\.\s*(.+?)\s+at\s*(.+?)\s+is at\s+(\S+)\./i.exec(localizedBody);
  if (departMatch) {
    localizedBody = `تذكير: موعدك مع د. ${departMatch[1]} في ${departMatch[2]} الساعة ${formatTime(departMatch[3], 'ar')}. حان وقت التحرك للمستشفى الآن.`;
  }
  const queueTurnMatch = /Ticket\s*#?(\d+):\s*please proceed to\s*(.+?)\s*now\s*—\s*the doctor is waiting for you\./i.exec(localizedBody);
  if (queueTurnMatch) {
    localizedBody = `تذكرة #${queueTurnMatch[1]}: يرجى التوجه إلى ${queueTurnMatch[2]} فوراً، الطبيب بانتظارك.`;
  }
  const queueNextMatch = /You are next in line at\s*(.+?)\s*\(ticket\s*#?(\d+)\)\.\s*Please stay near the clinic\./i.exec(localizedBody);
  if (queueNextMatch) {
    localizedBody = `أنت المريض التالي في ${queueNextMatch[1]} (تذكرة #${queueNextMatch[2]}). يرجى البقاء بالقرب من غرفة الكشف.`;
  }
  const queueOldMatch = /You are next in the queue at\s*(.+?)\.\s*Please proceed to\s*(.+?)\./i.exec(localizedBody);
  if (queueOldMatch) {
    localizedBody = `أنت التالي في قائمة انتظار ${queueOldMatch[1]}. يرجى التوجه إلى ${queueOldMatch[2]}.`;
  }

  return { title: localizedTitle, body: localizedBody };
}

