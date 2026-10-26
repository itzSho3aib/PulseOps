import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { appointmentsApi } from '@/api/appointments';
import { departmentsApi } from '@/api/departments';
import { doctorsApi } from '@/api/doctors';
import { patientsApi, type PatientRecord } from '@/api/patients';
import { PageHeader } from '@/components/PageHeader';
import { SlotPicker } from '@/components/SlotPicker';
import { Alert } from '@/components/ui/Alert';
import { Button } from '@/components/ui/Button';
import { Card, CardContent } from '@/components/ui/Card';
import { Input, Select } from '@/components/ui/Input';
import { useToast } from '@/components/ui/Toast';
import { useAuth } from '@/auth/AuthContext';
import { useDebounce } from '@/hooks/useDebounce';
import { useT, useLang } from '@/i18n';
import { formatDate, localizeDepartment, localizeDoctorFullName } from '@/i18n/helpers';
import { getFriendlyErrorMessage } from '@/lib/apiErrors';
import { formatTime, todayStr, cn } from '@/lib/utils';
import { IconCheck, IconSearch, IconUser, IconUserPlus } from '@/components/ui/icons';

export default function NewAppointmentPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const { activeHospital } = useAuth();
  const toast = useToast();
  const navigate = useNavigate();
  const queryClient = useQueryClient();

  const hospitalId = activeHospital?.id ?? '';
  const [departmentId, setDepartmentId] = useState('');
  const [doctorId, setDoctorId] = useState('');
  const [date, setDate] = useState(todayStr());
  const [slot, setSlot] = useState<string | null>(null);

  // Patient Picker State
  const [selectedPatient, setSelectedPatient] = useState<PatientRecord | null>(null);
  const [searchQuery, setSearchQuery] = useState('');
  const [isSearching, setIsSearching] = useState(false);
  const [showManualUuid, setShowManualUuid] = useState(false);
  const [manualUuid, setManualUuid] = useState('');
  const debouncedSearch = useDebounce(searchQuery, 300);

  // Quick Register Patient State
  const [showQuickAdd, setShowQuickAdd] = useState(false);
  const [quickName, setQuickName] = useState('');
  const [quickPhone, setQuickPhone] = useState('');

  const departmentsQuery = useQuery({
    queryKey: ['departments', hospitalId],
    queryFn: () => departmentsApi.list(hospitalId),
    enabled: Boolean(hospitalId),
  });

  const doctorsQuery = useQuery({
    queryKey: ['doctors', 'new-appt', hospitalId, departmentId],
    queryFn: () => doctorsApi.list({ hospital_id: hospitalId, department_id: departmentId, page_size: 50 }),
    enabled: Boolean(hospitalId) && Boolean(departmentId),
  });

  const patientsQuery = useQuery({
    queryKey: ['patients', 'search', debouncedSearch],
    queryFn: () => patientsApi.search(debouncedSearch.trim() || undefined),
    enabled: isSearching,
  });

  const quickPatientMutation = useMutation({
    mutationFn: () => patientsApi.create({ name: quickName.trim(), phone: quickPhone.trim() || undefined }),
    onSuccess: (newPatient) => {
      setSelectedPatient(newPatient);
      setShowQuickAdd(false);
      setQuickName('');
      setQuickPhone('');
      toast.success(isAr ? 'تم تسجيل المريض واختياره' : 'Patient registered and selected');
    },
    onError: (e) => toast.error(isAr ? 'فشل تسجيل المريض' : 'Registration failed', getFriendlyErrorMessage(e, isAr ? 'ar' : 'en')),
  });

  const createMutation = useMutation({
    mutationFn: () => {
      const pId = selectedPatient?.id || (showManualUuid ? manualUuid.trim() : '');
      return appointmentsApi.create({
        doctor_id: doctorId,
        date,
        start_time: slot ?? '',
        patient_id: pId || undefined,
        booking_source: 'RECEPTION',
      });
    },
    onSuccess: (a) => {
      void queryClient.invalidateQueries({ queryKey: ['appointments'] });
      toast.success(
        t('reception.appointmentCreated'),
        `${a.patient?.name ?? selectedPatient?.name ?? t('common.patient')} — ${formatDate(a.date, lang)} ${formatTime(a.start_time)}`
      );
      navigate('/');
    },
    onError: (e) => toast.error(t('patient.bookingFailed'), getFriendlyErrorMessage(e, isAr ? 'ar' : 'en')),
  });

  const doctors = (doctorsQuery.data?.items ?? []).filter((d) => d.is_active);
  const patientSearchResults = patientsQuery.data?.items ?? [];
  const effectivePatientId = selectedPatient?.id || (showManualUuid ? manualUuid.trim() : '');

  return (
    <div className="mx-auto max-w-3xl space-y-6 animate-fade-in pb-16">
      <PageHeader
        title={t('nav.newAppointment')}
        description={t('reception.onBehalfDesc')}
      />

      <Card>
        <CardContent className="space-y-6 pt-6">
          {!hospitalId && (
            <Alert variant="warning">{t('reception.noActiveHospital')}</Alert>
          )}

          {/* 1. Patient Selection (Search Picker) */}
          <div className="space-y-2.5 rounded-2xl border border-slate-200 dark:border-white/10 bg-slate-50/60 dark:bg-slate-900/40 p-4">
            <div className="flex items-center justify-between">
              <label className="text-xs font-bold text-slate-800 dark:text-slate-200 flex items-center gap-1.5">
                <IconUser size={15} className="text-teal-500" />
                <span>{isAr ? 'المريض المستفيد' : 'Patient'}</span>
                <span className="text-rose-500">*</span>
              </label>

              {!selectedPatient && (
                <button
                  type="button"
                  onClick={() => setShowQuickAdd(!showQuickAdd)}
                  className="text-xs font-bold text-teal-600 dark:text-teal-400 hover:underline flex items-center gap-1"
                >
                  <IconUserPlus size={13} />
                  <span>{showQuickAdd ? (isAr ? 'إلغاء' : 'Cancel') : (isAr ? '+ تسجيل مريض جديد' : '+ Register New Patient')}</span>
                </button>
              )}
            </div>

            {/* Quick Add New Patient Inline Form */}
            {showQuickAdd && !selectedPatient && (
              <div className="rounded-xl border border-teal-500/30 bg-teal-50/30 dark:bg-teal-950/20 p-3 space-y-3">
                <p className="text-xs font-bold text-teal-700 dark:text-teal-300">
                  {isAr ? 'بيانات المريض الجديد (تسجيل فوري)' : 'Quick Register Patient'}
                </p>
                <div className="grid gap-2 sm:grid-cols-2">
                  <Input
                    label={isAr ? 'اسم المريض بالكامل' : 'Full Name'}
                    placeholder={isAr ? 'مثال: أحمد عبد الله' : 'e.g. John Doe'}
                    value={quickName}
                    onChange={(e) => setQuickName(e.target.value)}
                    required
                  />
                  <Input
                    label={isAr ? 'رقم الهاتف' : 'Phone Number'}
                    placeholder="01xxxxxxxxx"
                    value={quickPhone}
                    onChange={(e) => setQuickPhone(e.target.value)}
                  />
                </div>
                <div className="flex justify-end gap-2">
                  <Button
                    size="sm"
                    variant="secondary"
                    onClick={() => setShowQuickAdd(false)}
                  >
                    {isAr ? 'إلغاء' : 'Cancel'}
                  </Button>
                  <Button
                    size="sm"
                    onClick={() => quickPatientMutation.mutate()}
                    loading={quickPatientMutation.isPending}
                    disabled={!quickName.trim()}
                  >
                    {isAr ? 'حفظ واختيار' : 'Save & Select'}
                  </Button>
                </div>
              </div>
            )}

            {/* Selected Patient Mini Card */}
            {selectedPatient ? (
              <div className="flex items-center justify-between gap-2 rounded-xl border border-teal-500/40 bg-teal-50/50 p-3 dark:bg-teal-950/40">
                <div className="flex min-w-0 items-center gap-3">
                  <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-teal-500 text-sm font-bold text-slate-950">
                    {selectedPatient.name.slice(0, 2).toUpperCase()}
                  </div>
                  <div className="min-w-0">
                    <h4 className="flex items-center gap-1.5 text-sm font-black text-slate-900 dark:text-white">
                      <span className="truncate" dir="auto">{selectedPatient.name}</span>
                      <IconCheck size={14} className="shrink-0 text-emerald-500" />
                    </h4>
                    <p className="truncate text-xs text-slate-500 dark:text-slate-400">
                      <span dir="auto">
                        {selectedPatient.phone || selectedPatient.email}
                        {selectedPatient.insurance_provider && ` • ${selectedPatient.insurance_provider}`}
                      </span>
                      {` • ${selectedPatient.id.slice(0, 8).toUpperCase()}`}
                    </p>
                  </div>
                </div>
                <Button
                  size="sm"
                  variant="subtle"
                  onClick={() => setSelectedPatient(null)}
                  className="min-h-11 shrink-0 text-xs text-rose-500 hover:bg-rose-50 hover:text-rose-600 dark:hover:bg-rose-950/30"
                >
                  {isAr ? '✕ تغيير المريض' : '✕ Change'}
                </Button>
              </div>
            ) : !showQuickAdd && (
              <div className="relative">
                <div className="relative">
                  <Input
                    placeholder={isAr ? 'ابحث بالاسم أو رقم الهاتف أو البريد...' : 'Search by name, phone, or email...'}
                    value={searchQuery}
                    onChange={(e) => {
                      setSearchQuery(e.target.value);
                      setIsSearching(true);
                    }}
                    onFocus={() => setIsSearching(true)}
                  />
                  <IconSearch size={16} className="absolute end-3 top-3 text-slate-400 pointer-events-none" />
                </div>

                {/* Dropdown Suggestions */}
                {isSearching && (
                  <>
                    {/* Outside-click catcher that closes the suggestions */}
                    <div
                      aria-hidden="true"
                      onClick={() => setIsSearching(false)}
                      className="fixed inset-0 z-20"
                    />
                    <div className="absolute inset-x-0 top-full z-30 mt-1.5 max-h-56 space-y-1 overflow-y-auto rounded-xl border border-slate-200 bg-white p-1.5 shadow-xl dark:border-white/10 dark:bg-slate-900">
                      {patientsQuery.isError ? (
                        <div className="p-3 text-center text-xs text-slate-400">
                          {isAr ? 'تعذر البحث. حاول مرة أخرى.' : 'Search failed. Please try again.'}
                        </div>
                      ) : patientsQuery.isLoading || debouncedSearch.trim() !== searchQuery ? (
                        <div className="p-3 text-center text-xs text-slate-400">
                          {isAr ? 'جاري البحث في سجل المرضى...' : 'Searching patient directory...'}
                        </div>
                      ) : patientSearchResults.length > 0 ? (
                        patientSearchResults.map((p) => (
                          <button
                            key={p.id}
                            type="button"
                            onClick={() => {
                              setSelectedPatient(p);
                              setIsSearching(false);
                              setSearchQuery('');
                            }}
                            aria-label={
                              isAr
                                ? `اختيار المريض ${p.name}${p.phone ? ` — ${p.phone}` : ''}`
                                : `Select patient ${p.name}${p.phone ? ` — ${p.phone}` : ''}`
                            }
                            className="flex min-h-11 w-full cursor-pointer items-center justify-between gap-2 rounded-lg p-2 text-start transition-all hover:bg-teal-50 active:scale-[0.99] dark:hover:bg-teal-950/30"
                          >
                            <span className="min-w-0">
                              <span className="block truncate text-xs font-bold text-slate-900 dark:text-white" dir="auto">
                                {p.name}
                              </span>
                              <span className="block truncate text-[11px] text-slate-500 dark:text-slate-400">
                                {p.phone || p.email || '—'}
                                {p.date_of_birth && ` • ${p.date_of_birth}`}
                              </span>
                            </span>
                            <span className="flex shrink-0 flex-col items-end gap-0.5">
                              <span className="font-mono text-[10px] font-bold text-slate-400 dark:text-slate-500">
                                {p.id.slice(0, 8).toUpperCase()}
                              </span>
                              <span className="rounded-md bg-teal-500/10 px-2 py-0.5 text-[10px] font-bold text-teal-600 dark:text-teal-400">
                                {isAr ? 'اختيار' : 'Select'}
                              </span>
                            </span>
                          </button>
                        ))
                      ) : (
                        <div className="p-3 text-center text-xs text-slate-400">
                          {isAr ? 'لم يتم العثور على مريض بهذا الاسم.' : 'No patients found.'}{' '}
                          <button
                            type="button"
                            onClick={() => {
                              setShowQuickAdd(true);
                              setQuickName(searchQuery);
                              setIsSearching(false);
                            }}
                            className="font-bold text-teal-600 hover:underline dark:text-teal-400"
                          >
                            {isAr ? 'تسجيله الآن؟' : 'Register now?'}
                          </button>
                        </div>
                      )}
                    </div>
                  </>
                )}

                {/* Collapsible Manual UUID Fallback for Power Users */}
                <div className="mt-1 flex items-center justify-between text-[11px]">
                  <button
                    type="button"
                    onClick={() => setShowManualUuid(!showManualUuid)}
                    className="text-slate-400 hover:text-slate-600 dark:hover:text-slate-200 underline"
                  >
                    {showManualUuid ? (isAr ? 'إخفاء الإدخال المباشر' : 'Hide manual entry') : (isAr ? 'لصق معرّف مريض يدوي (UUID)' : 'Paste manual UUID')}
                  </button>
                </div>
                {showManualUuid && (
                  <div className="mt-2">
                    <Input
                      label={t('reception.patientId')}
                      value={manualUuid}
                      onChange={(e) => setManualUuid(e.target.value)}
                      placeholder="e.g. 3fa85f64-5717-4562-b3fc-2c963f66afa6"
                      hint={t('reception.patientIdHint')}
                    />
                  </div>
                )}
              </div>
            )}
          </div>

          {/* 2. Department & Doctor Pickers */}
          <div className="grid gap-4 sm:grid-cols-2">
            <Select
              label={t('common.department')}
              required
              value={departmentId}
              onChange={(e) => {
                setDepartmentId(e.target.value);
                setDoctorId('');
                setSlot(null);
              }}
              placeholder={t('reception.selectDepartment')}
            >
              {(departmentsQuery.data ?? []).map((d) => (
                <option key={d.id} value={d.id}>
                  {localizeDepartment(d.name, t)}
                </option>
              ))}
            </Select>

            <Select
              label={t('common.doctor')}
              required
              value={doctorId}
              onChange={(e) => {
                setDoctorId(e.target.value);
                setSlot(null);
              }}
              placeholder={t('reception.selectDoctor')}
              disabled={!departmentId}
            >
              {doctors.map((d) => (
                <option key={d.id} value={d.id}>
                  {localizeDoctorFullName(d.title, d.name, lang)}
                </option>
              ))}
            </Select>
          </div>

          {/* 3. Date & Available Slots Picker */}
          <div className="space-y-4">
            <div className="max-w-xs">
              <Input
                label={t('common.date')}
                type="date"
                required
                min={todayStr()}
                value={date}
                onChange={(e) => {
                  setDate(e.target.value);
                  setSlot(null);
                }}
              />
            </div>

            {doctorId && (
              <div className="rounded-2xl border border-slate-200 dark:border-white/10 bg-slate-50/40 dark:bg-slate-900/30 p-4">
                <SlotPicker doctorId={doctorId} date={date} value={slot} onChange={setSlot} />
              </div>
            )}
          </div>

          {/* Submit Action */}
          <div className="flex justify-end border-t border-slate-100 dark:border-slate-800 pt-4">
            <Button
              onClick={() => createMutation.mutate()}
              loading={createMutation.isPending}
              disabled={!doctorId || !slot || !effectivePatientId || !hospitalId}
              className="rounded-xl px-6 font-bold"
            >
              {t('reception.createAppointment')}
            </Button>
          </div>
        </CardContent>
      </Card>
    </div>
  );
}
