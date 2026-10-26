import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useEffect, useMemo, useRef, useState } from 'react';
import { useLocation } from 'react-router-dom';
import { aiApi } from '@/api/ai';
import { hospitalsApi } from '@/api/hospitals';
import { useAuth, primaryRole } from '@/auth/AuthContext';
import { useT, useLang, safeEnumT } from '@/i18n';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import { Select } from '@/components/ui/Input';
import { Skeleton } from '@/components/ui/Skeleton';
import { useToast } from '@/components/ui/Toast';
import { formatDate, formatDateTime, localizeDepartment, localizeDoctorName, localizeHospital } from '@/i18n/helpers';
import { cn, formatTime, relativeTime } from '@/lib/utils';
import { getDoctorAvatar } from '@/lib/doctorAvatars';
import {
  IconActivity,
  IconAlertTriangle,
  IconBuilding,
  IconCalendar,
  IconCheck,
  IconChat,
  IconClipboard,
  IconClock,
  IconFileText,
  IconGlobe,
  IconHeart,
  IconMapPin,
  IconPhone,
  IconPlus,
  IconSend,
  IconShield,
  IconSparkles,
  IconStethoscope,
  IconTrash,
  IconUser,
  IconX,
} from '@/components/ui/icons';

function RenderSuggestionIcon({ icon, size = 15, className }: { icon?: string; size?: number; className?: string }) {
  const norm = (icon || '').toLowerCase();
  if (norm.includes('stethoscope') || norm.includes('كشف') || norm.includes('عياد') || norm.includes('طبيب') || norm.includes('doctor') || norm.includes('clinic')) {
    return <IconStethoscope size={size} className={cn('text-teal-500', className)} />;
  }
  if (norm.includes('clock') || norm.includes('time') || norm.includes('وقت') || norm.includes('انتظار') || norm.includes('مواعيد') || norm.includes('hours')) {
    return <IconClock size={size} className={cn('text-cyan-500', className)} />;
  }
  if (norm.includes('clipboard') || norm.includes('doc') || norm.includes('أوراق') || norm.includes('تعليمات') || norm.includes('تقرير')) {
    return <IconClipboard size={size} className={cn('text-blue-500', className)} />;
  }
  if (norm.includes('user') || norm.includes('مريض') || norm.includes('عائلة') || norm.includes('family')) {
    return <IconUser size={size} className={cn('text-emerald-500', className)} />;
  }
  if (norm.includes('alert') || norm.includes('emergency') || norm.includes('طوارئ') || norm.includes('إسعاف') || norm.includes('ambulance')) {
    return <IconAlertTriangle size={size} className={cn('text-rose-500', className)} />;
  }
  if (norm.includes('hospital') || norm.includes('مستشفى') || norm.includes('building') || norm.includes('قسم')) {
    return <IconBuilding size={size} className={cn('text-purple-500', className)} />;
  }
  if (norm.includes('phone') || norm.includes('هاتف') || norm.includes('call') || norm.includes('اتصال')) {
    return <IconPhone size={size} className={cn('text-teal-500', className)} />;
  }
  if (norm.includes('calendar') || norm.includes('موعد') || norm.includes('تاريخ') || norm.includes('slot') || norm.includes('week')) {
    return <IconCalendar size={size} className={cn('text-amber-500', className)} />;
  }
  if (norm.includes('pin') || norm.includes('location') || norm.includes('مكان') || norm.includes('موقع') || norm.includes('طريق')) {
    return <IconMapPin size={size} className={cn('text-rose-500', className)} />;
  }
  if (norm.includes('check') || norm.includes('تأكيد') || norm.includes('confirm') || norm.includes('yes')) {
    return <IconCheck size={size} className={cn('text-emerald-500', className)} />;
  }
  return <IconSparkles size={size} className={cn('text-teal-500', className)} />;
}
import type { Appointment, ChatMessage, ChatResponse, Citation, Conversation, PendingAction } from '@/types/api';

const ACTIVE_CONVERSATION_KEY = 'pulseops.ai.conversation';

export interface AssistantChatProps {
  className?: string;
}

type Resolution = 'confirmed' | 'cancelled';

interface RenderedMessage {
  id: string;
  role: 'user' | 'assistant' | string;
  content: string;
  created_at: string;
  tool_name?: string | null;
  citations?: Citation[] | null;
  safety_flag?: boolean;
  meta?: ChatResponse;
}

interface ActionHandlers {
  onAction: (action: PendingAction, kind: 'confirm' | 'cancel') => Promise<void>;
  busyActionId: string | null;
  resolutions: Record<string, Resolution>;
}

export interface DynamicSuggestion {
  icon: string;
  label: string;
  text: string;
}

export function generateContextualSuggestions(
  lastMsg: RenderedMessage | null,
  lang: 'ar' | 'en',
  role: string = 'PATIENT'
): DynamicSuggestion[] {
  // If there are no messages yet or conversation just started — role-aware openers.
  if (!lastMsg) {
    const roleOpeners: Record<string, { ar: DynamicSuggestion[]; en: DynamicSuggestion[] }> = {
      DOCTOR: {
        ar: [
          { icon: '📋', label: 'ملخص طابوري الآن', text: 'لخص لي حالة طابور عيادتي الآن: مين اللي بينتظر ومين في الكشف؟' },
          { icon: '⏱️', label: 'وقت الانتظار المتوقع', text: 'إيه متوسط وقت الانتظار في عيادتي دلوقتي؟' },
          { icon: '👥', label: 'مرضى النهاردة', text: 'مين المرضى المسجلين في جدولي النهاردة؟' },
        ],
        en: [
          { icon: '📋', label: 'My queue now', text: 'Summarize my clinic queue right now: who is waiting and who is in consultation?' },
          { icon: '⏱️', label: 'Expected wait', text: 'What is the current average wait in my clinic?' },
          { icon: '👥', label: 'Today’s patients', text: 'Who are the patients on my schedule today?' },
        ],
      },
      RECEPTIONIST: {
        ar: [
          { icon: '🚶', label: 'إزاي أسجل Walk-in؟', text: 'إزاي أسجل مريض walk-in جديد في قسم؟' },
          { icon: '🔍', label: 'أقرب موعد متاح', text: 'إيه أقرب موعد متاح في العيادات النهاردة؟' },
          { icon: '✅', label: 'خطوات تسجيل الحضور', text: 'إيه خطوات تسجيل حضور مريض واصلة للعيادة؟' },
        ],
        en: [
          { icon: '🚶', label: 'Register a walk-in', text: 'How do I register a new walk-in patient into a department queue?' },
          { icon: '🔍', label: 'Earliest available slot', text: 'What is the earliest available appointment today?' },
          { icon: '✅', label: 'Check-in steps', text: 'What are the steps to check in an arriving patient?' },
        ],
      },
      NURSE: {
        ar: [
          { icon: '🚑', label: 'وصولين النهاردة', text: 'ملخص الوصولين المتوقعين النهاردة في قسمي.' },
          { icon: '📊', label: 'حالة الطوابير', text: 'إيه حالة الطوابير الحالية في الأقسام؟' },
        ],
        en: [
          { icon: '🚑', label: 'Today’s arrivals', text: 'Summarize today’s expected arrivals for my department.' },
          { icon: '📊', label: 'Queue status', text: 'What is the current queue status across clinics?' },
        ],
      },
      DEPARTMENT_MANAGER: {
        ar: [
          { icon: '🔥', label: 'ليه قسمي مزدحم؟', text: 'ليه قسمي مزدحم النهاردة وإيه أكبر اختناق فيه؟' },
          { icon: '📈', label: 'توقع الحمل', text: 'إيه توقع الحمل على القسم الأسبوع الجاي؟' },
          { icon: '💡', label: 'توصيات تحسين', text: 'إيه التوصيات المتاحة لتحسين تدفق القسم؟' },
        ],
        en: [
          { icon: '🔥', label: 'Why is my department busy?', text: 'Why is my department busy today and what is the biggest bottleneck?' },
          { icon: '📈', label: 'Load forecast', text: 'What is the forecasted load for my department next week?' },
          { icon: '💡', label: 'Improvements', text: 'What recommendations are available to improve my department flow?' },
        ],
      },
      HOSPITAL_ADMIN: {
        ar: [
          { icon: '🏥', label: 'إيه اللي محتاج انتباه؟', text: 'إيه الأقسام اللي محتاجة انتباه في المستشفى دلوقتي؟' },
          { icon: '📋', label: 'ملخص التشغيل', text: 'اعملي ملخص تشغيل سريع للمستشفى النهاردة.' },
        ],
        en: [
          { icon: '🏥', label: 'What needs attention?', text: 'Which departments currently need attention across the hospital?' },
          { icon: '📋', label: 'Ops summary', text: 'Give me a quick operational summary of the hospital today.' },
        ],
      },
      SYSTEM_ADMIN: {
        ar: [
          { icon: '🛡️', label: 'حالة المنصة', text: 'إيه حالة صحة منصة PulseOps الحالية؟' },
          { icon: '🤖', label: 'استخدام الذكاء الاصطناعي', text: 'إيه آخر أنشطة استخدام الذكاء الاصطناعي على المنصة؟' },
        ],
        en: [
          { icon: '🛡️', label: 'Platform health', text: 'What is the current health status of the PulseOps platform?' },
          { icon: '🤖', label: 'AI usage', text: 'What is the recent AI usage activity on the platform?' },
        ],
      },
      PATIENT: {
        ar: [
          { icon: 'icon', label: 'حجز كشف عيادة', text: 'أريد حجز موعد في العيادات لأقرب وقت متاح' },
          { icon: '⏱️', label: 'حالة قائمة الانتظار', text: 'ما هي حالة قائمة الانتظار الحالية ومتوسط وقت الكشف؟' },
          { icon: 'icon', label: 'الأوراق والتعليمات', text: 'ما هي الأوراق والتعليمات المطلوبة لزيارة المستشفى؟' },
          { icon: 'icon‍⚕️', label: 'الأطباء المتاحون', text: 'من هم الأطباء والاستشاريون المتاحون للكشف اليوم؟' },
        ],
        en: [
          { icon: 'icon', label: 'Book Appointment', text: 'I want to book an appointment with available clinics as soon as possible' },
          { icon: '⏱️', label: 'Queue Status', text: 'What is the current queue status and average waiting time?' },
          { icon: 'icon', label: 'Required Documents', text: 'What documents and instructions are required for my hospital visit?' },
          { icon: 'icon‍⚕️', label: 'Available Doctors', text: 'Which doctors and specialists are available today?' },
        ],
      },
    };
    const set = roleOpeners[role] ?? roleOpeners.PATIENT;
    return lang === 'ar' ? set.ar : set.en;
  }

  // 1. If server returned suggestions in metadata, prioritize them!
  const serverReplies = lastMsg.meta?.suggested_replies;
  if (Array.isArray(serverReplies) && serverReplies.length > 0) {
    return serverReplies.map((r) => ({
      icon: r.icon || 'icon',
      label: r.label,
      text: r.text,
    }));
  }

  const content = (lastMsg.content || '').trim();
  const lower = content.toLowerCase();
  const meta = lastMsg.meta;
  const hasPendingAction = Boolean(meta?.pending_action);
  const isEmergency = Boolean(meta?.emergency || lastMsg.safety_flag);

  const results: DynamicSuggestion[] = [];

  // A. Emergency / Urgent symptoms
  if (isEmergency || /طوارئ|إسعاف|حرج|emergency|ambulance/i.test(lower)) {
    if (lang === 'ar') {
      return [
        { icon: 'icon', label: 'الاتصال بالإسعاف (123)', text: 'أريد طلب الإسعاف فوراً لحالة طارئة' },
        { icon: 'icon', label: 'طريق قسم الطوارئ', text: 'أين يقع قسم الطوارئ بالمستشفى وكيف أصل إليه؟' },
        { icon: 'icon', label: 'هاتف طوارئ المستشفى', text: 'ما هو رقم هاتف الطوارئ المباشر بالمستشفى؟' },
      ];
    }
    return [
      { icon: 'icon', label: 'Call Ambulance', text: 'I need to contact emergency services immediately' },
      { icon: 'icon', label: 'ER Location', text: 'Where is the hospital emergency department located?' },
      { icon: 'icon', label: 'Emergency Hotline', text: 'What is the direct emergency contact number?' },
    ];
  }

  // B. Pending Action / Confirmation needed
  if (hasPendingAction || /يرجى تأكيد|تأكيد الحجز|هل تؤكد|confirm the|confirm your/i.test(lower)) {
    if (lang === 'ar') {
      return [
        { icon: '✅', label: 'تأكيد الحجز الآن', text: 'نعم، أؤكد حجز هذا الموعد' },
        { icon: 'icon', label: 'تغيير موعد الكشف', text: 'أريد اختيار توقيت كشف آخر لو سمحت' },
        { icon: '❌', label: 'إلغاء الطلب', text: 'أريد إلغاء طلب الحجز' },
        { icon: 'icon', label: 'الأوراق المطلوبة للزيارة', text: 'ما هي الأوراق والمستندات المطلوبة عند الحضور؟' },
      ];
    }
    return [
      { icon: '✅', label: 'Confirm Booking', text: 'Yes, please confirm this appointment booking' },
      { icon: 'icon', label: 'Pick Different Time', text: 'I want to pick a different appointment time' },
      { icon: '❌', label: 'Cancel Request', text: 'Please cancel this booking request' },
      { icon: 'icon', label: 'Required Documents', text: 'What documents should I bring to the visit?' },
    ];
  }

  // C. Successful Booking / Completed
  if (/تم الحجز|تم تأكيد|بنجاح|تذكرتك|رقم الحجز|booked successfully|appointment confirmed/i.test(lower)) {
    if (lang === 'ar') {
      return [
        { icon: 'icon', label: 'عرض تفاصيل موعدي', text: 'أريد مراجعة تفاصيل الموعد المحجوز بالكامل' },
        { icon: 'icon', label: 'إرشادات الوصول للعيادة', text: 'كيف أصل إلى العيادة يوم الموعد وما رقم الغرفة؟' },
        { icon: 'icon', label: 'إشعارات التذكير', text: 'هل ستصلني رسالة تذكيرية قبل الموعد؟' },
        { icon: 'icon‍icon‍icon', label: 'حجز موعد لمريض آخر', text: 'أريد حجز موعد كشف لمريض آخر من العائلة' },
      ];
    }
    return [
      { icon: 'icon', label: 'View Appointment', text: 'Review all details of my booked appointment' },
      { icon: 'icon', label: 'Directions to Clinic', text: 'How do I reach the clinic room on my appointment day?' },
      { icon: 'icon', label: 'Reminder Alerts', text: 'Will I get an SMS or notification before the visit?' },
      { icon: 'icon‍icon‍icon', label: 'Book for Family Member', text: 'I want to book an appointment for another family member' },
    ];
  }

  // D. Dynamic Doctor Name Extraction if doctor names are listed
  const doctorMatches = content.match(/(?:دكتور|د\.|طبيب|د\/)\s*([\u0621-\u064A\w\s]{3,22})/gu);
  if (doctorMatches && doctorMatches.length > 0) {
    const uniqueDoctors = Array.from(new Set(doctorMatches.map((d) => d.trim()))).slice(0, 2);
    for (const doc of uniqueDoctors) {
      results.push({
        icon: 'icon‍⚕️',
        label: lang === 'ar' ? `الحجز مع ${doc}` : `Book with ${doc}`,
        text: lang === 'ar' ? `أريد حجز موعد كشف مع ${doc}` : `I want to book an appointment with ${doc}`,
      });
    }
  }

  // E. Timing preference / shift inquiry
  if (/صباح|مساء|تفضل|أقرب وقت|وقت|تاريخ|أيام|يوم|morning|evening|prefer|slot|when|available time/i.test(lower)) {
    if (lang === 'ar') {
      results.push(
        { icon: 'icon', label: 'فترة صباحية (9ص - 1ظ)', text: 'أفضل موعداً في الفترة الصباحية' },
        { icon: 'icon', label: 'فترة مسائية (4ع - 8م)', text: 'أفضل موعداً في الفترة المسائية' },
        { icon: '⚡', label: 'أقرب موعد متاح اليوم', text: 'أريد أقرب موعد متاح اليوم أو غداً' },
        { icon: 'icon', label: 'بداية الأسبوع القادم', text: 'هل يوجد موعد متاح في بداية الأسبوع القادم؟' }
      );
    } else {
      results.push(
        { icon: 'icon', label: 'Morning Slot', text: 'I prefer an appointment in the morning' },
        { icon: 'icon', label: 'Evening Slot', text: 'I prefer an appointment in the evening' },
        { icon: '⚡', label: 'Earliest Available', text: 'Give me the earliest available slot today or tomorrow' },
        { icon: 'icon', label: 'Next Week Slot', text: 'Is there an available slot next week?' }
      );
    }
  }

  // F. Doctors / Clinics / Specialties inquiry
  if (results.length < 3 && /عيادة|تخصص|طبيب|دكتور|استشاري|قلب|باطنة|عظام|أطفال|جلدية|جراحة|رمد|clinic|doctor|specialty|cardio/i.test(lower)) {
    if (lang === 'ar') {
      results.push(
        { icon: 'icon‍⚕️', label: 'حجز مع أول طبيب متاح', text: 'أريد حجز الموعد مع أول طبيب استشاري متاح في هذا التخصص' },
        { icon: 'icon', label: 'المواعيد الشاغرة هذا الأسبوع', text: 'ما هي كافة المواعيد الشاغرة المتاحة هذا الأسبوع؟' },
        { icon: 'icon', label: 'رسوم الكشف والتأمين', text: 'ما هي رسوم كشف هذه العيادة وهل تشمل التأمين الطبي؟' },
        { icon: 'icon', label: 'موقع العيادة بالمستشفى', text: 'أين تقع هذه العيادة في المستشفى وما رقم الدور؟' }
      );
    } else {
      results.push(
        { icon: 'icon‍⚕️', label: 'First Available Doctor', text: 'Book an appointment with the first available consultant' },
        { icon: 'icon', label: 'Available Slots', text: 'What slots are open this week?' },
        { icon: 'icon', label: 'Fees & Insurance', text: 'What is the consultation fee and is insurance accepted?' },
        { icon: 'icon', label: 'Clinic Location', text: 'Where is this clinic located in the hospital?' }
      );
    }
  }

  // G. Queue status / waiting times
  if (results.length < 3 && /انتظار|طابور|دور|دقيقة|تذكرة|شاشة|queue|wait|delay/i.test(lower)) {
    if (lang === 'ar') {
      results.push(
        { icon: 'icon', label: 'تنبيهي عند اقتراب دوري', text: 'كيف يتم تنبيهي عند اقتراب دوري في العيادة؟' },
        { icon: 'icon', label: 'الانتظار في الاستراحة', text: 'هل يمكنني الانتظار في الاستراحة الخارجية حتى يحين دوري؟' },
        { icon: '⏱️', label: 'تحديث وقت الانتظار الآن', text: 'ما هو متوسط وقت الانتظار المتبقي الآن؟' },
        { icon: 'icon', label: 'حجز كشف ليوم آخر', text: 'أريد حجز موعد مسبق في يوم آخر لتفادي الانتظار' }
      );
    } else {
      results.push(
        { icon: 'icon', label: 'Notify Before Turn', text: 'How will I be notified when my turn is near?' },
        { icon: 'icon', label: 'Wait in Lounge', text: 'Can I wait in the lounge until my turn is called?' },
        { icon: '⏱️', label: 'Update Wait Time', text: 'Is there an update on current waiting time?' },
        { icon: 'icon', label: 'Book Another Day', text: 'I want to schedule for another day to avoid queueing' }
      );
    }
  }

  // H. Documents / policies / lab tests
  if (results.length < 3 && /أوراق|مستندات|تأمين|صيام|تحاليل|أشعة|زيارة|تعليمات|policy|document|test|insurance/i.test(lower)) {
    if (lang === 'ar') {
      results.push(
        { icon: 'icon', label: 'شركات التأمين المعتمدة', text: 'ما هي شركات التأمين الطبي المعتمدة لدى المستشفى؟' },
        { icon: 'icon', label: 'شروط الصيام للتحاليل', text: 'هل يتطلب هذا الفحص أو التحليل الصيام قبل الحضور؟' },
        { icon: 'icon', label: 'مكان شباك الاستقبال', text: 'أين أتوجه لفتح الملف فور وصولي للمستشفى؟' },
        { icon: 'icon', label: 'مواعيد عمل الاستقبال', text: 'ما هي مواعيد عمل شباك الاستقبال وقطع التذاكر؟' }
      );
    } else {
      results.push(
        { icon: 'icon', label: 'Accepted Insurance', text: 'Which medical insurance providers do you accept?' },
        { icon: 'icon', label: 'Fasting Instructions', text: 'Does this test require fasting before arrival?' },
        { icon: 'icon', label: 'Reception Location', text: 'Where should I go to check in upon arrival?' },
        { icon: 'icon', label: 'Desk Working Hours', text: 'What are the reception desk working hours?' }
      );
    }
  }

  // Fallback if not enough results
  if (results.length === 0) {
    if (lang === 'ar') {
      results.push(
        { icon: 'icon', label: 'حجز موعد في عيادة', text: 'أريد حجز موعد في العيادات لأقرب وقت متاح' },
        { icon: '⏱️', label: 'الاستعلام عن قائمة الانتظار', text: 'ما هي حالة قائمة الانتظار الحالية في العيادات؟' },
        { icon: 'icon', label: 'مواعيد زيارة المرضى', text: 'ما هي مواعيد الزيارة الرسمية للمرضى بالمستشفى؟' },
        { icon: 'icon', label: 'شكراً، هذا كافٍ', text: 'شكراً جزيلاً لك، هذا كل ما أحتاجه الآن' }
      );
    } else {
      results.push(
        { icon: 'icon', label: 'Book Clinic Slot', text: 'I want to book an appointment with available clinics' },
        { icon: '⏱️', label: 'Queue Status', text: 'What is the current queue status across clinics?' },
        { icon: 'icon', label: 'Visiting Hours', text: 'What are the official hospital visiting hours?' },
        { icon: 'icon', label: 'Thank You, Done', text: 'Thank you very much, that is all I need for now' }
      );
    }
  }

  // Deduplicate by text or label
  const seen = new Set<string>();
  const deduped: DynamicSuggestion[] = [];
  for (const item of results) {
    const key = item.label + '|' + item.text;
    if (!seen.has(key)) {
      seen.add(key);
      deduped.push(item);
    }
    if (deduped.length >= 4) break;
  }

  return deduped;
}

export function AssistantChat({ className }: AssistantChatProps) {
  const { hasRole, hospitals: sessionHospitals, roles } = useAuth();
  const t = useT();
  const { lang } = useLang();
  const toast = useToast();
  const queryClient = useQueryClient();
  const location = useLocation();
  const isPatient = hasRole('PATIENT');

  const [activeId, setActiveId] = useState<string | null>(() => localStorage.getItem(ACTIVE_CONVERSATION_KEY));
  const [draft, setDraft] = useState('');
  const [pendingUser, setPendingUser] = useState<string | null>(null);
  const [sendError, setSendError] = useState<string | null>(null);
  const [metaByMessageId, setMetaByMessageId] = useState<Record<string, ChatResponse>>({});
  const [resolutions, setResolutions] = useState<Record<string, Resolution>>({});
  const [busyActionId, setBusyActionId] = useState<string | null>(null);
  const [pickedHospitalId, setPickedHospitalId] = useState('');
  const [mobileDrawerOpen, setMobileDrawerOpen] = useState(false);
  const [conversationToDelete, setConversationToDelete] = useState<string | null>(null);
  const [deleteAllOpen, setDeleteAllOpen] = useState(false);

  // Streaming response state (SSE). `streamingText` is the progressively
  // rendered answer; it is replaced by the authoritative message on done.
  const [isStreaming, setIsStreaming] = useState(false);
  const [streamingText, setStreamingText] = useState<string | null>(null);
  const [toolActivity, setToolActivity] = useState<string | null>(null);
  const streamAbortRef = useRef<AbortController | null>(null);

  // Current-page context so the assistant resolves "this department"-style
  // references without the user repeating themselves.
  const pageContext = useMemo(
    () => ({ path: location.pathname, role: primaryRole(roles) ?? 'PATIENT' }),
    [location.pathname, roles],
  );

  // Role-aware assistant identity — the assistant is not "for patients" for everyone.
  const roleAI = useMemo(() => {
    const r = primaryRole(roles) ?? 'PATIENT';
    const map: Record<string, { name: { ar: string; en: string }; tag: { ar: string; en: string }; sub: { ar: string; en: string }; ph: { ar: string; en: string } }> = {
      PATIENT: {
        name: { ar: 'المساعد الطبي الذكي', en: 'PulseOps MedAI' },
        tag: { ar: 'استجابة فائقة السرعة', en: 'Ultra-Fast 3.5' },
        sub: { ar: 'حجز ومواعيد وإجابات من سياسات مستشفاك', en: 'Booking, appointments & policy answers' },
        ph: { ar: 'اكتب رسالتك… اسأل أو احجز موعد', en: 'Type your message… ask or book' },
      },
      DOCTOR: {
        name: { ar: 'مساعدك الإكلينيكي', en: 'Clinical Ops Assistant' },
        tag: { ar: 'وعي بالطابور', en: 'Queue-aware' },
        sub: { ar: 'طابورك وجدولك وتدفق عيادتك', en: 'Your queue, schedule & clinic flow' },
        ph: { ar: 'اسأل عن طابورك أو جدولك…', en: 'Ask about your queue or schedule…' },
      },
      RECEPTIONIST: {
        name: { ar: 'مساعد الاستقبال', en: 'Front Desk Assistant' },
        tag: { ar: 'سريع عملياً', en: 'Desk-fast' },
        sub: { ar: 'حضور وووكإن ومواعيد وإرشاد سريع', en: 'Check-ins, walk-ins & quick pointers' },
        ph: { ar: 'اسأل عن حضور أو ووكإن…', en: 'Ask about check-ins or walk-ins…' },
      },
      NURSE: {
        name: { ar: 'مساعد التمريض', en: 'Nursing Flow Assistant' },
        tag: { ar: 'لحظي', en: 'Live' },
        sub: { ar: 'الوصولون والطوابير في قسمك', en: 'Arrivals & queues in your department' },
        ph: { ar: 'اسأل عن الوصولين أو الطابور…', en: 'Ask about arrivals or queues…' },
      },
      DEPARTMENT_MANAGER: {
        name: { ar: 'مساعد العمليات', en: 'Operations Copilot' },
        tag: { ar: 'تحليلي', en: 'Analytical' },
        sub: { ar: 'اختناقات وتوقعات وتوصيات قسمك', en: 'Bottlenecks, forecasts & recommendations' },
        ph: { ar: 'اسأل ليه قسمك مزدحم أو إيه التوقعات…', en: 'Ask why your department is busy…' },
      },
      HOSPITAL_ADMIN: {
        name: { ar: 'مساعد إدارة المستشفى', en: 'Hospital Ops Copilot' },
        tag: { ar: 'تنفيذي', en: 'Executive' },
        sub: { ar: 'نظرة شاملة على تشغيل المستشفى', en: 'Hospital-wide operational insight' },
        ph: { ar: 'اسأل عن تشغيل المستشفى…', en: 'Ask about hospital operations…' },
      },
      SYSTEM_ADMIN: {
        name: { ar: 'مساعد المنصة', en: 'Platform Assistant' },
        tag: { ar: 'تقني', en: 'Technical' },
        sub: { ar: 'صحة المنصة والتدقيق والاستخدام', en: 'Platform health, audit & usage' },
        ph: { ar: 'اسأل عن حالة المنصة…', en: 'Ask about platform status…' },
      },
    };
    return map[r] ?? map.PATIENT;
  }, [roles]);

  const scrollRef = useRef<HTMLDivElement>(null);

  const conversationsQuery = useQuery({
    queryKey: ['ai', 'conversations'],
    queryFn: () => aiApi.listConversations(),
  });

  const messagesQuery = useQuery({
    queryKey: ['ai', 'messages', activeId],
    queryFn: () => aiApi.getMessages(activeId as string),
    enabled: Boolean(activeId),
  });

  const publicHospitalsQuery = useQuery({
    queryKey: ['hospitals', 'assistant'],
    queryFn: () => hospitalsApi.list({ page_size: 50 }),
    enabled: isPatient && sessionHospitals.length === 0,
  });

  const conversations: Conversation[] = useMemo(() => {
    const raw = conversationsQuery.data;
    if (Array.isArray(raw)) return raw;
    if (raw && typeof raw === 'object' && 'items' in raw && Array.isArray((raw as { items: unknown }).items)) {
      return (raw as { items: Conversation[] }).items;
    }
    return [];
  }, [conversationsQuery.data]);

  useEffect(() => {
    if (activeId) localStorage.setItem(ACTIVE_CONVERSATION_KEY, activeId);
    else localStorage.removeItem(ACTIVE_CONVERSATION_KEY);
  }, [activeId]);

  useEffect(() => {
    if (messagesQuery.isError && activeId) {
      localStorage.removeItem(ACTIVE_CONVERSATION_KEY);
      setActiveId(conversations[0]?.id || null);
    }
  }, [messagesQuery.isError, activeId, conversations]);

  useEffect(() => {
    if (conversationsQuery.isSuccess) {
      if (activeId && conversations.length > 0 && !conversations.some((c) => c.id === activeId)) {
        localStorage.removeItem(ACTIVE_CONVERSATION_KEY);
        setActiveId(conversations[0]?.id || null);
      }
    }
  }, [conversationsQuery.isSuccess, conversations, activeId]);

  useEffect(() => {
    scrollRef.current?.scrollTo({ top: scrollRef.current.scrollHeight, behavior: 'smooth' });
  }, [messagesQuery.data, pendingUser, sendError, streamingText, toolActivity]);

  useEffect(() => {
    if (!pickedHospitalId) {
      if (sessionHospitals[0]?.id) {
        setPickedHospitalId(sessionHospitals[0].id);
      } else if (publicHospitalsQuery.data?.items?.[0]?.id) {
        setPickedHospitalId(publicHospitalsQuery.data.items[0].id);
      }
    }
  }, [pickedHospitalId, sessionHospitals, publicHospitalsQuery.data]);

  const resolveHospitalId = (): string | undefined => {
    if (!isPatient) return undefined;
    return (
      pickedHospitalId ||
      sessionHospitals[0]?.id ||
      publicHospitalsQuery.data?.items?.[0]?.id ||
      undefined
    );
  };

  // --- mutations -----------------------------------------------------------

  const createMutation = useMutation({
    mutationFn: (targetHospitalId?: string) => {
      const hId = isPatient ? (targetHospitalId || resolveHospitalId()) : undefined;
      return aiApi.createConversation(hId);
    },
    onSuccess: (conversation) => {
      void queryClient.invalidateQueries({ queryKey: ['ai', 'conversations'] });
      setActiveId(conversation.id);
      setMetaByMessageId({});
      setResolutions({});
    },
    onError: (err: unknown) => {
      const msg = err instanceof Error ? err.message : t('ai.errorSendingMessage');
      setSendError(msg);
      setPendingUser(null);
    },
  });

  const confirmMutation = useMutation({ mutationFn: (actionId: string) => aiApi.confirmAction(actionId) });
  const cancelMutation = useMutation({ mutationFn: (actionId: string) => aiApi.cancelAction(actionId) });

  /**
   * Streaming send: immediately surfaces "thinking" + tool activity, renders
   * answer tokens as they arrive, then swaps in the authoritative message.
   */
  const runStream = async (conversationId: string, message: string) => {
    const controller = new AbortController();
    streamAbortRef.current = controller;
    setIsStreaming(true);
    setStreamingText(null);
    setToolActivity(null);
    try {
      const final = await aiApi.chatStream(conversationId, message, {
        signal: controller.signal,
        pageContext,
        onDelta: (delta) => {
          setStreamingText((prev) => (prev ?? '') + delta);
        },
        onStatus: (toolName, phase) => {
          setToolActivity(phase === 'start' ? toolName : null);
        },
      });
      setMetaByMessageId((prev) => ({ ...prev, [final.message.id]: final }));
      setPendingUser(null);
      setDraft('');
      setSendError(null);
      void queryClient.invalidateQueries({ queryKey: ['ai', 'messages', final.conversation_id] });
      void queryClient.invalidateQueries({ queryKey: ['ai', 'conversations'] });
    } catch (err: unknown) {
      if (err instanceof DOMException && err.name === 'AbortError') {
        // User cancelled: keep their message so they can edit and resend.
        return;
      }
      const msgText = err instanceof Error ? err.message : t('ai.errorSendingMessage');
      const isNotFound =
        msgText.includes('404') ||
        msgText.includes('NOT_FOUND') ||
        msgText.includes('not found') ||
        msgText.includes('Conversation not found');
      if (isNotFound && activeId) {
        // Stale conversation (e.g. cleared server-side): auto-create a fresh
        // one and resend instead of dead-ending the user in a retry loop.
        localStorage.removeItem(ACTIVE_CONVERSATION_KEY);
        setActiveId(null);
        const targetHospId = resolveHospitalId();
        createMutation.mutate(targetHospId, {
          onSuccess: (conversation) => {
            void runStream(conversation.id, message);
          },
        });
        return;
      }
      setSendError(msgText);
      // Keep pendingUser visible with error indicator so the user's message is not lost!
    } finally {
      setIsStreaming(false);
      setStreamingText(null);
      setToolActivity(null);
      streamAbortRef.current = null;
    }
  };

  const deleteConversationMutation = useMutation({
    mutationFn: (id: string) => aiApi.deleteConversation(id),
    onSuccess: (_, deletedId) => {
      void queryClient.invalidateQueries({ queryKey: ['ai', 'conversations'] });
      if (activeId === deletedId) {
        setActiveId(null);
        localStorage.removeItem(ACTIVE_CONVERSATION_KEY);
      }
      toast.success(lang === 'ar' ? 'تم حذف المحادثة بنجاح' : 'Conversation deleted');
    },
    onError: () => toast.error(lang === 'ar' ? 'فشل حذف المحادثة' : 'Failed to delete conversation'),
  });

  const deleteAllConversationsMutation = useMutation({
    mutationFn: () => aiApi.deleteAllConversations(),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['ai', 'conversations'] });
      setActiveId(null);
      localStorage.removeItem(ACTIVE_CONVERSATION_KEY);
      toast.success(lang === 'ar' ? 'تم مسح جميع المحادثات بنجاح' : 'All conversations cleared');
    },
    onError: () => toast.error(lang === 'ar' ? 'فشل مسح المحادثات' : 'Failed to clear conversations'),
  });

  const handleAction = async (action: PendingAction, kind: 'confirm' | 'cancel') => {
    setBusyActionId(action.action_id);
    try {
      if (kind === 'confirm') {
        const res = await confirmMutation.mutateAsync(action.action_id);
        const appointment = res?.appointment;
        // Never auto-confirm; only refresh server state after an explicit user confirmation.
        await queryClient.invalidateQueries({ queryKey: ['appointments'] });
        if (appointment || action.action === 'CANCEL_ALL') {
          setResolutions((prev) => ({ ...prev, [action.action_id]: 'confirmed' }));
        }
        return;
      }
      await cancelMutation.mutateAsync(action.action_id);
      setResolutions((prev) => ({ ...prev, [action.action_id]: 'cancelled' }));
    } finally {
      setBusyActionId(null);
    }
  };

  // --- send & retry --------------------------------------------------------

  const sendWithText = (textToSend: string) => {
    const text = textToSend.trim();
    if (!text || isStreaming || createMutation.isPending) return;
    setSendError(null);
    setPendingUser(text);

    if (!activeId) {
      const targetHospId = resolveHospitalId();
      createMutation.mutate(targetHospId, {
        onSuccess: (conversation) => {
          void runStream(conversation.id, text);
        },
        onError: (err: unknown) => {
          const msg = err instanceof Error ? err.message : (t('ai.errorSendingMessage') || 'فشل بدء المحادثة');
          setSendError(msg);
        },
      });
      return;
    }
    void runStream(activeId, text);
  };

  const send = () => {
    const text = draft.trim();
    if (!text || isStreaming || createMutation.isPending) return;
    setDraft('');
    sendWithText(text);
  };

  const retryPending = () => {
    if (!pendingUser || isStreaming || createMutation.isPending) return;
    const text = pendingUser;
    sendWithText(text);
  };

  const cancelPending = () => {
    // Abort an in-flight stream so the user regains control immediately.
    streamAbortRef.current?.abort();
    if (pendingUser) {
      setDraft(pendingUser);
    }
    setPendingUser(null);
    setSendError(null);
  };

  const messages: RenderedMessage[] = useMemo(() => {
    const raw = messagesQuery.data;
    const rawList: ChatMessage[] = Array.isArray(raw)
      ? raw
      : (raw && typeof raw === 'object' && 'items' in raw && Array.isArray((raw as { items: unknown }).items))
      ? (raw as { items: ChatMessage[] }).items
      : [];

    return rawList.map((m: ChatMessage) => ({
      id: m.id,
      role: m.role || 'assistant',
      content: m.content,
      created_at: m.created_at,
      tool_name: m.tool_name,
      citations: m.citations,
      safety_flag: m.safety_flag,
      meta: metaByMessageId[m.id],
    }));
  }, [messagesQuery.data, metaByMessageId]);

  const lastAssistantMessage = useMemo(() => {
    for (let i = messages.length - 1; i >= 0; i--) {
      if (messages[i].role === 'assistant') {
        return messages[i];
      }
    }
    return null;
  }, [messages]);

  const activeSuggestions = useMemo(
    () => generateContextualSuggestions(lastAssistantMessage, lang, primaryRole(roles) ?? 'PATIENT'),
    [lastAssistantMessage, lang, roles]
  );

  const hasAvailableHospital = Boolean(
    pickedHospitalId || sessionHospitals[0]?.id || publicHospitalsQuery.data?.items?.[0]?.id
  );
  const needsHospitalPick = isPatient && !hasAvailableHospital && !publicHospitalsQuery.isLoading;
  const hospitalOptions = sessionHospitals.length > 0 ? sessionHospitals : publicHospitalsQuery.data?.items ?? [];

  return (
    <div
      className={cn(
        // dvh keeps the composer usable above mobile browser chrome & keyboard
        'flex h-[calc(100dvh-13rem)] min-h-[26rem] overflow-hidden rounded-2xl border border-slate-200/80 bg-white shadow-card transition-colors dark:border-slate-800 dark:bg-slate-900 md:h-[calc(100vh-11rem)] md:min-h-[28rem]',
        className,
      )}
    >
      {/* Conversation sidebar */}
      <aside className="hidden w-64 shrink-0 flex-col border-e border-slate-200/80 bg-slate-50/70 dark:border-slate-800 dark:bg-slate-900/60 md:flex">
        <div className="border-b border-slate-200/80 p-3 dark:border-slate-800">
          <Button
            size="sm"
            className="w-full shadow-sm hover:shadow active:scale-[0.98] transition-all"
            onClick={() => {
              setActiveId(null);
              setDraft('');
              setPendingUser(null);
              setSendError(null);
            }}
          >
            <IconPlus size={15} /> {t('ai.newConversation')}
          </Button>
          {isPatient && sessionHospitals.length === 0 && (
            <div className="mt-2.5">
              <Select
                aria-label={t('ai.hospitalForAssistant')}
                value={pickedHospitalId}
                onChange={(e) => setPickedHospitalId(e.target.value)}
                className="h-8 text-xs"
                placeholder={t('ai.pickHospital')}
                hint={needsHospitalPick ? t('ai.hospitalRequired') : undefined}
              >
                {hospitalOptions.map((h) => (
                  <option key={h.id} value={h.id}>
                    {localizeHospital(h.name, t)}
                  </option>
                ))}
              </Select>
            </div>
          )}
        </div>
        <nav aria-label={t('ai.conversations')} className="flex-1 overflow-y-auto p-2">
          {conversationsQuery.isLoading ? (
            <div className="space-y-2 p-1">
              <Skeleton className="h-10 rounded-lg" />
              <Skeleton className="h-10 rounded-lg" />
              <Skeleton className="h-10 rounded-lg" />
            </div>
          ) : conversations.length === 0 ? (
            <p className="p-4 text-center text-xs text-slate-400 dark:text-slate-500">{t('ai.noConversationsYet')}</p>
          ) : (
            <ul className="space-y-1">
              {conversations.map((c) => (
                <li key={c.id} className="relative group">
                  <button
                    type="button"
                    onClick={() => {
                      setActiveId(c.id);
                      setPendingUser(null);
                      setSendError(null);
                    }}
                    className={cn(
                      'w-full rounded-xl px-3 py-2.5 pe-8 text-start transition-all',
                      activeId === c.id
                        ? 'bg-teal-500/15 font-semibold text-teal-900 shadow-sm dark:bg-teal-500/20 dark:text-teal-100'
                        : 'hover:bg-slate-200/50 dark:hover:bg-slate-800/50 text-slate-700 dark:text-slate-300',
                    )}
                  >
                    <span className="block truncate text-xs font-semibold" dir="auto">
                      {c.title || t('ai.conversationFallback')}
                    </span>
                    <span className="block mt-0.5 text-[10px] text-slate-400 dark:text-slate-500">
                      {relativeTime(c.last_message_at ?? c.created_at, lang)}
                    </span>
                  </button>
                  <button
                    type="button"
                    onClick={(e) => {
                      e.stopPropagation();
                      setConversationToDelete(c.id);
                    }}
                    title={lang === 'ar' ? 'حذف المحادثة' : 'Delete conversation'}
                    className="absolute end-1.5 top-1/2 -translate-y-1/2 p-1.5 rounded-lg text-slate-400 hover:text-rose-600 hover:bg-rose-50 dark:hover:bg-rose-950/40 opacity-70 group-hover:opacity-100 transition-all cursor-pointer"
                    aria-label={lang === 'ar' ? 'حذف المحادثة' : 'Delete conversation'}
                  >
                    <IconTrash size={13} />
                  </button>
                </li>
              ))}
            </ul>
          )}
        </nav>
        {conversations.length > 0 && (
          <div className="border-t border-slate-200/80 p-2 dark:border-slate-800">
            <button
              type="button"
              onClick={() => setDeleteAllOpen(true)}
              className="w-full flex items-center justify-center gap-1.5 rounded-xl py-1.5 text-xs font-medium text-rose-600 hover:bg-rose-50 dark:text-rose-400 dark:hover:bg-rose-950/30 transition-all cursor-pointer"
            >
              <IconTrash size={13} />
              <span>{lang === 'ar' ? 'مسح سجل المحادثات' : 'Clear chat history'}</span>
            </button>
          </div>
        )}
      </aside>

      {/* Chat area */}
      {/* Mobile conversation drawer overlay */}
      {mobileDrawerOpen && (
        <div className="fixed inset-0 z-50 md:hidden" role="dialog" aria-modal="true">
          <div
            className="absolute inset-0 bg-slate-950/70 backdrop-blur-sm"
            onClick={() => setMobileDrawerOpen(false)}
            aria-hidden="true"
          />
          <div className="absolute inset-y-0 start-0 w-72 bg-white dark:bg-slate-900 p-4 shadow-2xl flex flex-col border-e border-slate-200 dark:border-slate-800">
            <div className="flex items-center justify-between pb-3 border-b border-slate-100 dark:border-slate-800">
              <h3 className="text-sm font-bold text-slate-900 dark:text-slate-100">
                {t('ai.conversations')}
              </h3>
              <button
                type="button"
                onClick={() => setMobileDrawerOpen(false)}
                className="rounded-lg p-1.5 text-slate-400 hover:text-slate-700 dark:hover:text-slate-200"
              >
                <IconX size={18} />
              </button>
            </div>
            <div className="mt-3">
              <Button
                size="sm"
                className="w-full"
                onClick={() => {
                  setActiveId(null);
                  setDraft('');
                  setPendingUser(null);
                  setSendError(null);
                  setMobileDrawerOpen(false);
                }}
              >
                <IconPlus size={15} /> {t('ai.newConversation')}
              </Button>
            </div>
            <nav className="mt-3 flex-1 overflow-y-auto space-y-1">
              {conversations.length === 0 ? (
                <p className="p-4 text-center text-xs text-slate-400 dark:text-slate-500">{t('ai.noConversationsYet')}</p>
              ) : (
                conversations.map((c) => (
                  <div key={c.id} className="relative group flex items-center">
                    <button
                      type="button"
                      onClick={() => {
                        setActiveId(c.id);
                        setPendingUser(null);
                        setSendError(null);
                        setMobileDrawerOpen(false);
                      }}
                      className={cn(
                        'w-full rounded-xl px-3 py-2.5 pe-10 text-start transition-all',
                        activeId === c.id
                          ? 'bg-teal-500/15 font-semibold text-teal-700 dark:text-teal-300'
                          : 'text-slate-700 dark:text-slate-300 hover:bg-slate-100 dark:hover:bg-slate-800',
                      )}
                    >
                      <span className="block truncate text-xs font-semibold" dir="auto">
                        {c.title || t('ai.conversationFallback')}
                      </span>
                      <span className="block mt-0.5 text-[10px] text-slate-400">
                        {relativeTime(c.last_message_at ?? c.created_at, lang)}
                      </span>
                    </button>
                    <button
                      type="button"
                      onClick={(e) => {
                        e.stopPropagation();
                        setConversationToDelete(c.id);
                      }}
                      title={lang === 'ar' ? 'حذف المحادثة' : 'Delete conversation'}
                      className="absolute end-1.5 top-1/2 -translate-y-1/2 p-2 rounded-lg text-slate-400 hover:text-rose-600 hover:bg-rose-50 dark:hover:bg-rose-950/40 cursor-pointer"
                      aria-label={lang === 'ar' ? 'حذف المحادثة' : 'Delete conversation'}
                    >
                      <IconTrash size={15} />
                    </button>
                  </div>
                ))
              )}
            </nav>
            {conversations.length > 0 && (
              <div className="pt-3 mt-auto border-t border-slate-100 dark:border-slate-800">
                <button
                  type="button"
                  onClick={() => setDeleteAllOpen(true)}
                  className="w-full flex items-center justify-center gap-2 rounded-xl py-2 text-xs font-medium text-rose-600 hover:bg-rose-50 dark:text-rose-400 dark:hover:bg-rose-950/30 transition-colors cursor-pointer"
                >
                  <IconTrash size={14} />
                  <span>{lang === 'ar' ? 'مسح سجل المحادثات بالكامل' : 'Clear all chat history'}</span>
                </button>
              </div>
            )}
          </div>
        </div>
      )}

      {/* Chat area */}
      <div className="flex min-w-0 flex-1 flex-col">
        {/* Terminal Header */}
        <div className="flex items-center justify-between border-b border-slate-200/80 px-4 py-2.5 bg-slate-50/70 backdrop-blur-md dark:border-teal-500/10 dark:bg-slate-900/50">
          <div className="flex items-center gap-2.5">
            <span className="relative flex h-8 w-8 items-center justify-center rounded-xl bg-gradient-to-tr from-teal-500 to-cyan-400 text-slate-950 font-bold shadow-glow ring-1 ring-teal-300/40 shrink-0">
              <IconChat size={16} />
            </span>
            <div className="min-w-0">
              <div className="flex items-center gap-2">
                <span className="text-xs font-bold text-slate-900 dark:text-slate-100 truncate">
                  {roleAI.name[lang === 'ar' ? 'ar' : 'en']}
                </span>
                <span className="rounded-full bg-emerald-500/10 px-2 py-0.5 text-[10px] font-semibold text-emerald-600 dark:bg-emerald-500/15 dark:text-emerald-400 ring-1 ring-emerald-500/30 flex items-center gap-1.5 shrink-0">
                  <span className="beacon-dot text-emerald-500" />
                  <span>{roleAI.tag[lang === 'ar' ? 'ar' : 'en']}</span>
                </span>
              </div>
              <span className="text-[10px] text-slate-400 dark:text-slate-500 block truncate">
                {roleAI.sub[lang === 'ar' ? 'ar' : 'en']}
              </span>
            </div>
          </div>
          <div className="flex items-center gap-1.5">
            <button
              type="button"
              onClick={() => setMobileDrawerOpen(true)}
              className="md:hidden inline-flex items-center gap-1.5 rounded-full bg-teal-500/10 dark:bg-teal-500/20 text-teal-800 dark:text-teal-200 border border-teal-500/30 px-2.5 py-1 text-xs font-bold shadow-xs hover:bg-teal-500/20 active:scale-95 transition-all cursor-pointer"
              aria-label={lang === 'ar' ? 'سجل المحادثات' : 'Chat History'}
            >
              <IconChat size={13} className="text-teal-600 dark:text-teal-400 shrink-0" />
              <span>{lang === 'ar' ? 'السجل' : 'Chats'}</span>
              {conversations.length > 0 && (
                <span className="flex h-4 min-w-4 items-center justify-center rounded-full bg-teal-600 text-[9px] font-black text-white px-1 shrink-0">
                  {conversations.length}
                </span>
              )}
            </button>
            <Button
              size="sm"
              variant="ghost"
              className="text-xs text-slate-500 hover:text-slate-900 dark:text-slate-400 dark:hover:text-slate-100"
              onClick={() => {
                setActiveId(null);
                setDraft('');
                setPendingUser(null);
                setSendError(null);
              }}
            >
              <IconPlus size={14} className="me-1" />
              {t('ai.newConversation')}
            </Button>
          </div>
        </div>

        <div ref={scrollRef} className="flex-1 space-y-4 overflow-y-auto px-4 py-5 sm:px-6">
          {messagesQuery.isLoading && activeId && messages.length === 0 ? (
            <div className="space-y-4 py-2">
              <Skeleton className="h-12 w-2/3 rounded-2xl" />
              <Skeleton className="ml-auto h-10 w-1/3 rounded-2xl" />
              <Skeleton className="h-16 w-3/4 rounded-2xl" />
            </div>
          ) : messages.length === 0 && !pendingUser ? (
            <div className="flex h-full flex-col items-center justify-center text-center p-4 sm:p-6">
              <span className="mb-3 flex h-14 w-14 items-center justify-center rounded-2xl bg-teal-500/10 text-teal-600 shadow-sm ring-1 ring-teal-500/20 dark:bg-teal-500/15 dark:text-teal-400">
                <IconChat size={28} />
              </span>
              <p className="text-base font-bold text-slate-800 dark:text-slate-100">{t('ai.howCanIHelp')}</p>
              <p className="mt-1 max-w-sm text-xs leading-relaxed text-slate-500 dark:text-slate-400">
                {t('ai.emptyHint')}
              </p>

              {/* Interactive suggestion cards */}
              <div className="mt-6 grid w-full max-w-lg grid-cols-1 gap-2.5 sm:grid-cols-2">
                {activeSuggestions.map((s, idx) => (
                  <button
                    key={`${s.label}-${idx}`}
                    type="button"
                    onClick={() => sendWithText(s.text)}
                    className="group flex flex-col items-start gap-1 rounded-2xl border border-slate-200/90 bg-white/90 p-3.5 text-start shadow-xs transition-all duration-200 hover:-translate-y-0.5 hover:border-teal-500/50 hover:bg-gradient-to-br hover:from-teal-500/5 hover:to-primary-500/5 hover:shadow-md active:scale-[0.98] dark:border-slate-800 dark:bg-slate-900/80 dark:hover:border-teal-500/40 cursor-pointer"
                  >
                    <div className="flex w-full items-center justify-between">
                      <span className="flex h-8 w-8 items-center justify-center rounded-xl bg-slate-100 shadow-xs transition-colors group-hover:bg-teal-500/15 dark:bg-slate-800">
                        <RenderSuggestionIcon icon={s.icon} size={18} />
                      </span>
                      <span className="text-[11px] font-medium text-slate-400 opacity-0 transition-opacity group-hover:opacity-100 group-hover:text-teal-600 dark:text-slate-500 dark:group-hover:text-teal-400">
                        {lang === 'ar' ? 'إرسال ↗' : 'Send ↗'}
                      </span>
                    </div>
                    <p className="mt-1 text-xs font-semibold text-slate-800 dark:text-slate-200">
                      {s.label}
                    </p>
                    <p className="text-[11px] text-slate-500 line-clamp-2 leading-relaxed dark:text-slate-400">
                      {s.text}
                    </p>
                  </button>
                ))}
              </div>

              {needsHospitalPick && (
                <p className="mt-4 rounded-xl border border-amber-200 bg-amber-50 px-4 py-2 text-xs font-medium text-amber-800 dark:border-amber-800/60 dark:bg-amber-500/10 dark:text-amber-200">
                  {t('ai.pickHospitalFirst')}
                </p>
              )}
            </div>
          ) : (
            <>
              {messages.map((m, idx) =>
                m.role === 'user' ? (
                  <UserBubble key={m.id} text={m.content} time={m.created_at} />
                ) : (
                  <MessageBubble
                    key={m.id}
                    msg={m}
                    handlers={{ onAction: handleAction, busyActionId, resolutions }}
                    onSendPrompt={sendWithText}
                    isLast={idx === messages.length - 1 && !pendingUser && !isStreaming}
                    suggestions={idx === messages.length - 1 ? activeSuggestions : undefined}
                  />
                )
              )}

              {/* Pending message currently being processed or showing error */}
              {pendingUser !== null && (
                <UserBubble
                  text={pendingUser}
                  isPending={isStreaming}
                  isError={Boolean(sendError)}
                  onRetry={retryPending}
                  onCancel={cancelPending}
                />
              )}

              {/* Streaming answer: progressive tokens with a live cursor */}
              {isStreaming && streamingText && (
                <StreamingBubble text={streamingText} />
              )}

              {/* Thinking state: animated Pulse waveform + live tool activity */}
              {isStreaming && !streamingText && (
                <ThinkingIndicator onCancel={cancelPending} isAr={lang === 'ar'} activity={toolActivity} />
              )}
            </>
          )}
        </div>

        {/* Global error banner if send failed without pending user */}
        {sendError && pendingUser === null && (
          <div className="mx-4 mb-2 flex items-center justify-between rounded-xl border border-red-200 bg-red-50 px-3.5 py-2 text-xs text-red-800 dark:border-red-800/60 dark:bg-red-950/40 dark:text-red-200">
            <span className="flex items-center gap-1.5 font-medium">
              <IconAlertTriangle size={14} className="shrink-0" />
              {sendError}
            </span>
            <button
              type="button"
              onClick={() => setSendError(null)}
              className="text-red-600 hover:text-red-800 dark:text-red-400"
            >
              <IconX size={14} />
            </button>
          </div>
        )}

        {/* Dynamic Contextual Suggestion Chips */}
        {activeSuggestions.length > 0 && !isStreaming && (
          <div className="flex items-center gap-2 overflow-x-auto px-4 py-2 border-t border-slate-200/60 dark:border-slate-800/60 bg-slate-50/50 dark:bg-slate-900/40 transition-all duration-300">
            <span className="shrink-0 flex items-center gap-1.5 text-[10px] font-semibold uppercase tracking-wider text-slate-400 dark:text-slate-500 ps-1">
              <span className="beacon-dot text-teal-500 scale-75" />
              {lang === 'ar' ? 'ردود مقترحة:' : 'Suggestions:'}
            </span>
            {activeSuggestions.map((s, idx) => (
              <button
                key={`${s.label}-${idx}`}
                type="button"
                disabled={isStreaming || createMutation.isPending}
                onClick={() => {
                  sendWithText(s.text);
                }}
                className="shrink-0 cursor-pointer flex items-center gap-1.5 rounded-full border border-teal-500/25 bg-white/90 px-3 py-1.5 text-xs font-medium text-slate-700 shadow-xs transition-all hover:scale-105 hover:border-teal-500/50 hover:bg-teal-500/10 hover:text-teal-800 active:scale-95 disabled:opacity-50 disabled:pointer-events-none dark:border-teal-500/30 dark:bg-slate-800/90 dark:text-slate-300 dark:hover:bg-teal-500/20 dark:hover:text-teal-200 animate-fade-in"
              >
                <RenderSuggestionIcon icon={s.icon} size={13} />
                <span>{s.label}</span>
              </button>
            ))}
          </div>
        )}

        {/* Composer */}
        <form
          className="flex items-end gap-2.5 border-t border-slate-200/80 bg-white px-4 py-3.5 dark:border-slate-800 dark:bg-slate-900"
          onSubmit={(e) => {
            e.preventDefault();
            send();
          }}
        >
          <label htmlFor="assistant-input" className="sr-only">
            {t('ai.message')}
          </label>
          <textarea
            id="assistant-input"
            rows={1}
            dir="auto"
            value={draft}
            onChange={(e) => setDraft(e.target.value)}
            onKeyDown={(e) => {
              if (e.key === 'Enter' && !e.shiftKey) {
                e.preventDefault();
                send();
              }
            }}
            placeholder={roleAI.ph[lang === 'ar' ? 'ar' : 'en']}
            className="max-h-32 min-h-[2.6rem] w-full resize-y rounded-xl border border-slate-300 px-3.5 py-2.5 text-sm text-slate-900 placeholder:text-slate-400 focus:outline-none focus:ring-2 focus:ring-primary-500 focus:border-transparent dark:border-slate-700 dark:bg-slate-800/80 dark:text-slate-100 dark:placeholder:text-slate-500"
          />
          <Button
            type="submit"
            size="icon"
            aria-label={t('ai.sendMessage')}
            disabled={!draft.trim() || isStreaming || createMutation.isPending || needsHospitalPick}
            className="h-10 w-10 shrink-0 rounded-xl shadow-sm hover:shadow active:scale-95 transition-all"
          >
            <IconSend size={16} />
          </Button>
        </form>
      </div>

      {/* Desktop Right Context Panel (AI Guardrails, Hospital Scope & Fast Actions) */}
      <aside className="hidden xl:flex w-72 shrink-0 flex-col border-s border-slate-200/80 bg-slate-50/60 p-3.5 dark:border-slate-800 dark:bg-slate-900/50 overflow-y-auto space-y-4">
        {/* Active Scope Card */}
        <div className="rounded-2xl border border-slate-200/80 bg-white/90 p-3 shadow-xs dark:border-slate-800 dark:bg-slate-900/90">
          <div className="flex items-center gap-2 text-xs font-bold text-slate-900 dark:text-slate-100">
            <IconBuilding size={14} className="text-teal-500" />
            <span>{lang === 'ar' ? 'نطاق المستشفى النشط' : 'Active Hospital Scope'}</span>
          </div>
          <p className="mt-1 text-xs font-semibold text-teal-600 dark:text-teal-400">
            {hospitalOptions.find((h) => h.id === (pickedHospitalId || sessionHospitals[0]?.id))?.name || (lang === 'ar' ? 'مستشفى القاهرة العام' : 'Cairo General Hospital')}
          </p>
          <div className="mt-2 flex items-center justify-between text-[10px] text-slate-400 border-t border-slate-100 dark:border-slate-800 pt-1.5">
            <span>{lang === 'ar' ? 'الربط السحابي:' : 'Cloud Telemetry:'}</span>
            <span className="font-bold text-emerald-500 flex items-center gap-1">
              <span className="h-1.5 w-1.5 rounded-full bg-emerald-400 animate-pulse" />
              {lang === 'ar' ? 'متصل' : 'Active'}
            </span>
          </div>
        </div>

        {/* AI Safety Guardrails Card */}
        <div className="rounded-2xl border border-teal-500/25 bg-teal-500/5 p-3 text-xs dark:border-teal-500/30 dark:bg-teal-950/20">
          <div className="flex items-center gap-1.5 font-bold text-teal-700 dark:text-teal-300">
            <IconShield size={14} className="text-teal-500" />
            <span>{lang === 'ar' ? 'سياج الأمان السريري' : 'Clinical Safety Guardrails'}</span>
          </div>
          <ul className="mt-2 space-y-1.5 text-[11px] text-slate-600 dark:text-slate-300">
            <li className="flex items-center gap-1.5">
              <IconCheck size={12} className="text-emerald-500 shrink-0" />
              <span>{lang === 'ar' ? 'توجيه سريري وفرز للأقسام' : 'Triage & Department routing'}</span>
            </li>
            <li className="flex items-center gap-1.5">
              <IconCheck size={12} className="text-emerald-500 shrink-0" />
              <span>{lang === 'ar' ? 'استرجاع موثق للسياسات (RAG)' : 'Grounded Policy Retrieval (RAG)'}</span>
            </li>
            <li className="flex items-center gap-1.5">
              <IconCheck size={12} className="text-emerald-500 shrink-0" />
              <span>{lang === 'ar' ? 'لا يقدم تشخيصات قاطعة أو أدوية' : 'Zero speculative diagnoses'}</span>
            </li>
          </ul>
        </div>

        {/* Emergency Escalation Protocol Card */}
        <div className="rounded-2xl border border-rose-500/30 bg-rose-500/10 p-3 text-xs dark:border-rose-500/30 dark:bg-rose-950/30">
          <div className="flex items-center gap-1.5 font-bold text-rose-700 dark:text-rose-300">
            <IconAlertTriangle size={14} className="text-rose-500" />
            <span>{lang === 'ar' ? 'بروتوكول الطوارئ' : 'Emergency Protocol'}</span>
          </div>
          <p className="mt-1 text-[11px] text-slate-600 dark:text-slate-300 leading-relaxed">
            {lang === 'ar'
              ? 'في حال وجود ألم حاد ومفاجئ بالصدر أو ضيق تنفس شديد، اتصل بالإسعاف فوراً دون انتظار.'
              : 'For severe sudden chest pain or shortness of breath, call emergency ambulance immediately.'}
          </p>
          <a
            href="tel:123"
            className="mt-2 flex items-center justify-center gap-1.5 rounded-xl bg-rose-600 py-1.5 text-[11px] font-bold text-white shadow-sm hover:bg-rose-500 transition-all active:scale-95"
          >
            <IconPhone size={12} />
            <span>{lang === 'ar' ? 'اتصال بالطوارئ (123)' : 'Emergency Call (123)'}</span>
          </a>
        </div>

        {/* Quick Context Triggers */}
        <div className="rounded-2xl border border-slate-200/80 bg-white/90 p-3 text-xs shadow-xs dark:border-slate-800 dark:bg-slate-900/90">
          <p className="font-bold text-slate-700 dark:text-slate-300 mb-2">
            {lang === 'ar' ? 'استفسارات شائعة:' : 'Quick Prompts:'}
          </p>
          <div className="space-y-1.5">
            {[
              {
                textAr: 'أرغب في حجز موعد بعيادة القلب',
                textEn: 'I want to book a cardiology appointment',
              },
              {
                textAr: 'ما هي مواعيد الزيارة للمستشفى؟',
                textEn: 'What are the hospital visiting hours?',
              },
              {
                textAr: 'ما هي تحضيرات تحليل صورة الدم؟',
                textEn: 'What are the fasting rules for blood tests?',
              },
            ].map((qp, idx) => (
              <button
                key={idx}
                type="button"
                onClick={() => sendWithText(lang === 'ar' ? qp.textAr : qp.textEn)}
                className="w-full text-start rounded-xl border border-slate-100 dark:border-slate-800 bg-slate-50/60 dark:bg-slate-800/40 p-2 text-[11px] text-slate-700 dark:text-slate-300 hover:border-teal-500/40 hover:bg-teal-500/10 hover:text-teal-800 dark:hover:text-teal-200 transition-all cursor-pointer"
              >
                {lang === 'ar' ? qp.textAr : qp.textEn}
              </button>
            ))}
          </div>
        </div>
      </aside>

      <ConfirmDialog
        open={Boolean(conversationToDelete)}
        onClose={() => setConversationToDelete(null)}
        title={lang === 'ar' ? 'حذف المحادثة' : 'Delete Conversation'}
        message={lang === 'ar' ? 'هل أنت متأكد من رغبتك في حذف هذه المحادثة من سجلك نهائياً؟' : 'Are you sure you want to permanently delete this conversation?'}
        confirmLabel={lang === 'ar' ? 'حذف المحادثة' : 'Delete'}
        variant="danger"
        onConfirm={async () => {
          if (!conversationToDelete) return;
          await deleteConversationMutation.mutateAsync(conversationToDelete);
          setConversationToDelete(null);
        }}
      />

      <ConfirmDialog
        open={deleteAllOpen}
        onClose={() => setDeleteAllOpen(false)}
        title={lang === 'ar' ? 'مسح جميع المحادثات' : 'Clear All Conversations'}
        message={lang === 'ar' ? 'هل أنت متأكد من رغبتك في مسح سجل جميع المحادثات؟ لن تتمكن من استرجاعها.' : 'Are you sure you want to clear your entire chat history? This action cannot be undone.'}
        confirmLabel={lang === 'ar' ? 'مسح الكل' : 'Clear All'}
        variant="danger"
        onConfirm={async () => {
          await deleteAllConversationsMutation.mutateAsync();
          setDeleteAllOpen(false);
          setMobileDrawerOpen(false);
        }}
      />
    </div>
  );
}

function Dot({ delay }: { delay: string }) {
  return (
    <span
      className="h-1.5 w-1.5 animate-bounce rounded-full bg-teal-500 dark:bg-teal-400"
      style={{ animationDelay: delay }}
    />
  );
}

/** Localized "what is the assistant doing right now" labels for live tools. */
const TOOL_ACTIVITY: Record<string, { ar: string; en: string }> = {
  search_departments: { ar: 'أستعرض أقسام المستشفى…', en: 'Browsing hospital departments…' },
  search_doctors: { ar: 'أبحث عن الأطباء المتاحين…', en: 'Searching available doctors…' },
  get_available_slots: { ar: 'أتحقق من المواعيد المتاحة…', en: 'Checking available slots…' },
  get_patient_appointments: { ar: 'أراجع مواعيدك…', en: 'Reviewing your appointments…' },
  get_hospital_policies: { ar: 'أبحث في سياسات المستشفى…', en: 'Searching hospital policies…' },
  get_hospital_information: { ar: 'أجمع معلومات المستشفى…', en: 'Gathering hospital information…' },
  get_queue_status: { ar: 'أتحقق من حالة الطابور…', en: 'Checking the queue status…' },
  create_booking_request: { ar: 'أحضّر طلب الحجز…', en: 'Preparing your booking…' },
  cancel_appointment: { ar: 'أحضّر طلب الإلغاء…', en: 'Preparing the cancellation…' },
  cancel_all_appointments: { ar: 'أحضّر إلغاء كل المواعيد…', en: 'Preparing to cancel all appointments…' },
  reschedule_appointment: { ar: 'أحضّر تعديل الموعد…', en: 'Preparing the reschedule…' },
  check_in_appointment: { ar: 'أحضّر تسجيل الحضور…', en: 'Preparing check-in…' },
};

/** The animated "Pulse" waveform — the AI thinking signature of PulseOps. */
function PulseWave() {
  return (
    <span className="flex h-4 items-end gap-[3px]" aria-hidden="true">
      {[0, 1, 2, 3].map((i) => (
        <span
          key={i}
          className="w-[3px] rounded-full bg-teal-500 animate-wave-bar motion-reduce:animate-none"
          style={{ height: '100%', animationDelay: `${i * 140}ms` }}
        />
      ))}
    </span>
  );
}

function ThinkingIndicator({ onCancel, isAr, activity }: { onCancel: () => void; isAr: boolean; activity?: string | null }) {
  const [seconds, setSeconds] = useState(0);

  useEffect(() => {
    const timer = setInterval(() => setSeconds((s) => s + 1), 1000);
    return () => clearInterval(timer);
  }, []);

  const activityLabel = activity ? TOOL_ACTIVITY[activity] : undefined;
  const getStatusText = () => {
    if (activityLabel) return isAr ? activityLabel.ar : activityLabel.en;
    if (seconds < 4) {
      return isAr ? 'المساعد يفكر…' : 'PulseOps AI is thinking…';
    }
    return isAr
      ? `ما زلت أعمل على طلبك (${seconds} ثانية)…`
      : `Still working on it (${seconds}s)…`;
  };

  return (
    <div className="flex items-center justify-between rounded-2xl border border-teal-500/30 bg-teal-500/10 p-3 ps-4 text-xs text-slate-800 dark:text-slate-200 animate-fade-in shadow-xs backdrop-blur-md">
      <div className="flex items-center gap-2.5">
        <PulseWave />
        <span className="font-semibold text-teal-800 dark:text-teal-200">
          {getStatusText()}
        </span>
      </div>
      <button
        type="button"
        onClick={onCancel}
        className="rounded-lg border border-slate-200 dark:border-white/10 px-2.5 py-1 text-[11px] font-bold text-slate-500 hover:bg-slate-100 dark:hover:bg-white/5 dark:text-slate-400 transition-all active:scale-95 cursor-pointer"
      >
        {isAr ? 'إلغاء' : 'Cancel'}
      </button>
    </div>
  );
}

/** Progressive assistant answer with a blinking cursor while tokens arrive. */
function StreamingBubble({ text }: { text: string }) {
  return (
    <div className="flex gap-2.5 animate-fade-in">
      <span className="mt-1 flex h-8 w-8 shrink-0 items-center justify-center rounded-2xl bg-gradient-to-tr from-teal-500 to-cyan-500 text-white shadow-glow">
        <IconChat size={15} />
      </span>
      <div className="min-w-0 max-w-[85%]">
        <div
          className="relative rounded-2xl rounded-tl-sm border border-slate-200/80 bg-white/95 p-4 text-sm text-slate-800 shadow-sm dark:border-slate-800 dark:bg-[#0d1627]/95 dark:text-slate-100"
          dir="auto"
        >
          <p className="whitespace-pre-wrap leading-relaxed">
            {text}
            <span className="ms-0.5 inline-block h-4 w-[2px] translate-y-[3px] animate-pulse bg-teal-500" aria-hidden="true" />
          </p>
        </div>
      </div>
    </div>
  );
}

function UserBubble({
  text,
  time,
  isPending,
  isError,
  onRetry,
  onCancel,
}: {
  text: string;
  time?: string;
  isPending?: boolean;
  isError?: boolean;
  onRetry?: () => void;
  onCancel?: () => void;
}) {
  const { lang } = useLang();
  const t = useT();

  return (
    <div className="flex flex-col items-end gap-1">
      <div
        className={cn(
          'max-w-[85%] rounded-2xl rounded-br-sm px-4 py-2.5 text-sm shadow-sm transition-all',
          isError
            ? 'border border-red-300 bg-red-50 text-red-900 dark:border-red-800/80 dark:bg-red-950/40 dark:text-red-200'
            : 'bg-primary-600 text-white dark:bg-primary-600',
          isPending && 'opacity-85',
        )}
        dir="auto"
      >
        <p className="whitespace-pre-wrap leading-relaxed">{text}</p>
      </div>
      <div className="flex items-center gap-2 px-1 text-[11px] text-slate-400 dark:text-slate-500">
        {time && <span>{formatDateTime(time, lang)}</span>}
        {isPending && <span className="italic">{t('ai.sending') || 'Sending...'}</span>}
        {isError && (
          <span className="flex items-center gap-1.5 font-medium text-red-500 dark:text-red-400">
            <IconAlertTriangle size={12} />
            <span>{t('ai.failedToSend') || 'Failed to send'}</span>
            {onRetry && (
              <button
                type="button"
                onClick={onRetry}
                className="ms-1 font-semibold underline hover:text-red-700 dark:hover:text-red-300"
              >
                {t('common.retry') || 'Retry'}
              </button>
            )}
            {onCancel && (
              <button
                type="button"
                onClick={onCancel}
                className="ms-1 underline text-slate-500 hover:text-slate-700 dark:hover:text-slate-300"
              >
                {t('common.cancel') || 'Cancel'}
              </button>
            )}
          </span>
        )}
      </div>
    </div>
  );
}

function MessageBubble({
  msg,
  handlers,
  onSendPrompt,
  isLast,
  suggestions,
}: {
  msg: RenderedMessage;
  handlers: ActionHandlers;
  onSendPrompt?: (text: string) => void;
  isLast?: boolean;
  suggestions?: DynamicSuggestion[];
}) {
  const t = useT();
  const { lang } = useLang();
  const [copied, setCopied] = useState(false);
  const meta = msg.meta;
  const citations = meta?.citations ?? msg.citations;
  const toolName = msg.tool_name;

  return (
    <div className="flex gap-2.5">
      <span className="mt-1 flex h-8 w-8 shrink-0 items-center justify-center rounded-2xl bg-gradient-to-tr from-teal-500 to-cyan-500 text-white shadow-glow">
        <IconChat size={15} />
      </span>
      <div className="min-w-0 max-w-[85%] space-y-2">
        <div
          className="group relative rounded-2xl rounded-tl-sm border border-slate-200/80 bg-white/95 p-4 text-sm text-slate-800 shadow-sm dark:border-slate-800 dark:bg-[#0d1627]/95 dark:text-slate-100"
          dir="auto"
        >
          <div className="mb-2 flex items-center justify-between border-b border-slate-100 pb-1.5 dark:border-slate-800/80">
            <div className="flex items-center gap-1.5">
              <span className="beacon-dot text-emerald-500 scale-75" />
              <span className="text-[10px] font-bold uppercase tracking-wider text-teal-600 dark:text-teal-400">
                PulseOps AI Care
              </span>
            </div>
            <button
              type="button"
              onClick={() => {
                void navigator.clipboard.writeText(msg.content);
                setCopied(true);
                setTimeout(() => setCopied(false), 2000);
              }}
              className="flex items-center gap-1 rounded-md px-1.5 py-0.5 text-[10px] font-medium text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-800 dark:text-slate-500 hover:text-slate-700 dark:hover:text-slate-300 transition-colors cursor-pointer"
              title={lang === 'ar' ? 'نسخ الرسالة' : 'Copy message'}
            >
              {copied ? (
                <>
                  <IconCheck size={11} className="text-emerald-500" />
                  <span className="text-emerald-500">{lang === 'ar' ? 'تم النسخ' : 'Copied'}</span>
                </>
              ) : (
                <>
                  <IconClipboard size={11} />
                  <span>{lang === 'ar' ? 'نسخ' : 'Copy'}</span>
                </>
              )}
            </button>
          </div>
          <p className="whitespace-pre-wrap leading-relaxed">{msg.content}</p>
        </div>

        {meta?.emergency && (
          <div
            role="alert"
            className="rounded-2xl border border-rose-500/40 bg-rose-500/10 dark:bg-rose-950/40 p-4 text-slate-900 dark:text-rose-100 backdrop-blur-md shadow-sm"
          >
            <div className="flex items-center justify-between border-b border-rose-500/20 pb-2">
              <span className="flex items-center gap-2 text-xs font-bold uppercase tracking-wider text-rose-600 dark:text-rose-400">
                <IconAlertTriangle size={15} />
                {lang === 'ar' ? 'تنبيه سريري: قد تتطلب الحالة تدخلاً عاجلاً' : 'Urgent Medical Attention May Be Needed'}
              </span>
              <span className="rounded-full bg-rose-500/20 px-2 py-0.5 text-[10px] font-bold text-rose-600 dark:text-rose-300">
                {lang === 'ar' ? 'أولوية قصوى' : 'High Priority'}
              </span>
            </div>
            <p className="mt-2 text-xs leading-relaxed font-medium" dir="auto">
              {meta.emergency.guidance}
            </p>
            <div className="mt-3 flex flex-wrap items-center gap-2 text-xs">
              {meta.emergency.emergency_phone && (
                <a
                  href={`tel:${meta.emergency.emergency_phone}`}
                  className="inline-flex items-center gap-1.5 rounded-xl bg-rose-600 px-3 py-1.5 font-bold text-white shadow-sm hover:bg-rose-500 active:scale-95 transition-all text-xs"
                >
                  <IconPhone size={13} />
                  <span>{meta.emergency.emergency_phone} ({lang === 'ar' ? 'اتصال فوري' : 'Call ER'})</span>
                </a>
              )}
              {meta.emergency.emergency_department && (
                <span className="rounded-xl border border-rose-500/30 bg-white/60 dark:bg-slate-900/60 px-3 py-1.5 text-xs text-rose-800 dark:text-rose-200">
                  {t('ai.emergencyDepartment', { name: meta.emergency.emergency_department })}
                </span>
              )}
            </div>
          </div>
        )}

        {meta?.degraded === true && (
          <div className="rounded-xl border border-amber-200 bg-amber-50 px-3.5 py-2.5 text-xs text-amber-800 dark:border-amber-800/60 dark:bg-amber-500/10 dark:text-amber-200">
            <p className="flex items-center gap-1.5 font-semibold">
              <IconAlertTriangle size={13} /> {t('ai.degradedTitle')}
            </p>
            <p className="mt-0.5" dir="auto">{t('ai.degradedBody')}</p>
          </div>
        )}

        {meta?.tool_calls && meta.tool_calls.length > 0 ? (
          <div className="flex flex-wrap gap-1.5">
            {meta.tool_calls.map((tc, i) => (
              <Badge key={`${tc.tool_name}-${i}`} variant="sky" className="font-mono text-[10px]">
                {safeEnumT(t, 'ai.tool', tc.tool_name)} · {tc.status}
              </Badge>
            ))}
          </div>
        ) : toolName ? (
          <div className="flex flex-wrap gap-1.5">
            <Badge variant="sky" className="font-mono text-[10px]">
              {safeEnumT(t, 'ai.tool', toolName)}
            </Badge>
          </div>
        ) : null}

        {citations && citations.length > 0 && (
          <div className="rounded-xl border border-slate-200 bg-white px-3.5 py-2.5 dark:border-slate-800 dark:bg-slate-900 shadow-sm">
            <p className="text-[10px] font-semibold uppercase tracking-wide text-slate-400 dark:text-slate-500">{t('ai.sources')}</p>
            <ul className="mt-1.5 space-y-1">
              {citations.map((c: Citation, i) => (
                <li key={`${c.document_id}-${i}`} className="flex items-center gap-2 text-xs text-slate-600 dark:text-slate-400">
                  <IconFileText size={13} className="shrink-0 text-slate-400 dark:text-slate-500" />
                  <span className="truncate font-medium">{c.filename}</span>
                  <span className="shrink-0 rounded bg-slate-100 px-1.5 py-0.5 text-[10px] text-slate-500 dark:bg-slate-800 dark:text-slate-400">
                    {t('ai.pageLabel', { page: c.page_number })}
                  </span>
                </li>
              ))}
            </ul>
          </div>
        )}

        {meta?.pending_action && (
          <PendingActionCard action={meta.pending_action} handlers={handlers} />
        )}

        {isLast && onSendPrompt && suggestions && suggestions.length > 0 && (
          <div className="pt-2 flex flex-wrap gap-1.5 animate-fade-in">
            {suggestions.map((s, idx) => (
              <button
                key={`${s.label}-${idx}`}
                type="button"
                onClick={() => onSendPrompt(s.text)}
                className="cursor-pointer inline-flex items-center gap-1.5 rounded-full border border-teal-500/30 bg-white/95 px-3 py-1.5 text-xs font-medium text-slate-800 shadow-xs hover:border-teal-500/60 hover:bg-teal-500/15 hover:text-teal-900 active:scale-95 transition-all dark:border-teal-500/40 dark:bg-slate-800/90 dark:text-slate-200 dark:hover:bg-teal-500/25 dark:hover:text-teal-100"
              >
                <RenderSuggestionIcon icon={s.icon} size={13} />
                <span>{s.label}</span>
              </button>
            ))}
          </div>
        )}

        <p className="text-[10px] text-slate-400 dark:text-slate-500">{formatDateTime(msg.created_at, lang)}</p>
      </div>
    </div>
  );
}

const ACTION_LABELS: Record<string, string> = {
  BOOK: 'ai.actionBook',
  CANCEL: 'ai.actionCancel',
  CANCEL_ALL: 'ai.actionCancelAll',
  RESCHEDULE: 'ai.actionReschedule',
  CHECK_IN: 'ai.actionCheckIn',
};

const ACTION_CONFIRM_LABELS: Record<string, string> = {
  BOOK: 'ai.confirmBook',
  CANCEL: 'ai.confirmCancel',
  CANCEL_ALL: 'ai.confirmCancelAll',
  RESCHEDULE: 'ai.confirmReschedule',
  CHECK_IN: 'ai.confirmCheckIn',
};

function PendingActionCard({ action, handlers }: { action: PendingAction; handlers: ActionHandlers }) {
  const t = useT();
  const { lang } = useLang();
  const resolution = handlers.resolutions[action.action_id];
  const busy = handlers.busyActionId === action.action_id;
  const isAr = lang === 'ar';

  if (resolution) {
    return (
      <div
        className={cn(
          'rounded-2xl border p-3.5 text-xs shadow-xs space-y-1.5 transition-all animate-fade-in',
          resolution === 'confirmed'
            ? 'border-emerald-500/30 bg-emerald-50/90 dark:bg-emerald-950/40 text-emerald-800 dark:text-emerald-200'
            : 'border-slate-200 bg-slate-50 text-slate-500 dark:border-slate-800 dark:bg-slate-900/60 dark:text-slate-400',
        )}
      >
        <div className="flex items-center gap-2 font-bold">
          <span className={cn(
            'flex h-5 w-5 items-center justify-center rounded-full text-[11px]',
            resolution === 'confirmed' ? 'bg-emerald-500 text-white' : 'bg-slate-300 dark:bg-slate-700 text-slate-600 dark:text-slate-300'
          )}>
            {resolution === 'confirmed' ? '✓' : '✕'}
          </span>
          <span>
            {resolution === 'confirmed'
              ? (action.action === 'CANCEL_ALL'
                  ? (isAr ? 'تم إلغاء جميع المواعيد بنجاح!' : 'All appointments cancelled successfully!')
                  : action.action === 'CANCEL'
                  ? (isAr ? 'تم إلغاء الموعد بنجاح!' : 'Appointment cancelled successfully!')
                  : (isAr ? 'تم تأكيد حجز الموعد بنجاح!' : 'Appointment confirmed successfully!'))
              : (isAr ? 'تم إلغاء المقترح' : 'Suggestion discarded')}
          </span>
        </div>
        {resolution === 'confirmed' && (
          <p className="text-[11px] text-emerald-600 dark:text-emerald-400 ps-7">
            {action.action === 'CANCEL_ALL'
              ? (isAr ? 'تم تحديث جدول مواعيدك وإلغاء كافة المواعيد بنجاح.' : 'Your appointment schedule has been updated.')
              : action.action === 'CANCEL'
              ? (isAr ? 'تم إلغاء الموعد بنجاح.' : 'The appointment has been cancelled.')
              : (isAr
                  ? 'موعدك مسجل في النظام الآن ويمكنك إضافته للتقويم ومتابعته من صفحة مواعيدي.'
                  : 'Your appointment is booked. You can view it and export to calendar in My Appointments.')}
          </p>
        )}
      </div>
    );
  }

  const s = action.summary;

  // Custom rich card for bulk cancellation
  if (action.action === 'CANCEL_ALL') {
    return (
      <div className="overflow-hidden rounded-2xl border border-rose-500/40 bg-gradient-to-br from-rose-500/10 via-red-500/5 to-amber-500/10 p-4 shadow-md backdrop-blur-md dark:border-rose-400/30 dark:bg-slate-900/90 space-y-3 animate-slide-up">
        <div className="flex items-center justify-between">
          <span className="inline-flex items-center gap-1.5 rounded-full bg-rose-500/20 px-2.5 py-0.5 text-[10px] font-bold text-rose-700 dark:text-rose-300 border border-rose-500/30">
            <IconAlertTriangle size={11} className="text-rose-500" />
            <span>{isAr ? 'إلغاء جماعي للمواعيد' : 'Bulk Appointments Cancellation'}</span>
          </span>
          <span className="text-[10px] text-slate-400 font-mono">
            {action.expires_at ? formatDateTime(action.expires_at, lang) : ''}
          </span>
        </div>
        <div>
          <h4 className="text-sm font-black text-slate-900 dark:text-white">
            {s.description || (isAr ? `إلغاء جميع المواعيد المحجوزة (${s.count ?? ''} موعد)` : `Cancel all booked appointments (${s.count ?? ''})`)}
          </h4>
          {s.reason && (
            <p className="mt-1 text-xs text-slate-600 dark:text-slate-300">
              <span className="font-semibold text-slate-500 dark:text-slate-400">{isAr ? 'السبب:' : 'Reason:'}</span> {s.reason}
            </p>
          )}
          <p className="mt-1 text-[11px] text-rose-600 dark:text-rose-400 font-medium">
            {isAr
              ? 'تحذير: سيتم إلغاء كافة مواعيدك القادمة دفعة واحدة ولا يمكن التراجع عن هذا الإجراء.'
              : 'Warning: All your upcoming appointments will be cancelled at once. This action cannot be undone.'}
          </p>
        </div>
        <div className="flex items-center gap-2 pt-1 border-t border-slate-200/60 dark:border-white/10">
          <Button
            size="sm"
            onClick={() => void handlers.onAction(action, 'confirm')}
            loading={busy}
            disabled={busy}
            className="flex-1 rounded-xl bg-rose-600 text-white font-black hover:bg-rose-500 shadow-sm active:scale-95 transition-all text-xs py-2"
          >
            <IconTrash size={13} className="me-1" />
            {isAr ? 'تأكيد إلغاء جميع المواعيد' : 'Confirm Cancel All'}
          </Button>
          <Button
            size="sm"
            variant="secondary"
            onClick={() => void handlers.onAction(action, 'cancel')}
            disabled={busy}
            className="rounded-xl text-xs active:scale-95 transition-all py-2"
          >
            {isAr ? 'تراجع' : 'Discard'}
          </Button>
        </div>
      </div>
    );
  }

  // Custom rich card for appointment booking
  if (action.action === 'BOOK') {
    return (
      <div className="overflow-hidden rounded-2xl border border-teal-500/40 bg-gradient-to-br from-teal-500/10 via-cyan-500/5 to-primary-600/10 p-4 shadow-md backdrop-blur-md dark:border-teal-400/30 dark:bg-slate-900/90 space-y-3.5 animate-slide-up">
        {/* Header Pill */}
        <div className="flex items-center justify-between">
          <span className="inline-flex items-center gap-1.5 rounded-full bg-teal-500/20 px-2.5 py-0.5 text-[10px] font-bold text-teal-700 dark:text-teal-300 border border-teal-500/30">
            <IconSparkles size={11} className="text-teal-500" />
            <span>{isAr ? 'حجز موعد مقترح من المساعد الطبي' : 'AI Suggested Booking'}</span>
          </span>
          <span className="text-[10px] text-slate-400 font-mono">
            {action.expires_at ? formatDateTime(action.expires_at, lang) : ''}
          </span>
        </div>

        {/* Doctor and appointment details */}
        <div className="flex items-center gap-3">
          <img
            src={getDoctorAvatar(s.doctor_name)}
            alt={s.doctor_name || 'Doctor'}
            className="h-12 w-12 rounded-xl object-cover ring-2 ring-teal-500/30 shrink-0"
          />
          <div className="min-w-0 flex-1">
            <h4 className="text-sm font-black text-slate-900 dark:text-white truncate">
              {s.doctor_name ? localizeDoctorName(s.doctor_name, lang) : (isAr ? 'طبيب متخصص' : 'Specialist Doctor')}
            </h4>
            <p className="text-xs font-semibold text-teal-600 dark:text-teal-400 truncate mt-0.5">
              {s.department_name ? localizeDepartment(s.department_name, t) : (isAr ? 'العيادة التخصصية' : 'Clinic')}
            </p>
          </div>
        </div>

        {/* Date and Time badge */}
        <div className="flex flex-wrap items-center gap-2 text-xs font-medium text-slate-700 dark:text-slate-200">
          {s.date && (
            <span className="inline-flex items-center gap-1.5 rounded-xl bg-white dark:bg-slate-800/80 px-2.5 py-1.5 border border-slate-200/80 dark:border-white/10 shadow-xs">
              <IconCalendar size={13} className="text-teal-500" />
              <span>{formatDate(s.date, lang)}</span>
            </span>
          )}
          {s.start_time && (
            <span className="inline-flex items-center gap-1.5 rounded-xl bg-white dark:bg-slate-800/80 px-2.5 py-1.5 border border-slate-200/80 dark:border-white/10 shadow-xs font-mono font-bold text-teal-600 dark:text-teal-300">
              <IconClock size={13} className="text-cyan-500" />
              <span>{formatTime(s.start_time, lang)}</span>
            </span>
          )}
        </div>

        {/* Direct Action Buttons */}
        <div className="flex items-center gap-2 pt-1 border-t border-slate-200/60 dark:border-white/10">
          <Button
            size="sm"
            onClick={() => void handlers.onAction(action, 'confirm')}
            loading={busy}
            disabled={busy}
            className="flex-1 rounded-xl bg-teal-500 text-slate-950 font-black hover:bg-teal-400 shadow-glow active:scale-95 transition-all text-xs py-2"
          >
            ✓ {isAr ? 'تأكيد الحجز بنقرة واحدة' : 'Confirm Booking'}
          </Button>
          <Button
            size="sm"
            variant="secondary"
            onClick={() => void handlers.onAction(action, 'cancel')}
            disabled={busy}
            className="rounded-xl text-xs active:scale-95 transition-all py-2"
          >
            {isAr ? 'إلغاء' : 'Cancel'}
          </Button>
        </div>
      </div>
    );
  }

  const details = [
    s.doctor_name ? localizeDoctorName(s.doctor_name, lang) : '',
    s.department_name ? localizeDepartment(s.department_name, t) : '',
    s.date ? formatDate(s.date, lang) : '',
    s.start_time ? formatTime(s.start_time, lang) : '',
  ].filter((v): v is string => Boolean(v));

  return (
    <div className="rounded-xl border border-primary-300/80 bg-primary-50/80 p-4 shadow-sm dark:border-primary-500/30 dark:bg-primary-500/10">
      <p className="text-xs font-semibold uppercase tracking-wide text-primary-800 dark:text-primary-300">
        {t(ACTION_CONFIRM_LABELS[action.action] ?? 'ai.confirmGeneric')}
      </p>
      <p className="mt-1 text-sm font-semibold text-slate-800 dark:text-slate-200" dir="auto">
        {t(ACTION_LABELS[action.action] ?? 'ai.actionDefault')}
      </p>
      {details.length > 0 && (
        <p className="mt-1 text-xs text-slate-600 dark:text-slate-400" dir="auto">
          {details.join(' · ')}
        </p>
      )}
      <p className="mt-1 text-[11px] text-slate-500 dark:text-slate-400">
        {t('ai.nothingChanges', { expires: action.expires_at ? formatDateTime(action.expires_at, lang) : t('ai.expiresSoon') })}
      </p>
      <div className="mt-3.5 flex gap-2">
        <Button
          size="sm"
          onClick={() => void handlers.onAction(action, 'confirm')}
          loading={busy}
          disabled={busy}
          className="shadow-sm active:scale-95 transition-all"
        >
          {t('common.confirm')}
        </Button>
        <Button
          size="sm"
          variant="secondary"
          onClick={() => void handlers.onAction(action, 'cancel')}
          disabled={busy}
          className="active:scale-95 transition-all"
        >
          {t('common.cancel')}
        </Button>
      </div>
    </div>
  );
}
