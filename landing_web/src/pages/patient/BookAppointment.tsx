import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useEffect, useMemo, useState } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import { appointmentsApi } from '@/api/appointments';
import { departmentsApi } from '@/api/departments';
import { doctorsApi } from '@/api/doctors';
import { hospitalsApi } from '@/api/hospitals';
import { useAuth } from '@/auth/AuthContext';
import { SlotPicker } from '@/components/SlotPicker';
import { Alert } from '@/components/ui/Alert';
import { Button } from '@/components/ui/Button';
import { Dialog } from '@/components/ui/Dialog';
import { ErrorState } from '@/components/ui/ErrorState';
import { useToast } from '@/components/ui/Toast';
import { useT, useLang } from '@/i18n';
import { formatDate, localizeDepartment, localizeDoctorFullName, localizeHospital } from '@/i18n/helpers';
import { getFriendlyErrorMessage } from '@/lib/apiErrors';
import { getDoctorAvatar, getDoctorTags, getDoctorRating, getDoctorExp } from '@/lib/doctorAvatars';
import { cn, formatTime, todayStr } from '@/lib/utils';
import {
  IconActivity,
  IconAlertTriangle,
  IconArrowRight,
  IconBuilding,
  IconCalendar,
  IconCalendarPlus,
  IconChat,
  IconCheck,
  IconClock,
  IconCpu,
  IconGlobe,
  IconHeart,
  IconMapPin,
  IconSearch,
  IconShield,
  IconSparkles,
  IconStar,
  IconStethoscope,
  IconUser,
  IconZap,
} from '@/components/ui/icons';

function DoctorSlotsDock({
  docId,
  date,
  selectedSlot,
  onSelect,
  isAr,
}: {
  docId: string;
  date: string;
  selectedSlot?: string;
  onSelect: (slot: string) => void;
  isAr: boolean;
}) {
  const slotsQuery = useQuery({
    queryKey: ['doctor-slots', docId, date],
    queryFn: () => doctorsApi.availableSlots(docId, date),
    staleTime: 30_000,
  });

  const slots = slotsQuery.data?.slots ?? [];
  const availableSlots = slots.filter((s) => s.available);

  if (slotsQuery.isLoading) {
    return (
      <div className="flex items-center gap-2 py-2 text-xs text-slate-400">
        <span className="h-3 w-3 animate-spin rounded-full border-2 border-teal-500 border-t-transparent" />
        <span>{isAr ? 'جاري تحميل المواعيد المتاحة...' : 'Loading available slots...'}</span>
      </div>
    );
  }

  if (availableSlots.length === 0) {
    return (
      <div className="rounded-xl border border-amber-500/20 bg-amber-500/5 px-3 py-2 text-xs text-amber-600 dark:text-amber-400">
        {isAr
          ? 'لا توجد مواعيد متاحة لهذا الطبيب في هذا اليوم. يرجى اختيار تاريخ آخر.'
          : 'No available slots for this doctor on this day. Please pick another date.'}
      </div>
    );
  }

  return (
    <div className="flex flex-wrap gap-1.5">
      {availableSlots.map((s, sIdx) => {
        const isSlotActive = selectedSlot === s.start;
        return (
          <button
            key={sIdx}
            type="button"
            onClick={() => onSelect(s.start)}
            className={cn(
              'min-h-11 rounded-xl border px-3.5 py-2 text-xs font-semibold transition-all active:scale-95',
              isSlotActive
                ? 'border-teal-500 bg-teal-500 text-slate-950 font-black shadow-glow ring-2 ring-teal-500/40'
                : 'border-slate-200 dark:border-white/10 bg-slate-50 dark:bg-white/5 text-slate-700 dark:text-slate-300 hover:border-teal-500/50 hover:bg-teal-500/10 hover:text-teal-600 dark:hover:text-teal-300'
            )}
          >
            <span className="inline-block font-medium">
              {formatTime(s.start, isAr ? 'ar' : 'en')}
            </span>
          </button>
        );
      })}
    </div>
  );
}

export default function BookAppointment() {
  const t = useT();
  const { lang } = useLang();
  const navigate = useNavigate();
  const toast = useToast();
  const queryClient = useQueryClient();

  const isAr = lang === 'ar';

  const { activeHospital } = useAuth();
  const [searchParams] = useSearchParams();
  const paramHospitalId = searchParams.get('hospitalId') || searchParams.get('hospital_id') || '';
  const rawDepartmentParam =
    searchParams.get('department') ||
    searchParams.get('dept') ||
    searchParams.get('specialty') ||
    searchParams.get('departmentId') ||
    searchParams.get('department_id') ||
    '';
  const paramDoctorId = searchParams.get('doctorId') || searchParams.get('doctor_id') || '';

  const [currentStep, setCurrentStep] = useState<number>(4); // Step 4 by default for viewing availability
  const [hospitalId, setHospitalId] = useState(paramHospitalId || activeHospital?.id || '');
  const [departmentId, setDepartmentId] = useState('');
  const [doctorId, setDoctorId] = useState(paramDoctorId);
  const [searchDoctor, setSearchDoctor] = useState('');
  const [date, setDate] = useState(todayStr());
  const [selectedSlots, setSelectedSlots] = useState<Record<string, string>>({});
  const [viewMode, setViewMode] = useState<'list' | 'grid'>('list');
  const [reviewOpen, setReviewOpen] = useState(false);

  // Fetch real hospitals, departments, doctors
  const hospitalsQuery = useQuery({
    queryKey: ['hospitals', 'public'],
    queryFn: () => hospitalsApi.list({ page_size: 50 }),
  });

  const departmentsQuery = useQuery({
    queryKey: ['departments', hospitalId],
    queryFn: () => departmentsApi.list(hospitalId),
    enabled: Boolean(hospitalId),
  });

  const doctorsQuery = useQuery({
    queryKey: ['doctors', hospitalId, departmentId],
    queryFn: () =>
      doctorsApi.list({ hospital_id: hospitalId, department_id: departmentId || undefined, page_size: 50 }),
    enabled: Boolean(hospitalId),
  });

  const hospitals = hospitalsQuery.data?.items ?? [];
  const departments = departmentsQuery.data ?? [];
  const doctors = doctorsQuery.data?.items.filter((d) => d.is_active) ?? [];

  // Helper to match department by UUID, slug, or name
  const matchDepartment = (raw: string, deptList: typeof departments) => {
    if (!raw || deptList.length === 0) return null;
    const lower = raw.toLowerCase().trim();
    // 1. Exact ID
    const byId = deptList.find((d) => d.id === raw || d.id.toLowerCase() === lower);
    if (byId) return byId;

    // 2. Specialty keyword matching
    if (lower === 'cardiology' || lower === 'cardio' || lower.includes('قلب')) {
      return deptList.find((d) => d.name.toLowerCase().includes('cardio') || d.name.includes('قلب'));
    }
    if (lower === 'internal' || lower === 'general' || lower.includes('باطن')) {
      return deptList.find((d) => d.name.toLowerCase().includes('general') || d.name.toLowerCase().includes('internal') || d.name.includes('باطن'));
    }
    if (lower === 'orthopedics' || lower === 'ortho' || lower.includes('عظام')) {
      return deptList.find((d) => d.name.toLowerCase().includes('ortho') || d.name.includes('عظام'));
    }
    if (lower === 'pediatrics' || lower === 'pediatric' || lower.includes('أطفال') || lower.includes('اطفال')) {
      return deptList.find((d) => d.name.toLowerCase().includes('pediatr') || d.name.includes('أطفال') || d.name.includes('اطفال'));
    }
    if (lower === 'dermatology' || lower === 'derma' || lower.includes('جلد')) {
      return deptList.find((d) => d.name.toLowerCase().includes('dermat') || d.name.includes('جلد'));
    }
    if (lower === 'neurology' || lower === 'neuro' || lower.includes('أعصاب') || lower.includes('اعصاب')) {
      return deptList.find((d) => d.name.toLowerCase().includes('neuro') || d.name.includes('أعصاب') || d.name.includes('اعصاب'));
    }
    if (lower === 'ent' || lower.includes('nose') || lower.includes('أنف') || lower.includes('انف')) {
      return deptList.find((d) => d.name.toLowerCase().includes('ear') || d.name.includes('أنف') || d.name.includes('انف'));
    }
    if (lower === 'ophthalmology' || lower.includes('eye') || lower.includes('عيون')) {
      return deptList.find((d) => d.name.toLowerCase().includes('ophthal') || d.name.includes('عيون'));
    }
    return deptList.find((d) => d.name.toLowerCase().includes(lower) || lower.includes(d.name.toLowerCase()));
  };

  // Sync URL query params with state
  useEffect(() => {
    if (paramHospitalId && paramHospitalId !== hospitalId) {
      setHospitalId(paramHospitalId);
    }
    if (rawDepartmentParam && departments.length > 0) {
      const matched = matchDepartment(rawDepartmentParam, departments);
      if (matched && matched.id !== departmentId) {
        setDepartmentId(matched.id);
      }
    }
    if (paramDoctorId && paramDoctorId !== doctorId) {
      setDoctorId(paramDoctorId);
      setCurrentStep(4);
    }
  }, [paramHospitalId, rawDepartmentParam, departments, paramDoctorId]);

  // Default hospital selection
  useEffect(() => {
    if (!hospitalId && hospitals.length > 0) {
      const defHosp = hospitals.find((h) => h.id === activeHospital?.id) ?? hospitals[0];
      setHospitalId(defHosp.id);
    }
  }, [hospitals, activeHospital, hospitalId]);

  const selectedHospital = hospitals.find((h) => h.id === hospitalId) ?? hospitals[0];
  const selectedDepartment = departments.find((d) => d.id === departmentId);
  const selectedDoctor = doctors.find((d) => d.id === doctorId);

  // Sort doctors so selected doctor or Dr. Ahmed Hassan is at the very top!
  const sortedDoctors = useMemo(() => {
    return [...doctors].sort((a, b) => {
      if (doctorId) {
        if (a.id === doctorId) return -1;
        if (b.id === doctorId) return 1;
      }
      const aIsAhmed = (a.name || '').toLowerCase().includes('ahmed hassan');
      const bIsAhmed = (b.name || '').toLowerCase().includes('ahmed hassan');
      if (aIsAhmed && !bIsAhmed) return -1;
      if (!aIsAhmed && bIsAhmed) return 1;
      return 0;
    });
  }, [doctors, doctorId]);

  const displayedDoctors = useMemo(() => {
    if (!searchDoctor.trim()) return sortedDoctors;
    const q = searchDoctor.trim().toLowerCase();
    return sortedDoctors.filter(
      (d) =>
        (d.name || '').toLowerCase().includes(q) ||
        (d.department?.name && d.department.name.toLowerCase().includes(q))
    );
  }, [sortedDoctors, searchDoctor]);

  const parseSlotToTimeStr = (slot: string | null): string => {
    if (!slot) return '10:30:00';
    const clean = slot.trim();
    const ampmMatch = clean.match(/(?:(AM|PM)\s*)?(\d{1,2}):(\d{2})(?::(\d{2}))?(?:\s*(AM|PM))?/i);
    if (ampmMatch && (ampmMatch[1] || ampmMatch[5])) {
      let h = parseInt(ampmMatch[2], 10);
      const m = ampmMatch[3];
      const modifier = (ampmMatch[1] || ampmMatch[5]).toUpperCase();
      if (modifier === 'PM' && h < 12) h += 12;
      if (modifier === 'AM' && h === 12) h = 0;
      return `${String(h).padStart(2, '0')}:${m}:00`;
    }
    const isoMatch = clean.match(/^(\d{1,2}):(\d{2})(:(\d{2}))?$/);
    if (isoMatch) {
      const h = isoMatch[1].padStart(2, '0');
      const m = isoMatch[2];
      const s = isoMatch[4] || '00';
      return `${h}:${m}:${s}`;
    }
    return '10:30:00';
  };

  const createMutation = useMutation({
    mutationFn: (payload: { doctorId: string; slot: string }) => {
      if (!payload.doctorId) {
        throw new Error(isAr ? 'برجاء اختيار الطبيب أولاً' : 'Please select a doctor');
      }
      if (!payload.slot) {
        throw new Error(isAr ? 'برجاء اختيار توقيت الكشف أولاً' : 'Please select a time slot');
      }
      return appointmentsApi.create({
        doctor_id: payload.doctorId,
        date,
        start_time: parseSlotToTimeStr(payload.slot),
        booking_source: 'WEB',
      });
    },
    onSuccess: (appointment) => {
      setReviewOpen(false);
      void queryClient.invalidateQueries({ queryKey: ['appointments'] });
      toast.success(
        isAr ? 'تم تأكيد حجز الموعد بنجاح!' : 'Appointment booked successfully!',
        `${formatDate(appointment.date, lang)} · ${formatTime(appointment.start_time)}`
      );
      navigate('/appointments');
    },
    onError: (e: any) => {
      const errorMsg = getFriendlyErrorMessage(e, isAr ? 'ar' : 'en');
      toast.error(isAr ? 'فشل حجز الموعد' : 'Booking failed', errorMsg);
    },
  });

  const handleInstantSlotClick = (docId: string, slotStr: string) => {
    setDoctorId(docId);
    setSelectedSlots((prev) => ({ ...prev, [docId]: slotStr }));
    setCurrentStep(5);
    toast.success(
      isAr
        ? `تم اختيار توقيت ${formatTime(slotStr, 'ar')}. اضغط تأكيد الحجز بالأسفل للمتابعة.`
        : `Selected slot ${formatTime(slotStr, 'en')}. Click Confirm below to proceed.`
    );
  };

  const handleStepClick = (stepNum: number) => {
    setCurrentStep(stepNum);
    if (stepNum === 1) {
      document.getElementById('hospital-select')?.focus();
      document.getElementById('filter-bar')?.scrollIntoView({ behavior: 'smooth' });
    } else if (stepNum === 2) {
      document.getElementById('department-select')?.focus();
      document.getElementById('filter-bar')?.scrollIntoView({ behavior: 'smooth' });
    } else if (stepNum === 3) {
      document.getElementById('doctors-list')?.scrollIntoView({ behavior: 'smooth' });
    } else if (stepNum === 4) {
      document.getElementById('date-filter')?.focus();
      document.getElementById('date-filter')?.scrollIntoView({ behavior: 'smooth' });
    } else if (stepNum === 5) {
      if (selectedDoctor && selectedSlots[selectedDoctor.id]) {
        toast.info(isAr ? 'اضغط على زر "تأكيد الحجز الآن" بالأسفل لإتمام الحجز' : 'Click "Confirm Booking" below to complete');
      } else {
        toast.info(isAr ? 'يرجى اختيار موعد من جدول الطبيب أولاً' : 'Please select an appointment slot first');
      }
    }
  };



  return (
    <div className="space-y-6 animate-fade-in pb-16">
      {/* Top Banner & AI Assistant Help Callout */}
      <div className="flex flex-col lg:flex-row lg:items-center lg:justify-between gap-4">
        <div>
          <h1 className="text-2xl sm:text-3xl font-black text-slate-900 dark:text-white tracking-tight">
            {isAr ? 'حجز موعد كشف طبي' : 'Book an Appointment'}
          </h1>
          <p className="mt-1 text-xs sm:text-sm text-slate-500 dark:text-slate-400">
            {isAr
              ? 'اختر الطبيب المناسب والموعد الأنسب لك بدعم من الذكاء الاصطناعي.'
              : 'Find the right doctor at the right time, powered by AI.'}
          </p>
        </div>

        {/* Need Help AI Assistant Callout */}
        <div className="flex items-center justify-between gap-4 rounded-2xl border border-teal-500/30 bg-gradient-to-r from-teal-500/10 via-cyan-500/10 to-transparent p-3 sm:px-4 sm:py-2.5 backdrop-blur-xl">
          <div className="flex items-center gap-2.5">
            <span className="flex h-8 w-8 items-center justify-center rounded-xl bg-teal-500 text-slate-950 font-bold text-xs shadow-glow">
              AI
            </span>
            <div>
              <p className="text-xs font-bold text-slate-900 dark:text-white">
                {isAr ? 'تحتاج مساعدة سريعة؟' : 'Need Help?'}
              </p>
              <p className="text-[11px] text-slate-500 dark:text-slate-400">
                {isAr ? 'دع المساعد الطبي يقترح التخصص المناسب' : 'Let AI help find the right department or doctor'}
              </p>
            </div>
          </div>
          <Link to="/assistant">
            <Button size="sm" className="rounded-full bg-teal-500 text-xs font-bold text-slate-950 hover:bg-teal-400">
              {isAr ? 'استشر المساعد' : 'Ask AI Assistant'} →
            </Button>
          </Link>
        </div>
      </div>

      {/* 5-Step Stepper Progress Bar Matching Screenshot */}
      <div className="overflow-x-auto no-scrollbar rounded-2xl border border-slate-200 dark:border-white/10 bg-white/70 dark:bg-slate-900/60 p-3 shadow-xs backdrop-blur-md">
        <div className="flex items-center justify-between min-w-[540px] sm:min-w-[620px] gap-2">
          {[
            { num: 1, titleAr: 'اختيار المستشفى', titleEn: 'Select Hospital', descAr: 'حدد الفرع', descEn: 'Choose location' },
            { num: 2, titleAr: 'اختيار القسم', titleEn: 'Choose Department', descAr: 'اختر التخصص', descEn: 'Select specialty' },
            { num: 3, titleAr: 'اختيار الطبيب', titleEn: 'Find Doctor', descAr: 'قارن الأطباء', descEn: 'Compare doctors' },
            { num: 4, titleAr: 'الموعد والتوقيت', titleEn: 'Pick Date & Time', descAr: 'المواعيد المتاحة', descEn: 'View availability' },
            { num: 5, titleAr: 'تأكيد الحجز', titleEn: 'Confirm', descAr: 'مراجعة وتأكيد', descEn: 'Review & book' },
          ].map((s) => {
            const isCurrent = currentStep === s.num;
            const isCompleted = currentStep > s.num;
            return (
              <div
                key={s.num}
                onClick={() => handleStepClick(s.num)}
                className={cn(
                  'flex items-center gap-2.5 rounded-xl px-3 py-2 cursor-pointer transition-all flex-1',
                  isCurrent
                    ? 'bg-gradient-to-r from-teal-500/20 to-cyan-500/20 border border-teal-500/40 shadow-xs'
                    : 'hover:bg-slate-100 dark:hover:bg-white/5'
                )}
              >
                <span
                  className={cn(
                    'flex h-7 w-7 items-center justify-center rounded-full text-xs font-bold shrink-0',
                    isCurrent
                      ? 'bg-teal-500 text-slate-950 font-black shadow-glow'
                      : isCompleted
                      ? 'bg-emerald-500 text-white'
                      : 'bg-slate-200 dark:bg-slate-800 text-slate-500'
                  )}
                >
                  {isCompleted ? '✓' : s.num}
                </span>
                <div className="min-w-0">
                  <p className={cn('text-xs font-bold truncate', isCurrent ? 'text-teal-600 dark:text-teal-400' : 'text-slate-800 dark:text-slate-200')}>
                    {isAr ? s.titleAr : s.titleEn}
                  </p>
                  <p className="hidden sm:block text-[10px] text-slate-400 truncate">
                    {isAr ? s.descAr : s.descEn}
                  </p>
                </div>
              </div>
            );
          })}
        </div>
      </div>

      {/* Hospitals failed to load — explicit retryable error, never a silent empty dropdown */}
      {hospitalsQuery.isError && (
        <ErrorState
          title={isAr ? 'تعذر تحميل قائمة المستشفيات' : 'Could not load hospitals'}
          description={isAr ? 'لا يمكن اختيار المستشفى أو القسم الآن. تحقق من اتصالك ثم أعد المحاولة.' : 'Hospital and department selection is unavailable right now. Check your connection and try again.'}
          onRetry={() => hospitalsQuery.refetch()}
          retryLabel={isAr ? 'إعادة المحاولة' : 'Retry'}
          className="rounded-2xl border border-slate-200 dark:border-white/10 bg-white/70 dark:bg-slate-900/60"
        />
      )}

      {/* Filter Bar: Hospital, Department, Date, More Filters */}
      <div id="filter-bar" className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3 rounded-2xl border border-slate-200 dark:border-white/10 bg-white/70 dark:bg-slate-900/60 p-3 shadow-xs backdrop-blur-md">
        {/* Hospital Dropdown */}
        <div>
          <label className="block text-[11px] font-bold text-slate-500 dark:text-slate-400 mb-1">
            {isAr ? 'المستشفى' : 'Hospital'}
          </label>
          <select
            id="hospital-select"
            value={hospitalId}
            onChange={(e) => {
              setHospitalId(e.target.value);
              setDepartmentId('');
              setDoctorId('');
            }}
            className="w-full rounded-xl border border-slate-200 dark:border-white/15 bg-white dark:bg-slate-950/80 px-3 py-2 text-xs text-slate-800 dark:text-white focus:border-teal-500 focus:outline-none"
          >
            {hospitals.map((h) => (
              <option key={h.id} value={h.id}>
                {localizeHospital(h.name, t)}
              </option>
            ))}
          </select>
        </div>

        {/* Department Dropdown */}
        <div>
          <label className="block text-[11px] font-bold text-slate-500 dark:text-slate-400 mb-1">
            {isAr ? 'القسم والتخصص' : 'Department'}
          </label>
          <select
            id="department-select"
            value={departmentId}
            onChange={(e) => {
              setDepartmentId(e.target.value);
              setDoctorId('');
            }}
            className="w-full rounded-xl border border-slate-200 dark:border-white/15 bg-white dark:bg-slate-950/80 px-3 py-2 text-xs text-slate-800 dark:text-white focus:border-teal-500 focus:outline-none"
          >
            <option value="">{isAr ? 'جميع الأقسام' : 'All Departments'}</option>
            {departments.map((d) => (
              <option key={d.id} value={d.id}>
                {localizeDepartment(d.name, t)}
              </option>
            ))}
          </select>
          {departmentsQuery.isError && (
            <p className="mt-1 text-[11px] font-semibold text-red-500">
              {isAr ? 'تعذر تحميل الأقسام — أعد المحاولة' : 'Failed to load departments — try again'}
            </p>
          )}
        </div>

        {/* Date Picker */}
        <div>
          <label className="block text-[11px] font-bold text-slate-500 dark:text-slate-400 mb-1">
            {isAr ? 'التاريخ' : 'Date'}
          </label>
          <input
            id="date-filter"
            type="date"
            min={todayStr()}
            value={date}
            onChange={(e) => {
              setDate(e.target.value);
              setSelectedSlots({});
            }}
            className="w-full rounded-xl border border-slate-200 dark:border-white/15 bg-white dark:bg-slate-950/80 px-3 py-2 text-xs text-slate-800 dark:text-white focus:border-teal-500 focus:outline-none"
          />
        </div>

        {/* Filter Action */}
        <div className="flex items-end">
          <Button
            variant="secondary"
            onClick={() => toast.info(isAr ? 'جاري تفعيل الفلاتر الإضافية' : 'More filters')}
            className="w-full rounded-xl border border-slate-200 dark:border-white/15 text-xs font-semibold py-2.5"
          >
            ⚙️ {isAr ? 'فلاتر إضافية' : 'More Filters'}
          </Button>
        </div>
      </div>

      {/* Main 2-Column Responsive Layout */}
      <div className="grid gap-6 md:grid-cols-12 items-start">
        {/* Left Column (8 cols on desktop, 7 on tablet): Available Doctors List */}
        <div id="doctors-list" className="md:col-span-7 lg:col-span-8 space-y-4">
          {/* Header Bar */}
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div>
              <h2 className="text-base sm:text-lg font-bold text-slate-900 dark:text-white">
                {isAr ? 'الأطباء المتاحون' : 'Available Doctors'}
              </h2>
              <p className="text-xs text-slate-500 dark:text-slate-400">
                {isAr
                  ? `عرض ${doctors.length || 4} أطباء متاحين للحجز الفوري`
                  : `Showing ${doctors.length || 4} specialists available`}
              </p>
            </div>

            <div className="flex flex-wrap items-center gap-2">
              <div className="relative min-w-[170px] sm:min-w-[210px]">
                <IconSearch size={13} className="absolute start-3 top-1/2 -translate-y-1/2 text-slate-400" />
                <input
                  type="text"
                  value={searchDoctor}
                  onChange={(e) => setSearchDoctor(e.target.value)}
                  placeholder={isAr ? 'بحث باسم الطبيب…' : 'Search doctor…'}
                  className="w-full rounded-xl border border-slate-200 dark:border-white/15 bg-white dark:bg-slate-900 ps-8 pe-3 py-1.5 text-xs text-slate-700 dark:text-slate-300 focus:outline-none focus:border-teal-500"
                />
              </div>

              <div className="flex items-center rounded-xl border border-slate-200 dark:border-white/15 p-1 bg-white dark:bg-slate-900">
                <button
                  type="button"
                  onClick={() => setViewMode('list')}
                  className={cn('rounded-lg p-1 text-xs', viewMode === 'list' && 'bg-teal-500/20 text-teal-500 font-bold')}
                >
                  ☰
                </button>
                <button
                  type="button"
                  onClick={() => setViewMode('grid')}
                  className={cn('rounded-lg p-1 text-xs', viewMode === 'grid' && 'bg-teal-500/20 text-teal-500 font-bold')}
                >
                  ☵
                </button>
              </div>
            </div>
          </div>

          {/* Quick Department Filter Chips */}
          <div className="flex items-center gap-1.5 overflow-x-auto no-scrollbar py-1">
            <button
              type="button"
              onClick={() => setDepartmentId('')}
              className={cn(
                'shrink-0 rounded-full px-3.5 py-1.5 text-xs font-bold transition-all cursor-pointer',
                !departmentId
                  ? 'bg-teal-600 text-white shadow-xs ring-2 ring-teal-500/20'
                  : 'bg-slate-100 hover:bg-slate-200 dark:bg-slate-800/80 dark:hover:bg-slate-700 text-slate-700 dark:text-slate-300'
              )}
            >
              {isAr ? 'جميع الأقسام' : 'All Departments'}
            </button>
            {departments.map((d) => {
              const isSelected = departmentId === d.id;
              return (
                <button
                  key={d.id}
                  type="button"
                  onClick={() => setDepartmentId(d.id)}
                  className={cn(
                    'shrink-0 rounded-full px-3.5 py-1.5 text-xs font-bold transition-all cursor-pointer',
                    isSelected
                      ? 'bg-teal-600 text-white shadow-xs ring-2 ring-teal-500/20'
                      : 'bg-slate-100 hover:bg-slate-200 dark:bg-slate-800/80 dark:hover:bg-slate-700 text-slate-700 dark:text-slate-300'
                  )}
                >
                  {localizeDepartment(d.name, t)}
                </button>
              );
            })}
          </div>

          {/* Doctors List */}
          <div className="space-y-4">
            {doctorsQuery.isError ? (
              <ErrorState
                title={isAr ? 'تعذر تحميل الأطباء' : 'Could not load doctors'}
                description={isAr ? 'حدث خطأ أثناء جلب قائمة الأطباء المتاحين. أعد المحاولة.' : 'Something went wrong while fetching available doctors. Please try again.'}
                onRetry={() => doctorsQuery.refetch()}
                retryLabel={isAr ? 'إعادة المحاولة' : 'Retry'}
                className="rounded-2xl border border-slate-200 dark:border-white/10 bg-white/70 dark:bg-slate-900/60"
              />
            ) : displayedDoctors.length === 0 ? (
              <div className="rounded-2xl border border-slate-200 dark:border-white/10 bg-white/70 dark:bg-slate-900/60 p-8 text-center space-y-3">
                <div className="mx-auto h-12 w-12 rounded-full bg-teal-500/10 flex items-center justify-center text-teal-600 dark:text-teal-400">
                  <IconStethoscope size={24} />
                </div>
                <h3 className="text-sm font-bold text-slate-900 dark:text-white">
                  {isAr ? 'لا يوجد أطباء مطابقون للبحث الحالي' : 'No doctors matching current filters'}
                </h3>
                <p className="text-xs text-slate-500 dark:text-slate-400 max-w-sm mx-auto">
                  {isAr
                    ? 'جرب اختيار قسم آخر أو مسح كلمة البحث لعرض كافة الأطباء المتاحين.'
                    : 'Try selecting another department or clearing search to view all available doctors.'}
                </p>
                {(searchDoctor || departmentId) && (
                  <Button
                    variant="secondary"
                    size="sm"
                    onClick={() => {
                      setSearchDoctor('');
                      setDepartmentId('');
                    }}
                    className="rounded-xl text-xs"
                  >
                    {isAr ? 'إعادة ضبط وعرض كافة الأطباء' : 'Reset filters & show all'}
                  </Button>
                )}
              </div>
            ) : (
              displayedDoctors.map((doc: any, index: number) => {
              const docId = doc.id;
              const isSelected = doctorId === docId;

              const avatarUrl = getDoctorAvatar(doc.name, index);
              const tags = getDoctorTags(doc.department?.name, isAr);
              const ratings = getDoctorRating(index, isAr);
              const exp = getDoctorExp(index, isAr);

              return (
                <div
                  key={docId}
                  className={cn(
                    'rounded-2xl border p-4 sm:p-5 transition-all bg-white/70 dark:bg-slate-900/70 backdrop-blur-xl shadow-xs',
                    isSelected
                      ? 'border-teal-500 dark:border-teal-400 ring-2 ring-teal-500/20'
                      : 'border-slate-200 dark:border-white/10 hover:border-teal-500/40'
                  )}
                >
                  <div className="flex flex-col sm:flex-row sm:items-start gap-4">
                    {/* Doctor Avatar */}
                    <div className="relative shrink-0">
                      <img
                        src={avatarUrl}
                        alt={doc.name}
                        className="h-16 w-16 sm:h-20 sm:w-20 rounded-2xl object-cover border border-slate-200 dark:border-white/15 shadow-md"
                        onError={(e) => { (e.currentTarget as HTMLImageElement).src = '/images/doctors/dr-sarah.jpg'; }}
                      />
                    </div>

                    {/* Doctor Details */}
                    <div className="flex-1 min-w-0">
                      <div className="flex flex-wrap items-center justify-between gap-2">
                        <div>
                          <h3 className="text-sm sm:text-base font-black text-slate-900 dark:text-white">
                            {localizeDoctorFullName(doc.title, doc.name, lang)}
                          </h3>
                          <p className="text-xs text-teal-600 dark:text-teal-400 font-semibold">
                            {doc.department ? localizeDepartment(doc.department.name, t) : (isAr ? 'أخصائي أمراض القلب' : 'Cardiology Specialist')}
                          </p>
                        </div>

                        {/* Rating Badge */}
                        <div className="flex items-center gap-1 rounded-full bg-amber-500/10 px-2.5 py-0.5 text-xs font-bold text-amber-500 border border-amber-500/20">
                          <span>★</span>
                          <span>{ratings}</span>
                        </div>
                      </div>

                      {/* Meta Badges */}
                      <div className="mt-2 flex flex-wrap items-center gap-2 text-[11px] text-slate-500 dark:text-slate-400">
                        <span className="flex items-center gap-1"><IconClock size={12} className="text-teal-500" /> <span>{exp}</span></span>
                        <span>•</span>
                        <span className="flex items-center gap-1"><IconBuilding size={12} className="text-blue-500" /> <span>{selectedHospital ? localizeHospital(selectedHospital.name, t) : (isAr ? 'مستشفى القاهرة العام' : 'Cairo General Hospital')}</span></span>
                        <span>•</span>
                        <span className="flex items-center gap-1"><IconGlobe size={12} className="text-cyan-500" /> <span>{isAr ? 'يتحدث العربية والإنجليزية' : 'Speaks Arabic, English'}</span></span>
                      </div>

                      {/* Specialty Tags */}
                      <div className="mt-2.5 flex flex-wrap gap-1.5">
                        {tags.map((tag, tIdx) => (
                          <span
                            key={tIdx}
                            className="rounded-lg border border-slate-200 dark:border-white/10 bg-slate-100 dark:bg-white/5 px-2 py-0.5 text-[10px] font-medium text-slate-600 dark:text-slate-300"
                          >
                            {tag}
                          </span>
                        ))}
                      </div>

                      {/* Live Date & Time Slots Dock */}
                      <div className="mt-4 border-t border-slate-100 dark:border-white/10 pt-3">
                        <div className="flex items-center justify-between mb-2">
                          <span className="text-[11px] font-bold text-slate-700 dark:text-slate-300 flex items-center gap-1">
                            <IconClock size={13} className="text-teal-500" />
                            {formatDate(date, lang)}
                          </span>
                          <span className="text-[10px] text-teal-600 dark:text-teal-400 font-semibold">
                            {isAr ? 'اختر موعداً للحجز الفوري' : 'Pick a slot to book'}
                          </span>
                        </div>

                        <div className="flex flex-wrap gap-1.5">
                          <DoctorSlotsDock
                            docId={docId}
                            date={date}
                            selectedSlot={selectedSlots[docId]}
                            onSelect={(s) => handleInstantSlotClick(docId, s)}
                            isAr={isAr}
                          />
                        </div>
                      </div>

                      {/* Booking Action Footer - Always visible on every doctor card */}
                      <div className="mt-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3 border-t border-slate-100 dark:border-white/10 pt-3">
                        <div className="text-xs min-w-0">
                          {selectedSlots[docId] ? (
                            <div className="flex flex-wrap items-center gap-1.5 font-bold text-teal-600 dark:text-teal-400">
                              <span className="h-2 w-2 rounded-full bg-emerald-500 animate-pulse shrink-0" />
                              <span>{isAr ? 'الموعد المحدد:' : 'Selected slot:'}</span>
                              <span className="rounded-lg bg-teal-500/20 px-2.5 py-1 text-teal-800 dark:text-teal-200 font-bold text-xs inline-block">
                                {formatTime(selectedSlots[docId], lang)}
                              </span>
                            </div>
                          ) : (
                            <span className="text-[11px] text-amber-600 dark:text-amber-400 font-medium flex items-center gap-1">
                              <span>👆</span>
                              <span>{isAr ? 'برجاء النقر على الموعد المناسب لك من الأعلى' : 'Please select a time slot above'}</span>
                            </span>
                          )}
                        </div>

                        <Button
                          size="sm"
                          loading={createMutation.isPending && doctorId === docId}
                          onClick={() => {
                            const chosenSlot = selectedSlots[docId];
                            if (!chosenSlot) {
                              toast.warning(
                                isAr
                                  ? 'برجاء النقر على موعد من المواعيد المتاحة بالأعلى أولاً'
                                  : 'Please choose a time slot above first'
                              );
                              return;
                            }
                            setDoctorId(docId);
                            createMutation.mutate({ doctorId: docId, slot: chosenSlot });
                          }}
                          className={cn(
                            'min-h-11 rounded-xl text-xs font-black px-4 sm:px-5 py-2 transition-all flex items-center justify-center gap-2 active:scale-95 w-full sm:w-auto shrink-0',
                            selectedSlots[docId]
                              ? 'bg-teal-500 hover:bg-teal-400 text-slate-950 shadow-glow cursor-pointer'
                              : 'bg-slate-200 dark:bg-slate-800 text-slate-500 dark:text-slate-400 border border-slate-200 dark:border-white/10'
                          )}
                        >
                          <IconCalendarPlus size={16} className="shrink-0" />
                          <span className="truncate">
                            {selectedSlots[docId] ? (
                              isAr ? (
                                <span className="inline-flex items-center gap-1">
                                  <span>تأكيد حجز</span>
                                  <span className="font-bold mx-1">{formatTime(selectedSlots[docId], lang)}</span>
                                </span>
                              ) : (
                                `Confirm: ${formatTime(selectedSlots[docId], 'en')}`
                              )
                            ) : (
                              isAr ? 'اختر توقيت الكشف أولاً' : 'Select Time Slot First'
                            )}
                          </span>
                          <span className="shrink-0">→</span>
                        </Button>
                      </div>
                    </div>
                  </div>
                </div>
              );
            })
          )}
          </div>

          <div className="text-center pt-2">
            <Button
              variant="ghost"
              onClick={() => toast.info(isAr ? 'جاري تحميل المزيد من الأطباء' : 'Loading more doctors...')}
              className="rounded-full border border-slate-200 dark:border-white/15 px-6 text-xs font-bold text-slate-600 dark:text-slate-300"
            >
              {isAr ? 'عرض المزيد من الأطباء ▼' : 'Load More Doctors ▼'}
            </Button>
          </div>
        </div>

        {/* Right Column (4 cols on desktop, 5 on tablet): Hospital Details & Department Info */}
        <div className="md:col-span-5 lg:col-span-4 space-y-4">
          {/* Hospital Details Card Matching Screenshot */}
          <div className="rounded-3xl border border-slate-200 dark:border-white/15 bg-white/70 dark:bg-slate-900/80 p-5 shadow-xs backdrop-blur-xl">
            {/* Hospital Photo */}
            <div className="relative h-36 w-full overflow-hidden rounded-2xl">
              <img
                src="https://images.unsplash.com/photo-1587351021759-3e566b6af7cc?auto=format&fit=crop&w=600&q=80"
                alt="Cairo General Hospital"
                className="h-full w-full object-cover"
              />
              <div className="absolute inset-0 bg-gradient-to-t from-slate-950/70 to-transparent" />
              <span className="absolute top-2.5 start-2.5 rounded-full bg-emerald-500/90 px-2.5 py-0.5 text-[10px] font-black text-white shadow-sm">
                {isAr ? 'مستشفى معتمد ✓' : 'Verified Hospital ✓'}
              </span>
            </div>

            {/* Hospital Info */}
            <div className="mt-4">
              <h3 className="text-base font-black text-slate-900 dark:text-white">
                {selectedHospital ? localizeHospital(selectedHospital.name, t) : (isAr ? 'مستشفى القاهرة العام' : 'Cairo General Hospital')}
              </h3>
              <div className="mt-1 flex items-center justify-between text-xs text-slate-500 dark:text-slate-400">
                <span className="flex items-center gap-1 text-amber-500 font-bold">
                  ★ 4.6 <span className="font-normal text-slate-400">({isAr ? '1,248 تقييم' : '1,248 reviews'})</span>
                </span>
                <span className="flex items-center gap-1"><IconMapPin size={12} className="text-rose-500" /> <span>{isAr ? '2.3 كم' : '2.3 km'}</span></span>
              </div>

              <p className="mt-2 text-xs text-slate-600 dark:text-slate-300 flex items-center justify-between">
                <span>{isAr ? '123 شارع التحرير، القاهرة، مصر' : '123 El Tahrir Street, Cairo, Egypt'}</span>
                <button
                  type="button"
                  onClick={() => toast.info(isAr ? 'جاري فتح الخريطة...' : 'Opening map...')}
                  className="font-bold text-teal-600 dark:text-teal-400 hover:underline"
                >
                  {isAr ? 'الموقع' : 'View on Map'}
                </button>
              </p>

              {/* Amenities Badges */}
              <div className="mt-3.5 grid grid-cols-2 gap-2 text-[10px]">
                <div className="flex items-center gap-2 rounded-xl border border-slate-100 dark:border-white/10 bg-slate-50 dark:bg-white/5 p-2 text-slate-700 dark:text-slate-300">
                  <IconAlertTriangle size={15} className="text-rose-500" />
                  <span>{isAr ? 'طوارئ 24/7' : 'Emergency 24/7'}</span>
                </div>
                <div className="flex items-center gap-2 rounded-xl border border-slate-100 dark:border-white/10 bg-slate-50 dark:bg-white/5 p-2 text-slate-700 dark:text-slate-300">
                  <IconBuilding size={15} className="text-teal-500" />
                  <span>{isAr ? 'مواقف سيارات' : 'Parking Available'}</span>
                </div>
                <div className="flex items-center gap-2 rounded-xl border border-slate-100 dark:border-white/10 bg-slate-50 dark:bg-white/5 p-2 text-slate-700 dark:text-slate-300">
                  <IconGlobe size={15} className="text-blue-500" />
                  <span>{isAr ? 'قريب من المترو' : 'Metro Nearby'}</span>
                </div>
                <div className="flex items-center gap-2 rounded-xl border border-slate-100 dark:border-white/10 bg-slate-50 dark:bg-white/5 p-2 text-slate-700 dark:text-slate-300">
                  <IconHeart size={15} className="text-purple-500" />
                  <span>{isAr ? 'تجهيزات خاصة' : 'Wheelchair Accessible'}</span>
                </div>
              </div>

              {/* Interactive Mini Map Preview */}
              <div className="mt-4 overflow-hidden rounded-2xl border border-slate-200 dark:border-white/10 bg-slate-900/60 p-3 text-center">
                <div className="h-20 w-full rounded-xl bg-gradient-to-tr from-cyan-900/40 via-teal-900/30 to-blue-900/40 flex items-center justify-center relative">
                  <IconMapPin size={26} className="text-teal-400 animate-bounce" />
                  <span className="absolute bottom-1.5 text-[10px] text-teal-300 font-bold">
                    {isAr ? 'مستشفى القاهرة العام • عيادة ب' : 'Cairo General Hospital • Clinic B'}
                  </span>
                </div>
                <button
                  type="button"
                  onClick={() => toast.info(isAr ? 'جاري التوجيه إلى Google Maps...' : 'Opening in Google Maps...')}
                  className="mt-2.5 w-full rounded-xl border border-teal-500/40 bg-teal-500/10 py-1.5 text-xs font-bold text-teal-600 dark:text-teal-400 hover:bg-teal-500/20 transition-all"
                >
                  {isAr ? 'فتح في خرائط جوجل' : 'Open in Maps'} ↗
                </button>
              </div>
            </div>
          </div>

          {/* Department Information Card Matching Screenshot */}
          <div className="rounded-3xl border border-slate-200 dark:border-white/15 bg-white/70 dark:bg-slate-900/80 p-5 shadow-xs backdrop-blur-xl">
            <div className="flex items-center gap-2.5">
              <span className="flex h-8 w-8 items-center justify-center rounded-xl bg-rose-500/20 text-rose-500 shadow-sm">
                <IconHeart size={18} />
              </span>
              <div>
                <p className="text-[10px] uppercase font-bold text-slate-400">
                  {isAr ? 'معلومات القسم' : 'Department Information'}
                </p>
                <h4 className="text-sm font-black text-slate-900 dark:text-white">
                  {selectedDepartment ? localizeDepartment(selectedDepartment.name, t) : (isAr ? 'أمراض القلب' : 'Cardiology')}
                </h4>
              </div>
            </div>

            <p className="mt-2.5 text-xs text-slate-600 dark:text-slate-300 leading-relaxed">
              {isAr
                ? 'تشخيص وعلاج أمراض القلب والأوعية الدموية وقسطرة الشرايين بأحدث الأجهزة السريرية.'
                : 'Diagnosis and treatment of heart diseases and cardiovascular conditions.'}
            </p>

            {/* Department Quick Stats */}
            <div className="mt-3.5 grid grid-cols-3 gap-1.5 border-t border-b border-slate-100 dark:border-white/10 py-3 text-center">
              <div>
                <p className="text-xs font-black text-slate-900 dark:text-white">12</p>
                <p className="text-[10px] text-slate-400">{isAr ? 'أطباء' : 'Doctors'}</p>
              </div>
              <div>
                <p className="text-xs font-black text-slate-900 dark:text-white">5</p>
                <p className="text-[10px] text-slate-400">{isAr ? 'عيادات' : 'Clinics'}</p>
              </div>
              <div>
                <p className="text-xs font-black text-teal-600 dark:text-teal-400">200+</p>
                <p className="text-[10px] text-slate-400">{isAr ? 'مريض/يوم' : 'Patients/Day'}</p>
              </div>
            </div>

            {/* Common Services Pills */}
            <div className="mt-3.5">
              <p className="text-[11px] font-bold text-slate-500 dark:text-slate-400 mb-2">
                {isAr ? 'الخدمات الشائعة بالقسم' : 'Common Services'}
              </p>
              <div className="grid grid-cols-2 gap-1.5 text-[10px]">
                <span className="rounded-xl border border-slate-100 dark:border-white/10 bg-slate-50 dark:bg-white/5 p-2 text-slate-700 dark:text-slate-300 flex items-center gap-1.5">
                  <IconZap size={13} className="text-amber-500" />
                  <span>{isAr ? 'تخطيط القلب (ECG)' : 'ECG'}</span>
                </span>
                <span className="rounded-xl border border-slate-100 dark:border-white/10 bg-slate-50 dark:bg-white/5 p-2 text-slate-700 dark:text-slate-300 flex items-center gap-1.5">
                  <IconCpu size={13} className="text-cyan-500" />
                  <span>{isAr ? 'إيكو القلب' : 'Echocardiogram'}</span>
                </span>
                <span className="rounded-xl border border-slate-100 dark:border-white/10 bg-slate-50 dark:bg-white/5 p-2 text-slate-700 dark:text-slate-300 flex items-center gap-1.5">
                  <IconActivity size={13} className="text-teal-500" />
                  <span>{isAr ? 'رسم قلب بالمجهود' : 'Stress Test'}</span>
                </span>
                <span className="rounded-xl border border-slate-100 dark:border-white/10 bg-slate-50 dark:bg-white/5 p-2 text-slate-700 dark:text-slate-300 flex items-center gap-1.5">
                  <IconStethoscope size={13} className="text-blue-500" />
                  <span>{isAr ? 'استشارة متخصصة' : 'Cardiac Consultation'}</span>
                </span>
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* Sticky Bottom Floating Booking Confirmation Bar */}
      {selectedDoctor && selectedSlots[selectedDoctor.id] && (
        <div className="fixed bottom-20 md:bottom-6 inset-x-0 z-40 flex justify-center px-4 pointer-events-none lg:ps-60 animate-fade-in-up">
          <div className="pointer-events-auto flex items-center justify-between gap-3 sm:gap-4 rounded-2xl border border-teal-500/40 bg-slate-900/95 p-3 sm:p-3.5 shadow-2xl backdrop-blur-xl text-white w-full max-w-xl">
            <div className="flex items-center gap-2.5 min-w-0">
              <span className="h-3 w-3 rounded-full bg-emerald-400 animate-pulse shrink-0" />
              <div className="min-w-0">
                <p className="text-xs sm:text-sm font-black truncate">
                  {localizeDoctorFullName(selectedDoctor.title, selectedDoctor.name, lang)}
                </p>
                <p className="text-[10px] sm:text-xs text-teal-400 font-mono flex items-center gap-1.5 truncate">
                  <span>{formatDate(date, lang)}</span>
                  <span>•</span>
                  <span>{formatTime(selectedSlots[selectedDoctor.id], lang)}</span>
                </p>
              </div>
            </div>
            <Button
              size="sm"
              onClick={() => setReviewOpen(true)}
              className="rounded-xl bg-teal-500 px-3.5 sm:px-5 py-2 sm:py-2.5 text-xs font-black text-slate-950 hover:bg-teal-400 shadow-glow active:scale-95 transition-all shrink-0 cursor-pointer whitespace-nowrap"
            >
              {isAr ? 'مراجعة وتأكيد الحجز' : 'Review & Confirm'} →
            </Button>
          </div>
        </div>
      )}

      {/* Booking Review & Confirmation Dialog */}
      {selectedDoctor && selectedSlots[selectedDoctor.id] && (
        <Dialog
          open={reviewOpen}
          onClose={() => setReviewOpen(false)}
          title={isAr ? 'مراجعة وتأكيد حجز الموعد' : 'Review & Confirm Appointment'}
          description={isAr ? 'يرجى مراجعة تفاصيل الكشف الطبي قبل التأكيد النهائي' : 'Please review your consultation details before final confirmation'}
          size="md"
        >
          <div className="space-y-4 py-2">
            {/* Doctor details card */}
            <div className="flex items-center gap-3.5 rounded-2xl border border-slate-200/80 dark:border-white/10 bg-slate-50/80 dark:bg-slate-900/60 p-3.5">
              <img
                src={getDoctorAvatar(selectedDoctor.name)}
                alt={selectedDoctor.name}
                className="h-14 w-14 rounded-2xl object-cover ring-2 ring-teal-500/30 shrink-0"
              />
              <div className="min-w-0 flex-1">
                <h4 className="text-sm font-black text-slate-900 dark:text-white truncate">
                  {localizeDoctorFullName(selectedDoctor.title, selectedDoctor.name, lang)}
                </h4>
                <p className="text-xs font-semibold text-teal-600 dark:text-teal-400 truncate mt-0.5">
                  {selectedDepartment ? localizeDepartment(selectedDepartment.name, t) : (isAr ? 'العيادة التخصصية' : 'Clinic')}
                </p>
                <p className="text-[11px] text-slate-400 truncate mt-0.5">
                  {selectedHospital ? localizeHospital(selectedHospital.name, t) : ''}
                </p>
              </div>
            </div>

            {/* Date and Time Ticket */}
            <div className="rounded-2xl border border-teal-500/30 bg-teal-50/50 dark:bg-teal-950/30 p-3.5 space-y-2">
              <div className="flex items-center justify-between text-xs">
                <span className="text-slate-500 dark:text-slate-400 font-medium">
                  {isAr ? 'تاريخ الكشف:' : 'Date:'}
                </span>
                <span className="font-bold text-slate-900 dark:text-white">
                  {formatDate(date, lang)}
                </span>
              </div>
              <div className="flex items-center justify-between text-xs">
                <span className="text-slate-500 dark:text-slate-400 font-medium">
                  {isAr ? 'التوقيت المحدد:' : 'Time Slot:'}
                </span>
                <span className="font-bold text-teal-600 dark:text-teal-400 text-sm">
                  {formatTime(selectedSlots[selectedDoctor.id], lang)}
                </span>
              </div>
            </div>

            {/* Reassurance note */}
            <div className="flex items-center gap-2 text-[11px] text-slate-500 dark:text-slate-400">
              <IconShield size={14} className="text-teal-500 shrink-0" />
              <span>
                {isAr
                  ? 'حجزك فوري ومؤكد في جدول العيادة، ويمكنك إلغاؤه في أي وقت من حسابك.'
                  : 'Instant confirmed booking in clinic schedule. You can cancel at any time.'}
              </span>
            </div>

            {/* Actions */}
            <div className="flex items-center gap-2.5 pt-2">
              <Button
                size="sm"
                loading={createMutation.isPending}
                onClick={() =>
                  createMutation.mutate({
                    doctorId: selectedDoctor.id,
                    slot: selectedSlots[selectedDoctor.id],
                  })
                }
                className="flex-1 rounded-xl bg-teal-500 py-2.5 text-xs font-black text-slate-950 hover:bg-teal-400 shadow-glow"
              >
                ✓ {isAr ? 'تأكيد الحجز النهائي' : 'Confirm Appointment'}
              </Button>
              <Button
                size="sm"
                variant="secondary"
                disabled={createMutation.isPending}
                onClick={() => setReviewOpen(false)}
                className="rounded-xl text-xs py-2.5"
              >
                {isAr ? 'تعديل' : 'Modify'}
              </Button>
            </div>
          </div>
        </Dialog>
      )}
    </div>
  );
}
