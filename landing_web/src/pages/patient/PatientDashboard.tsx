import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useEffect, useMemo, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { appointmentsApi } from '@/api/appointments';
import { queuesApi } from '@/api/queues';
import { patientsApi } from '@/api/patients';
import { useAuth } from '@/auth/AuthContext';
import { Button } from '@/components/ui/Button';
import { Code128Barcode } from '@/components/PatientBarcode';
import { Dialog } from '@/components/ui/Dialog';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import { useToast } from '@/components/ui/Toast';
import { useT, useLang } from '@/i18n';
import { formatDate, localizeDepartment, localizeDoctorFullName } from '@/i18n/helpers';
import { cn, formatTime, todayStr } from '@/lib/utils';
import { getFriendlyErrorMessage } from '@/lib/apiErrors';
import type { QueueEntry } from '@/types/api';
import { AssistantChat } from '@/features/ai/AssistantChat';
import {
  IconActivity,
  IconArrowRight,
  IconBarcode,
  IconCalendar,
  IconCalendarPlus,
  IconChat,
  IconCheck,
  IconClock,
  IconFileText,
  IconHeart,
  IconHeartPulse,
  IconMaximize2,
  IconPlus,
  IconShield,
  IconSparkles,
  IconStar,
  IconStethoscope,
  IconTrash,
  IconUser,
  IconUsers,
} from '@/components/ui/icons';

const POPULAR_SPECIALTIES = [
  {
    id: 'cardiology',
    nameAr: 'أمراض القلب',
    nameEn: 'Cardiology',
    doctorsAr: '12 طبيب',
    doctorsEn: '12 Doctors',
    icon: IconHeart,
    iconColor: 'text-rose-500',
    circleBg: 'bg-rose-500/10 border-rose-500/25',
  },
  {
    id: 'internal',
    nameAr: 'الباطنة العامة',
    nameEn: 'Internal Medicine',
    doctorsAr: '18 طبيب',
    doctorsEn: '18 Doctors',
    icon: IconStethoscope,
    iconColor: 'text-sky-500',
    circleBg: 'bg-sky-500/10 border-sky-500/25',
  },
  {
    id: 'orthopedics',
    nameAr: 'العظام',
    nameEn: 'Orthopedics',
    doctorsAr: '10 أطباء',
    doctorsEn: '10 Doctors',
    icon: IconActivity,
    iconColor: 'text-indigo-500',
    circleBg: 'bg-indigo-500/10 border-indigo-500/25',
  },
  {
    id: 'pediatrics',
    nameAr: 'الأطفال',
    nameEn: 'Pediatrics',
    doctorsAr: '14 طبيب',
    doctorsEn: '14 Doctors',
    icon: IconUser,
    iconColor: 'text-amber-500',
    circleBg: 'bg-amber-500/10 border-amber-500/25',
  },
  {
    id: 'dermatology',
    nameAr: 'الجلدية',
    nameEn: 'Dermatology',
    doctorsAr: '8 أطباء',
    doctorsEn: '8 Doctors',
    icon: IconSparkles,
    iconColor: 'text-pink-500',
    circleBg: 'bg-pink-500/10 border-pink-500/25',
  },
  {
    id: 'gynecology',
    nameAr: 'النساء والتوليد',
    nameEn: 'Obstetrics & Gyn',
    doctorsAr: '11 طبيب',
    doctorsEn: '11 Doctors',
    icon: IconHeartPulse,
    iconColor: 'text-fuchsia-500',
    circleBg: 'bg-fuchsia-500/10 border-fuchsia-500/25',
  },
];

const UPCOMING_DOCTORS_PREVIEW = [
  {
    id: 'dr-ahmed',
    nameAr: 'د. أحمد حسن',
    nameEn: 'Dr. Ahmed Hassan',
    titleAr: 'أمراض القلب',
    titleEn: 'Cardiology',
    rating: '4.8',
    avatar: '/images/doctors/dr-ahmed.jpg',
    slots: ['5:30 م', '6:00 م', '6:30 م'],
  },
  {
    id: 'dr-sarah',
    nameAr: 'د. سارة علي',
    nameEn: 'Dr. Sarah Ali',
    titleAr: 'الباطنة العامة',
    titleEn: 'Internal Medicine',
    rating: '4.9',
    avatar: '/images/doctors/dr-sarah.jpg',
    slots: ['10:00 ص', '10:30 ص', '11:00 ص'],
  },
  {
    id: 'dr-khaled',
    nameAr: 'د. خالد محمود',
    nameEn: 'Dr. Khaled Mahmoud',
    titleAr: 'العظام',
    titleEn: 'Orthopedics',
    rating: '4.7',
    avatar: '/images/doctors/dr-khaled.jpg',
    slots: ['12:00 م', '12:30 م', '1:00 م'],
  },
];

function LiveCompactCountdown({
  targetDate,
  targetTime,
  isAr,
}: {
  targetDate: string;
  targetTime: string;
  isAr: boolean;
}) {
  const calculateRemaining = () => {
    try {
      const t = targetTime.length === 5 ? `${targetTime}:00` : targetTime;
      const target = new Date(`${targetDate}T${t}`);
      const diffMs = target.getTime() - Date.now();
      if (diffMs <= 0 || isNaN(diffMs)) {
        return '00:00:00';
      }
      const totalSec = Math.floor(diffMs / 1000);
      const hours = Math.floor(totalSec / 3600);
      const minutes = Math.floor((totalSec % 3600) / 60);
      const seconds = totalSec % 60;
      return `${String(hours).padStart(2, '0')}:${String(minutes).padStart(2, '0')}:${String(seconds).padStart(2, '0')}`;
    } catch {
      return '00:00:00';
    }
  };

  const [timeStr, setTimeStr] = useState(calculateRemaining);

  useEffect(() => {
    const timer = setInterval(() => {
      setTimeStr(calculateRemaining());
    }, 1000);
    return () => clearInterval(timer);
  }, [targetDate, targetTime]);

  return (
    <div className="inline-flex items-center gap-1.5 rounded-full bg-teal-50 dark:bg-teal-500/20 border border-teal-200 dark:border-teal-500/40 px-3 py-1 text-xs font-mono font-bold text-teal-700 dark:text-teal-300 shadow-xs">
      <IconClock size={12} className="text-teal-600 dark:text-teal-400" />
      <span>{timeStr}</span>
    </div>
  );
}

export default function PatientDashboard() {
  const { user } = useAuth();
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const navigate = useNavigate();
  const toast = useToast();
  const queryClient = useQueryClient();

  const [currentSlide, setCurrentSlide] = useState(0);
  const [barcodeModalOpen, setBarcodeModalOpen] = useState(false);
  const [cancelConfirmOpen, setCancelConfirmOpen] = useState(false);
  const [aiModalOpen, setAiModalOpen] = useState(false);

  const today = useMemo(() => todayStr(), []);

  const upcomingQuery = useQuery({
    queryKey: ['appointments', 'patient', 'upcoming'],
    queryFn: () => appointmentsApi.list({ mine: true, date_from: today, page_size: 20 }),
  });

  const queueQuery = useQuery({
    queryKey: ['queues', 'mine'],
    queryFn: () => queuesApi.mine(),
    refetchInterval: 15_000,
  });

  const barcodeQuery = useQuery({
    queryKey: ['patients', 'me', 'barcode'],
    queryFn: () => patientsApi.myBarcode(),
    staleTime: 5 * 60_000,
  });

  const checkInMutation = useMutation({
    mutationFn: (appointmentId: string) => appointmentsApi.checkIn(appointmentId),
    onSuccess: (data: any) => {
      void queryClient.invalidateQueries({ queryKey: ['queues', 'mine'] });
      void queryClient.invalidateQueries({ queryKey: ['appointments'] });
      const ticketNum = data?.queue_entry?.ticket_number;
      toast.success(
        isAr ? 'تم تسجيل حضورك بنجاح! 🎉' : 'Checked In Successfully! 🎉',
        isAr
          ? `أنت الآن في طابور العيادة${ticketNum ? ` برقم تذكرة #${ticketNum}` : ''}.`
          : `You are in queue${ticketNum ? ` (Ticket #${ticketNum})` : ''}.`
      );
      navigate('/queues/mine');
    },
    onError: (err: any) => {
      const msg = getFriendlyErrorMessage(err, isAr ? 'ar' : 'en');
      toast.error(isAr ? 'تعذر تسجيل الحضور' : 'Check-in Failed', msg);
    },
  });

  const cancelMutation = useMutation({
    mutationFn: (id: string) => appointmentsApi.cancel(id),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['appointments'] });
      void queryClient.invalidateQueries({ queryKey: ['queues', 'mine'] });
      toast.success(isAr ? 'تم إلغاء الحجز بنجاح' : 'Appointment Cancelled');
      setCancelConfirmOpen(false);
    },
    onError: (err: any) => {
      toast.error(isAr ? 'تعذر إلغاء الحجز' : 'Failed to cancel', getFriendlyErrorMessage(err, isAr ? 'ar' : 'en'));
    },
  });

  const upcoming = useMemo(() => {
    const raw = upcomingQuery.data?.items ?? [];
    return raw
      .filter((a) => a.status === 'BOOKED' || a.status === 'CONFIRMED' || a.status === 'ARRIVED' || a.status === 'WAITING' || a.status === 'IN_CONSULTATION')
      .sort((a, b) => {
        const dateCmp = (a.date || '').localeCompare(b.date || '');
        if (dateCmp !== 0) return dateCmp;
        return (a.start_time || '').localeCompare(b.start_time || '');
      });
  }, [upcomingQuery.data?.items]);

  const rawQueueData: any = queueQuery.data;
  const queueEntry: QueueEntry | null = Array.isArray(rawQueueData)
    ? (rawQueueData[0]?.entries?.[0] ?? rawQueueData[0] ?? null)
    : (rawQueueData?.entries?.[0] ?? rawQueueData ?? null);

  const patientFirstName = user?.full_name?.split(' ')[0] ?? (isAr ? 'محمد' : 'Mohamed');

  // Hero Display Values
  const activeAppointment = upcoming[0] ?? null;
  const heroDeptName = activeAppointment?.department?.name
    ? localizeDepartment(activeAppointment.department.name, t)
    : (isAr ? 'عيادة أمراض القلب' : 'Cardiology Clinic');

  const heroDoctorName = activeAppointment?.doctor
    ? localizeDoctorFullName(activeAppointment.doctor.title, activeAppointment.doctor.name, lang)
    : (isAr ? 'د. أحمد حسن' : 'Dr. Ahmed Hassan');

  const heroTime = activeAppointment?.start_time ? formatTime(activeAppointment.start_time) : (isAr ? '05:30 م' : '05:30 PM');
  const heroDate = activeAppointment?.date ? formatDate(activeAppointment.date, lang) : (isAr ? 'السبت، 18 أكتوبر 2026' : 'Sat, 18 Oct 2026');
  const heroQueueNumber = queueEntry?.ticket_number ? String(queueEntry.ticket_number).padStart(2, '0') : '02';
  const heroPeopleAhead = queueEntry?.people_ahead !== undefined ? queueEntry.people_ahead : 1;

  // Barcode data
  const barcodeVal = barcodeQuery.data?.barcode_value || `P-${user?.id?.slice(0, 6) ?? '102458'}-T${heroQueueNumber}`;
  const barcodeIdentifier = barcodeQuery.data?.patient_identifier || `PAT-${user?.id?.slice(0, 6) ?? '102458'}`;
  const patientDisplayName = barcodeQuery.data?.patient_name || user?.full_name || (isAr ? 'محمد سيد' : 'Mohamed Sayed');

  return (
    <div className="space-y-6 sm:space-y-8 animate-fade-in pb-16">
      {/* 0. TOP WELCOME & IDENTITY HEADER */}
      <div className="flex items-center justify-between rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/80 p-3 sm:p-4 shadow-xs backdrop-blur-md">
        <div className="flex items-center gap-3">
          <div className="flex h-11 w-11 shrink-0 items-center justify-center rounded-full bg-gradient-to-tr from-teal-600 to-sky-500 text-white font-black text-base shadow-xs">
            {patientDisplayName.trim().charAt(0) || (isAr ? 'م' : 'M')}
          </div>
          <div>
            <h1 className="text-base sm:text-lg font-black text-slate-900 dark:text-white tracking-tight flex items-center gap-1.5">
              <span>{isAr ? `مرحباً بك، ${patientDisplayName} 👋` : `Welcome back, ${patientDisplayName} 👋`}</span>
            </h1>
            <p className="text-xs text-slate-500 dark:text-slate-400 font-medium">
              {isAr ? 'الملف الطبي: مريض نشط • رقم الملف #849201' : 'Medical File: Active Patient • Record #849201'}
            </p>
          </div>
        </div>
        <div className="hidden sm:inline-flex items-center gap-1.5 rounded-full bg-emerald-50 dark:bg-emerald-950/40 border border-emerald-200 dark:border-emerald-800/40 px-3 py-1 text-xs font-bold text-emerald-800 dark:text-emerald-300">
          <IconCheck size={13} className="text-emerald-600 dark:text-emerald-400" />
          <span>{isAr ? 'حساب موثق' : 'Verified'}</span>
        </div>
      </div>

      {/* 1. TOP ELEMENT: CINEMATIC LUXURY HERO (مطابق 100% لتصميم تطبيق فلاتر) */}
      <section
        aria-label={isAr ? 'تذكرة الكشف والحضور' : 'Clinical Visit Ticket'}
        className="relative overflow-hidden rounded-[28px] border border-slate-200/90 dark:border-white/10 bg-gradient-to-b from-white via-white to-slate-50 dark:from-[#0f223d] dark:via-[#070f1c] dark:to-[#04070d] p-5 sm:p-7 shadow-xl dark:shadow-2xl text-slate-900 dark:text-white transition-all"
      >
        {/* Ambient Radial Medical Auras */}
        <div className="absolute -top-24 -right-24 w-80 h-80 rounded-full bg-teal-500/10 dark:bg-teal-500/20 blur-3xl pointer-events-none" />
        <div className="absolute -bottom-24 -left-24 w-80 h-80 rounded-full bg-sky-500/10 dark:bg-sky-500/15 blur-3xl pointer-events-none" />

        <div className="relative z-10 space-y-4 sm:space-y-5">
          {/* Top Status Bar: Cloud Mesh Beacon + Real-time Live Countdown Pill */}
          <div className="flex flex-wrap items-center justify-between gap-2.5">
            {/* Mesh Live Badge */}
            <div className="inline-flex items-center gap-2 rounded-full bg-emerald-50 dark:bg-white/10 border border-emerald-200 dark:border-white/15 px-3 py-1 text-xs font-bold text-emerald-800 dark:text-white backdrop-blur-md shadow-xs">
              <span className="h-2 w-2 rounded-full bg-emerald-500 shadow-[0_0_10px_#10B981]" />
              <span>{isAr ? 'متصل بالشبكة الطبية' : 'Mesh Live'}</span>
            </div>

            {/* Countdown Badge */}
            <LiveCompactCountdown
              targetDate={activeAppointment?.date || queueEntry?.appointment_date || today}
              targetTime={activeAppointment?.start_time || queueEntry?.appointment_time || '12:00'}
              isAr={isAr}
            />
          </div>

          {/* Carousel Slide Content */}
          <div className="py-2 text-center flex flex-col items-center min-h-[190px] justify-center transition-all duration-300">
            {currentSlide === 0 && (
              <div className="flex flex-col items-center animate-fade-in w-full">
                {/* Tag */}
                <span className="inline-block px-3 py-0.5 rounded-full bg-slate-100 dark:bg-white/10 text-slate-600 dark:text-white/70 text-[10px] font-bold tracking-wider uppercase mb-2 border border-slate-200 dark:border-white/10">
                  {isAr ? 'استشارة طبية نشطة' : 'ACTIVE CONSULTATION'}
                </span>

                {/* Big Bold Title */}
                <h2 className="text-2xl sm:text-3xl md:text-4xl font-black text-slate-900 dark:text-white tracking-tight max-w-2xl">
                  {heroDeptName}
                </h2>

                {/* Metadata */}
                <p className="text-xs sm:text-sm font-semibold text-slate-600 dark:text-white/85 mt-1.5 flex flex-wrap items-center justify-center gap-1.5">
                  <span className="text-teal-700 dark:text-teal-300 font-bold">{heroDoctorName}</span>
                  <span className="text-slate-300 dark:text-white/40">•</span>
                  <span>{isAr ? 'عيادة 204 - مبنى العيادات التخصصية' : 'Clinic 204 - Specialized Clinics Bldg'}</span>
                </p>

                {/* Details Line */}
                <p className="text-[11px] sm:text-xs text-teal-700 dark:text-teal-300 font-medium mt-1 flex flex-wrap items-center justify-center gap-1.5">
                  <span className="font-mono font-bold">{isAr ? `تذكرة #${heroQueueNumber}` : `Ticket #${heroQueueNumber}`}</span>
                  <span>•</span>
                  <span>{heroTime} {isAr ? 'اليوم' : 'Today'}</span>
                  <span>•</span>
                  <span className="font-bold">
                    {heroPeopleAhead === 0
                      ? (isAr ? 'دورك التالي • أمامك 0 كشوفات' : 'Next in line • 0 ahead')
                      : (isAr ? `أمامك ${heroPeopleAhead} كشوفات` : `${heroPeopleAhead} ahead`)}
                  </span>
                </p>

                {/* Miniaturized Barcode Box directly inside the top Ticket */}
                <button
                  type="button"
                  onClick={() => setBarcodeModalOpen(true)}
                  className="mt-3 group inline-flex flex-col items-center justify-center rounded-2xl bg-white p-2.5 sm:px-5 shadow-md hover:shadow-xl hover:scale-[1.02] active:scale-95 transition-all cursor-pointer border border-slate-200 text-slate-900"
                >
                  <div className="flex items-center gap-2.5">
                    <div className="h-8 sm:h-9 flex items-center justify-center overflow-hidden">
                      <Code128Barcode value={barcodeVal} expanded={false} />
                    </div>
                    <span className="flex h-7 w-7 items-center justify-center rounded-lg bg-slate-100 group-hover:bg-teal-50 text-slate-700 group-hover:text-teal-600 transition-colors">
                      <IconMaximize2 size={13} />
                    </span>
                  </div>
                  <div className="mt-1 flex flex-wrap items-center justify-center gap-2 text-[9.5px] font-mono font-bold tracking-wider text-slate-600">
                    <span>#{heroQueueNumber} • {barcodeIdentifier}</span>
                    <span className="font-bold text-teal-600 group-hover:underline">
                      {isAr ? '(اضغط للتكبير 🔍)' : '(Click to enlarge 🔍)'}
                    </span>
                  </div>
                </button>

                {/* Cancel Booking Button ONLY (No redundant details button!) */}
                <div className="mt-3.5 flex items-center justify-center">
                  <button
                    type="button"
                    onClick={() => setCancelConfirmOpen(true)}
                    className="inline-flex items-center justify-center gap-1.5 rounded-full bg-rose-50 dark:bg-rose-500/15 border border-rose-200 dark:border-rose-500/40 text-rose-600 dark:text-rose-400 hover:bg-rose-100 dark:hover:bg-rose-500/25 active:scale-95 text-xs font-bold px-4 py-2 transition-all cursor-pointer shadow-xs"
                  >
                    <IconTrash size={13} />
                    <span>{isAr ? 'إلغاء الحجز' : 'Cancel Booking'}</span>
                  </button>
                </div>
              </div>
            )}

            {currentSlide === 1 && (
              <div className="flex flex-col items-center animate-fade-in w-full">
                <span className="inline-block px-3 py-0.5 rounded-full bg-slate-100 dark:bg-white/10 text-slate-600 dark:text-white/70 text-[10px] font-bold tracking-wider uppercase mb-2 border border-slate-200 dark:border-white/10">
                  {isAr ? 'حجز فوري مباشر' : 'INSTANT BOOKING'}
                </span>
                <h2 className="text-2xl sm:text-3xl md:text-4xl font-black text-slate-900 dark:text-white tracking-tight max-w-2xl">
                  {isAr ? 'احجز استشارتك القادمة' : 'Book Specialist Visit'}
                </h2>
                <p className="text-xs sm:text-sm font-semibold text-slate-600 dark:text-white/85 mt-1.5">
                  {isAr ? 'نخبة من الاستشاريين • تأكيد فوري • بدون انتظار' : 'Top Consultants • Instant Confirmation • Zero Delay'}
                </p>
                <p className="text-[11px] sm:text-xs text-teal-700 dark:text-teal-300 font-medium mt-1">
                  {isAr ? 'متاح لجميع التخصصات الطبية والعيادات' : 'Available across all clinical specialties'}
                </p>
                <div className="mt-5">
                  <Link
                    to="/book"
                    className="inline-flex items-center justify-center gap-2 rounded-full bg-slate-900 dark:bg-white text-white dark:text-slate-950 font-bold text-xs px-6 py-2.5 shadow-md hover:scale-105 active:scale-95 transition-all"
                  >
                    <IconCalendarPlus size={15} />
                    <span>{isAr ? 'حجز موعد الآن' : 'Book Appointment Now'}</span>
                  </Link>
                </div>
              </div>
            )}

            {currentSlide === 2 && (
              <div className="flex flex-col items-center animate-fade-in w-full">
                <span className="inline-block px-3 py-0.5 rounded-full bg-slate-100 dark:bg-white/10 text-slate-600 dark:text-white/70 text-[10px] font-bold tracking-wider uppercase mb-2 border border-slate-200 dark:border-white/10">
                  {isAr ? 'المساعد السريري الذكي' : 'CLINICAL AI COPILOT'}
                </span>
                <h2 className="text-2xl sm:text-3xl md:text-4xl font-black text-slate-900 dark:text-white tracking-tight max-w-2xl">
                  {isAr ? 'استشر طبيبك الذكي' : 'AI Medical Assistant'}
                </h2>
                <p className="text-xs sm:text-sm font-semibold text-slate-600 dark:text-white/85 mt-1.5">
                  {isAr ? 'تحليل الأعراض • توجيه مباشر للعيادة • متاح 24/7' : 'Symptom Triage • Direct Clinic Routing • 24/7 Live'}
                </p>
                <p className="text-[11px] sm:text-xs text-teal-700 dark:text-teal-300 font-medium mt-1">
                  {isAr ? 'إجابات فورية واستشارات طبية معتمدة' : 'Instant verified clinical guidance'}
                </p>
                <div className="mt-5">
                  <button
                    type="button"
                    onClick={() => setAiModalOpen(true)}
                    className="inline-flex items-center justify-center gap-2 rounded-full bg-slate-900 dark:bg-white text-white dark:text-slate-950 font-bold text-xs px-6 py-2.5 shadow-md hover:scale-105 active:scale-95 transition-all cursor-pointer"
                  >
                    <IconChat size={15} />
                    <span>{isAr ? 'بدء استشارة فورية' : 'Start Instant Triage'}</span>
                  </button>
                </div>
              </div>
            )}
          </div>

          {/* Carousel Indicators (Matching Flutter ••—) */}
          <div className="flex items-center justify-center gap-1.5 pt-2">
            {[0, 1, 2].map((idx) => (
              <button
                key={idx}
                type="button"
                onClick={() => setCurrentSlide(idx)}
                aria-label={`Slide ${idx + 1}`}
                className={cn(
                  'h-1.5 rounded-full transition-all duration-300 cursor-pointer',
                  currentSlide === idx
                    ? 'w-6 bg-slate-900 dark:bg-white'
                    : 'w-1.5 bg-slate-300 dark:bg-white/30 hover:bg-slate-400'
                )}
              />
            ))}
          </div>
        </div>
      </section>

      {/* 2. STREAMING RAIL: CURRENT VISITS & QUEUE (مطابق 100% لتصميم تطبيق فلاتر _StreamingAppointmentsRail) */}
      <section className="space-y-3.5">
        <div className="flex items-center justify-between">
          <h3 className="text-lg sm:text-xl font-black text-slate-900 dark:text-white tracking-tight">
            {isAr ? 'المواعيد الحالية والانتظار' : 'Current Visits & Queue'}
          </h3>
          <Link
            to="/appointments"
            className="text-xs sm:text-sm font-bold text-teal-600 dark:text-teal-400 hover:underline"
          >
            {isAr ? 'عرض الكل ›' : 'View All ›'}
          </Link>
        </div>

        {/* Horizontal Streaming Cards */}
        <div className="flex items-stretch gap-3.5 overflow-x-auto pb-2 no-scrollbar">
          {/* Card 1: Active Clinic Visit */}
          <div
            onClick={() => setBarcodeModalOpen(true)}
            className="group min-w-[240px] sm:min-w-[270px] rounded-3xl border border-slate-200/90 dark:border-white/10 bg-white dark:bg-[#0c182c] p-4 sm:p-5 shadow-xs hover:border-teal-500/40 hover:shadow-md transition-all cursor-pointer flex flex-col justify-between"
          >
            <div className="flex items-center justify-between gap-2">
              <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-2xl bg-rose-50 dark:bg-rose-950/40 text-rose-500 border border-rose-100 dark:border-rose-900/40">
                <IconHeart size={18} />
              </div>
              <span className="rounded-lg bg-slate-100 dark:bg-slate-800 px-2.5 py-1 text-[10px] font-bold text-slate-700 dark:text-slate-300">
                {isAr ? 'دورك #02 • 12 دقيقة' : 'Ticket #02 • 12m left'}
              </span>
            </div>

            <div className="mt-4">
              <h4 className="text-sm font-black text-slate-900 dark:text-white">
                {isAr ? 'د. أحمد حسن' : 'Dr. Ahmed Hassan'}
              </h4>
              <p className="text-xs text-slate-500 dark:text-slate-400 mt-0.5">
                {isAr ? 'أمراض القلب • عيادة 204' : 'Cardiology • Clinic 204'}
              </p>
              <p className="text-xs font-bold text-teal-600 dark:text-teal-400 mt-2">
                {isAr ? 'اليوم 05:30 م' : 'Today 5:30 PM'}
              </p>
            </div>
          </div>

          {/* Card 2: Upcoming Follow-up */}
          <Link
            to="/appointments"
            className="group min-w-[240px] sm:min-w-[270px] rounded-3xl border border-slate-200/90 dark:border-white/10 bg-white dark:bg-[#0c182c] p-4 sm:p-5 shadow-xs hover:border-sky-500/40 hover:shadow-md transition-all flex flex-col justify-between"
          >
            <div className="flex items-center justify-between gap-2">
              <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-2xl bg-sky-50 dark:bg-sky-950/40 text-sky-500 border border-sky-100 dark:border-sky-900/40">
                <IconActivity size={18} />
              </div>
              <span className="rounded-lg bg-slate-100 dark:bg-slate-800 px-2.5 py-1 text-[10px] font-bold text-slate-700 dark:text-slate-300">
                {isAr ? 'مؤكد' : 'Confirmed'}
              </span>
            </div>

            <div className="mt-4">
              <h4 className="text-sm font-black text-slate-900 dark:text-white">
                {isAr ? 'د. هبة مجدي' : 'Dr. Heba Magdy'}
              </h4>
              <p className="text-xs text-slate-500 dark:text-slate-400 mt-0.5">
                {isAr ? 'المخ والأعصاب • عيادة 108' : 'Neurology • Clinic 108'}
              </p>
              <p className="text-xs font-bold text-teal-600 dark:text-teal-400 mt-2">
                {isAr ? 'الإثنين 12:00 م' : 'Mon 12:00 PM'}
              </p>
            </div>
          </Link>

          {/* Card 3: Quick Add / Book */}
          <Link
            to="/book"
            className="group min-w-[190px] sm:min-w-[210px] rounded-3xl border border-teal-500/30 bg-teal-50/50 dark:bg-teal-950/20 p-4 sm:p-5 shadow-xs hover:border-teal-500/60 hover:shadow-md transition-all flex flex-col items-center justify-center text-center"
          >
            <div className="flex h-11 w-11 items-center justify-center rounded-full bg-teal-500/20 text-teal-600 dark:text-teal-400 group-hover:scale-110 transition-transform">
              <IconPlus size={22} />
            </div>
            <h4 className="text-xs sm:text-sm font-black text-slate-900 dark:text-white mt-3">
              {isAr ? 'حجز كشف جديد' : 'Book New Visit'}
            </h4>
            <p className="text-[11px] text-slate-500 dark:text-slate-400 mt-0.5">
              {isAr ? 'تأكيد فوري بالعيادات' : 'Instant Confirmation'}
            </p>
          </Link>
        </div>
      </section>

      {/* 3. FOUR LUXURY QUICK ACTION CARDS (_PatientQuickActionsRow) */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-3.5 sm:gap-4">
        {/* Card 1: Book New Appointment */}
        <Link
          to="/book"
          className="group rounded-3xl border border-slate-200/90 dark:border-white/10 bg-white dark:bg-[#0c182c] p-4 sm:p-5 shadow-xs hover:border-teal-500/50 hover:shadow-lg transition-all active:scale-[0.98] flex items-center gap-3.5"
        >
          <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-2xl bg-teal-50 dark:bg-teal-950/50 border border-teal-100 dark:border-teal-800/40 text-teal-600 dark:text-teal-400 group-hover:scale-105 transition-transform shadow-xs">
            <IconCalendarPlus size={22} />
          </div>
          <div className="min-w-0">
            <h4 className="text-xs sm:text-sm font-black text-slate-900 dark:text-white truncate">
              {isAr ? 'حجز موعد' : 'Book Visit'}
            </h4>
            <p className="text-[11px] text-slate-400 truncate mt-0.5">
              {isAr ? 'ابحث عن طبيب واحجز' : 'Find doctor & schedule'}
            </p>
          </div>
        </Link>

        {/* Card 2: Medical Records */}
        <Link
          to="/appointments"
          className="group rounded-3xl border border-slate-200/90 dark:border-white/10 bg-white dark:bg-[#0c182c] p-4 sm:p-5 shadow-xs hover:border-indigo-500/50 hover:shadow-lg transition-all active:scale-[0.98] flex items-center gap-3.5"
        >
          <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-2xl bg-indigo-50 dark:bg-indigo-950/50 border border-indigo-100 dark:border-indigo-800/40 text-indigo-600 dark:text-indigo-400 group-hover:scale-105 transition-transform shadow-xs">
            <IconFileText size={22} />
          </div>
          <div className="min-w-0">
            <h4 className="text-xs sm:text-sm font-black text-slate-900 dark:text-white truncate">
              {isAr ? 'السجل الطبي' : 'Medical Records'}
            </h4>
            <p className="text-[11px] text-slate-400 truncate mt-0.5">
              {isAr ? 'المعامل والتقارير والأشعة' : 'Reports & lab results'}
            </p>
          </div>
        </Link>

        {/* Card 3: Favorite Doctors */}
        <Link
          to="/book"
          className="group rounded-3xl border border-slate-200/90 dark:border-white/10 bg-white dark:bg-[#0c182c] p-4 sm:p-5 shadow-xs hover:border-rose-500/50 hover:shadow-lg transition-all active:scale-[0.98] flex items-center gap-3.5"
        >
          <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-2xl bg-rose-50 dark:bg-rose-950/50 border border-rose-100 dark:border-rose-800/40 text-rose-500 group-hover:scale-105 transition-transform shadow-xs">
            <IconUsers size={22} />
          </div>
          <div className="min-w-0">
            <h4 className="text-xs sm:text-sm font-black text-slate-900 dark:text-white truncate">
              {isAr ? 'أطبائي المفضلون' : 'My Doctors'}
            </h4>
            <p className="text-[11px] text-slate-400 truncate mt-0.5">
              {isAr ? 'الوصول السريع للأطباء' : 'Quick access to doctors'}
            </p>
          </div>
        </Link>

        {/* Card 4: AI Copilot */}
        <button
          type="button"
          onClick={() => setAiModalOpen(true)}
          className="group rounded-3xl border border-slate-200/90 dark:border-white/10 bg-white dark:bg-[#0c182c] p-4 sm:p-5 shadow-xs hover:border-sky-500/50 hover:shadow-lg transition-all active:scale-[0.98] flex items-center gap-3.5 text-start cursor-pointer"
        >
          <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-2xl bg-sky-50 dark:bg-sky-950/50 border border-sky-100 dark:border-sky-800/40 text-sky-600 dark:text-sky-400 group-hover:scale-105 transition-transform shadow-xs">
            <IconChat size={22} />
          </div>
          <div className="min-w-0">
            <h4 className="text-xs sm:text-sm font-black text-slate-900 dark:text-white truncate">
              {isAr ? 'طبيبي الذكي' : 'AI Doctor Copilot'}
            </h4>
            <p className="text-[11px] text-slate-400 truncate mt-0.5">
              {isAr ? 'استشارة فورية وتوجيه' : 'Instant 24/7 clinical AI'}
            </p>
          </div>
        </button>
      </div>

      {/* 4. CLINICAL TELEMETRY ROW */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
        {/* 1. Appointment Slot Time */}
        <div className="rounded-3xl border border-slate-200/90 dark:border-white/10 bg-white dark:bg-[#0c182c] p-4 text-center sm:text-start rtl:sm:text-start shadow-xs">
          <div className="flex items-center justify-center sm:justify-start gap-1.5 text-slate-500 dark:text-slate-400 text-[11px] font-bold">
            <IconClock size={14} className="text-teal-600 dark:text-teal-400" />
            <span>{isAr ? 'موعد الحجز المعتمد' : 'Scheduled Slot'}</span>
          </div>
          <p className="text-xl font-black text-slate-900 dark:text-white font-mono mt-1">
            {heroTime}
          </p>
          <p className="text-[11px] text-slate-400 mt-0.5">
            {heroDate}
          </p>
        </div>

        {/* 2. Queue Ticket Number & Position */}
        <div className="rounded-3xl border border-teal-500/40 bg-teal-50/70 dark:bg-teal-950/30 p-4 text-center shadow-xs">
          <div className="flex items-center justify-center gap-1.5 text-teal-700 dark:text-teal-300 text-[11px] font-bold">
            <IconActivity size={14} />
            <span>{isAr ? 'رقم تذكرة الدور' : 'Queue Ticket'}</span>
          </div>
          <p className="text-2xl sm:text-3xl font-black text-teal-700 dark:text-teal-300 font-mono tracking-tight mt-0.5">
            #{heroQueueNumber}
          </p>
          <p className="text-[11px] font-bold text-teal-800 dark:text-teal-200 mt-0.5">
            {heroPeopleAhead === 0
              ? (isAr ? 'أنت الأول في القائمة • دورك التالي' : 'You are #1 • Next in line')
              : (isAr ? `أمامك ${heroPeopleAhead} كشوفات` : `${heroPeopleAhead} patients ahead`)}
          </p>
        </div>

        {/* 3. Real Clinic Wait Time */}
        <div className="rounded-3xl border border-slate-200/90 dark:border-white/10 bg-white dark:bg-[#0c182c] p-4 text-center sm:text-start rtl:sm:text-start shadow-xs">
          <div className="flex items-center justify-center sm:justify-start gap-1.5 text-slate-500 dark:text-slate-400 text-[11px] font-bold">
            <IconHeartPulse size={14} className="text-rose-500" />
            <span>{isAr ? 'انتظار العيادة التقديري' : 'Clinic Wait Time'}</span>
          </div>
          <p className="text-xl font-black text-slate-900 dark:text-white font-mono mt-1">
            {queueEntry?.queue_ahead_wait_minutes ?? (heroPeopleAhead === 0 ? 0 : 15)} {isAr ? 'دقيقة' : 'min'}
          </p>
          <p className="text-[11px] text-slate-400 mt-0.5">
            {heroPeopleAhead === 0
              ? (isAr ? 'يبدأ الكشف فور استدعاء الطبيب' : 'Starts immediately on call')
              : (isAr ? 'حسب متوسط وقت كشف الحالات' : 'Based on clinic service pace')}
          </p>
        </div>
      </div>

      {/* 5. ENLARGED BARCODE MODAL DIALOG */}
      <Dialog
        open={barcodeModalOpen}
        onClose={() => setBarcodeModalOpen(false)}
        title={isAr ? 'بطاقة وتذكرة الحضور الذكية' : 'Smart Arrival Pass & Barcode'}
        description={isAr ? 'اعرض هذا الباركود عند كاونتر الاستقبال لتأكيد حضورك فوراً بدون انتظار.' : 'Display this barcode at reception to instantly check in.'}
        size="md"
      >
        <div className="space-y-5 text-center">
          <div className="flex items-center justify-center gap-2 rounded-xl bg-teal-50 dark:bg-teal-950/40 p-2.5 text-xs font-bold text-teal-800 dark:text-teal-200 border border-teal-200 dark:border-teal-800/40">
            <IconShield size={16} className="text-teal-600 dark:text-teal-400" />
            <span>{patientDisplayName} • {heroDeptName}</span>
          </div>

          <div className="rounded-2xl border-2 border-slate-200 dark:border-slate-700 bg-white p-6 shadow-inner flex flex-col items-center">
            <Code128Barcode value={barcodeVal} expanded={true} />
            <div className="mt-3 flex items-center justify-between gap-4 w-full font-mono text-xs font-black text-slate-800" dir="ltr">
              <span>#{heroQueueNumber}</span>
              <span className="tracking-[0.2em]">{barcodeIdentifier}</span>
              <span className="text-[10px] text-slate-400">CODE 128</span>
            </div>
          </div>

          <div className="text-xs text-slate-500 dark:text-slate-400 space-y-1">
            <p className="font-semibold">{isAr ? 'تذكرة الحجز صالحة للاستخدام المباشر اليوم' : 'Ticket is valid for immediate check-in today'}</p>
            <p className="text-[11px] text-slate-400">{isAr ? 'لا يحتوي الرمز المشفر على أي بيانات سرية أو تاريخ مرضي' : 'This code contains no confidential clinical history'}</p>
          </div>

          <div className="pt-2">
            <Button
              variant="secondary"
              onClick={() => setBarcodeModalOpen(false)}
              className="w-full rounded-xl py-2.5 font-bold"
            >
              {isAr ? 'إغلاق' : 'Close'}
            </Button>
          </div>
        </div>
      </Dialog>

      {/* 6. CONFIRM CANCEL BOOKING DIALOG */}
      <ConfirmDialog
        open={cancelConfirmOpen}
        onClose={() => setCancelConfirmOpen(false)}
        onConfirm={() => {
          if (activeAppointment) {
            cancelMutation.mutate(activeAppointment.id);
          } else {
            toast.success(isAr ? 'تم تحرير تذكرة الانتظار' : 'Queue ticket released');
            setCancelConfirmOpen(false);
          }
        }}
        title={isAr ? 'تأكيد إلغاء الحجز' : 'Confirm Booking Cancellation'}
        message={
          isAr
            ? 'هل أنت متأكد من رغبتك في إلغاء هذا الحجز؟ سيتم تحرير دورك في الطابور وإتاحة الموعد لمرضى آخرين.'
            : 'Are you sure you want to cancel this booking? Your queue slot will be released and made available to other patients.'
        }
        confirmLabel={isAr ? 'نعم، إلغاء الحجز' : 'Yes, Cancel Booking'}
        cancelLabel={isAr ? 'تراجع' : 'Keep Booking'}
        variant="danger"
      />

      {/* 7. CLINICAL AI COPILOT MODAL DIALOG */}
      <Dialog
        open={aiModalOpen}
        onClose={() => setAiModalOpen(false)}
        title={isAr ? 'طبيبي الذكي — المساعد السريري المباشر' : 'Clinical AI Copilot'}
        size="lg"
      >
        <div className="h-[600px] flex flex-col">
          <AssistantChat />
        </div>
      </Dialog>

      {/* 5. STREAMING RAIL: UPCOMING APPOINTMENTS LIST */}
      {upcoming.length > 0 && (
        <div className="space-y-3.5">
          <div className="flex items-center justify-between">
            <h3 className="text-sm sm:text-base font-black text-slate-900 dark:text-white flex items-center gap-2">
              <IconCalendar size={18} className="text-teal-600 dark:text-teal-400" />
              <span>{isAr ? 'حجوزاتي القادمة وحالة الدور' : 'My Upcoming Appointments & Queue'}</span>
            </h3>
            <Link to="/appointments" className="text-xs font-bold text-teal-600 dark:text-teal-400 hover:underline">
              {isAr ? 'عرض الكل' : 'View All'}
            </Link>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-3.5">
            {upcoming.slice(0, 4).map((apt) => (
              <div
                key={apt.id}
                className="rounded-3xl border border-slate-200/90 dark:border-white/10 bg-white dark:bg-[#0c182c] p-4 sm:p-5 shadow-xs flex flex-col justify-between hover:border-teal-500/40 transition-all"
              >
                <div>
                  <div className="flex items-center justify-between gap-2 border-b border-slate-100 dark:border-white/5 pb-3">
                    <div>
                      <h4 className="text-sm font-black text-slate-900 dark:text-white">
                        {apt.department?.name ? localizeDepartment(apt.department.name, t) : (isAr ? 'عيادة متخصصة' : 'Specialty Clinic')}
                      </h4>
                      <p className="text-xs text-teal-600 dark:text-teal-400 font-semibold mt-0.5">
                        {apt.doctor ? localizeDoctorFullName(apt.doctor.title, apt.doctor.name, lang) : (isAr ? 'طبيب العيادة' : 'Clinic Doctor')}
                      </p>
                    </div>
                    <span className="inline-flex items-center gap-1 rounded-full bg-teal-50 dark:bg-teal-950/40 border border-teal-200 dark:border-teal-800/40 px-2.5 py-1 text-[11px] font-bold text-teal-700 dark:text-teal-300">
                      {apt.status === 'CONFIRMED' || apt.status === 'BOOKED' ? (isAr ? 'مؤكد' : 'Confirmed') : apt.status}
                    </span>
                  </div>

                  <div className="mt-3 flex items-center justify-between text-xs text-slate-500 dark:text-slate-400">
                    <span className="flex items-center gap-1.5 font-medium">
                      <IconCalendar size={14} className="text-slate-400" />
                      <span>{formatDate(apt.date, lang)}</span>
                    </span>
                    <span className="flex items-center gap-1.5 font-mono font-bold text-slate-700 dark:text-slate-300">
                      <IconClock size={14} className="text-teal-500" />
                      <span>{formatTime(apt.start_time)}</span>
                    </span>
                  </div>
                </div>

                <div className="pt-3 border-t border-slate-100 dark:border-white/5 mt-4 flex items-center justify-between gap-2">
                  <button
                    type="button"
                    onClick={() => {
                      if (window.confirm(isAr ? 'هل أنت متأكد من رغبتك في إلغاء هذا الحجز؟' : 'Are you sure you want to cancel this booking?')) {
                        cancelMutation.mutate(apt.id);
                      }
                    }}
                    className="text-xs font-bold text-rose-500 hover:text-rose-600 transition-colors cursor-pointer"
                  >
                    {isAr ? 'إلغاء الحجز' : 'Cancel'}
                  </button>

                  <Button
                    size="sm"
                    onClick={() => checkInMutation.mutate(apt.id)}
                    disabled={checkInMutation.isPending}
                    className="rounded-xl text-xs py-1.5 px-4 font-bold"
                  >
                    {isAr ? 'تسجيل الحضور' : 'Check In'}
                  </Button>
                </div>
              </div>
            ))}
          </div>
        </div>
      )}

      {/* 6. STREAMING RAIL: MOST REQUESTED SPECIALTIES */}
      <div className="space-y-3.5">
        <div className="flex items-center justify-between">
          <h3 className="text-sm sm:text-base font-black text-slate-900 dark:text-white">
            {isAr ? 'التخصصات الأكثر طلباً' : 'Most Requested Specialties'}
          </h3>
          <Link to="/book" className="text-xs font-bold text-teal-600 dark:text-teal-400 hover:underline">
            {isAr ? 'عرض الكل' : 'View All'}
          </Link>
        </div>

        <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-3">
          {POPULAR_SPECIALTIES.map((spec) => {
            const IconComp = spec.icon;
            return (
              <Link
                key={spec.id}
                to={`/book?department=${spec.id}`}
                className="group rounded-3xl border border-slate-200/90 dark:border-white/10 bg-white dark:bg-[#0c182c] p-4 text-center shadow-xs hover:border-teal-500/50 hover:shadow-md transition-all active:scale-95 flex flex-col items-center justify-center"
              >
                <div className={cn('flex h-12 w-12 items-center justify-center rounded-2xl border shadow-xs transition-transform group-hover:scale-105', spec.circleBg)}>
                  <IconComp size={22} className={spec.iconColor} />
                </div>
                <h5 className="text-xs font-black text-slate-900 dark:text-white mt-2.5 truncate w-full">
                  {isAr ? spec.nameAr : spec.nameEn}
                </h5>
                <p className="text-[10px] text-slate-400 mt-0.5">
                  {isAr ? spec.doctorsAr : spec.doctorsEn}
                </p>
              </Link>
            );
          })}
        </div>
      </div>

      {/* 7. STREAMING RAIL: EARLIEST AVAILABLE DOCTORS */}
      <div className="space-y-3.5">
        <div className="flex items-center justify-between">
          <h3 className="text-sm sm:text-base font-black text-slate-900 dark:text-white">
            {isAr ? 'أقرب الأطباء المتاحين' : 'Earliest Available Doctors'}
          </h3>
          <Link to="/book" className="text-xs font-bold text-teal-600 dark:text-teal-400 hover:underline">
            {isAr ? 'عرض الكل' : 'View All'}
          </Link>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
          {UPCOMING_DOCTORS_PREVIEW.map((doc) => (
            <div
              key={doc.id}
              className="rounded-3xl border border-slate-200/90 dark:border-white/10 bg-white dark:bg-[#0c182c] p-4 sm:p-5 shadow-xs flex flex-col justify-between hover:border-teal-500/40 transition-all"
            >
              <div>
                <div className="flex items-center justify-between gap-3 border-b border-slate-100 dark:border-white/5 pb-3">
                  <div className="flex items-center gap-3">
                    <img
                      src={doc.avatar}
                      alt={doc.nameEn}
                      className="h-11 w-11 rounded-full object-cover border border-slate-200 dark:border-white/15 shadow-xs"
                      onError={(e) => { (e.currentTarget as HTMLImageElement).src = '/images/doctors/dr-sarah.jpg'; }}
                    />
                    <div>
                      <h4 className="text-xs sm:text-sm font-black text-slate-900 dark:text-white">
                        {isAr ? doc.nameAr : doc.nameEn}
                      </h4>
                      <p className="text-[11px] text-teal-600 dark:text-teal-400 font-semibold">
                        {isAr ? doc.titleAr : doc.titleEn}
                      </p>
                    </div>
                  </div>

                  <span className="inline-flex items-center gap-1 rounded-full bg-amber-50 dark:bg-amber-950/40 border border-amber-200/80 px-2 py-0.5 text-[11px] font-bold text-amber-600">
                    <IconStar size={11} className="fill-amber-500 text-amber-500" />
                    <span>{doc.rating}</span>
                  </span>
                </div>

                {/* Available Time Slots Chips */}
                <div className="mt-4">
                  <p className="text-[10px] font-bold uppercase tracking-wider text-slate-400 mb-2">
                    {isAr ? 'المواعيد المتاحة اليوم:' : 'Available Slots Today:'}
                  </p>
                  <div className="flex flex-wrap gap-2">
                    {doc.slots.map((slot, idx) => (
                      <Link
                        key={idx}
                        to={`/book?doctorId=${doc.id}&slot=${encodeURIComponent(slot)}`}
                        className="rounded-xl border border-teal-500/30 bg-teal-50/60 dark:bg-teal-950/40 px-3 py-1.5 text-xs font-bold text-teal-800 dark:text-teal-200 hover:bg-teal-500 hover:text-slate-950 transition-all active:scale-95 shadow-xs"
                      >
                        {slot}
                      </Link>
                    ))}
                  </div>
                </div>
              </div>

              <div className="pt-3 border-t border-slate-100 dark:border-white/5 mt-4">
                <Link to="/book" className="block w-full">
                  <Button
                    size="sm"
                    className="w-full rounded-xl bg-teal-500 hover:bg-teal-400 text-slate-950 font-black text-xs py-2 shadow-xs"
                  >
                    {isAr ? 'احجز الآن' : 'Book Now'}
                  </Button>
                </Link>
              </div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
