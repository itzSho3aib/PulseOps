import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useEffect, useState } from 'react';
import { hospitalsApi } from '@/api/hospitals';
import { PageHeader } from '@/components/PageHeader';
import { Alert } from '@/components/ui/Alert';
import { Button } from '@/components/ui/Button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/Card';
import { ErrorState } from '@/components/ui/ErrorState';
import { Input } from '@/components/ui/Input';
import { Skeleton } from '@/components/ui/Skeleton';
import { useAuth } from '@/auth/AuthContext';
import { useT, useLang } from '@/i18n';
import { useToast } from '@/components/ui/Toast';

interface SettingsForm {
  name: string;
  address: string;
  city: string;
  country: string;
  phone: string;
  email: string;
  emergency_contact_phone: string;
  reminder_hours: string;
  checkin_window_minutes: string;
  walkin_enabled: boolean;
}

export default function HospitalSettingsPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const { activeHospital } = useAuth();
  const toast = useToast();
  const queryClient = useQueryClient();
  const hospitalId = activeHospital?.id ?? '';

  const detailQuery = useQuery({
    queryKey: ['hospital', hospitalId],
    queryFn: () => hospitalsApi.get(hospitalId),
    enabled: Boolean(hospitalId),
  });

  const [form, setForm] = useState<SettingsForm | null>(null);

  useEffect(() => {
    const h = detailQuery.data;
    if (!h) return;
    setForm({
      name: h.name,
      address: h.address ?? '',
      city: h.city ?? '',
      country: h.country ?? '',
      phone: h.phone ?? '',
      email: h.email ?? '',
      emergency_contact_phone: h.settings?.emergency_contact_phone ?? '',
      reminder_hours: String(h.settings?.reminder_hours ?? 2),
      checkin_window_minutes: String(h.settings?.checkin_window_minutes ?? 120),
      walkin_enabled: h.settings?.walkin_enabled ?? true,
    });
  }, [detailQuery.data]);

  const saveMutation = useMutation({
    mutationFn: () => {
      if (!form) throw new Error('Form not ready');
      return hospitalsApi.update(hospitalId, {
        name: form.name.trim(),
        address: form.address || null,
        city: form.city || null,
        country: form.country || null,
        phone: form.phone || null,
        email: form.email || null,
        settings: {
          emergency_contact_phone: form.emergency_contact_phone || null,
          reminder_hours: Number(form.reminder_hours) || 2,
          checkin_window_minutes: Number(form.checkin_window_minutes) || 120,
          walkin_enabled: form.walkin_enabled,
        },
      });
    },
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['hospital', hospitalId] });
      void queryClient.invalidateQueries({ queryKey: ['hospitals'] });
      toast.success(t('admin.settingsSaved'));
    },
    onError: (e) => toast.error(t('admin.saveFailed'), e instanceof Error ? e.message : undefined),
  });

  const set = <K extends keyof SettingsForm>(key: K, value: SettingsForm[K]) =>
    setForm((f) => (f ? { ...f, [key]: value } : f));

  if (!hospitalId) {
    return (
      <div>
        <PageHeader title={t('nav.hospitalSettings')} />
        <Alert variant="warning">{t('admin.noActiveHospitalSwitcher')}</Alert>
      </div>
    );
  }

  return (
    <div className="mx-auto max-w-4xl space-y-6">
      <PageHeader
        title={t('nav.hospitalSettings')}
        description={activeHospital ? (isAr ? `إدارة وتخصيص إعدادات ${activeHospital.name}` : `Manage and customize settings for ${activeHospital.name}`) : undefined}
      />

      {detailQuery.isError ? (
        <ErrorState
          title={isAr ? 'تعذر تحميل الإعدادات' : 'Failed to load settings'}
          description={detailQuery.error instanceof Error ? detailQuery.error.message : undefined}
          onRetry={() => detailQuery.refetch()}
          retryLabel={t('common.retry')}
        />
      ) : detailQuery.isLoading || !form ? (
        <Skeleton className="h-96 rounded-2xl" />
      ) : (
        <>
          {/* Active Hospital Facility Pill Card */}
          <div className="rounded-2xl border border-teal-500/20 bg-teal-50/50 dark:bg-teal-950/20 p-5 backdrop-blur-xl flex flex-wrap items-center justify-between gap-4">
            <div className="flex items-center gap-3.5">
              <div className="flex h-12 w-12 items-center justify-center rounded-2xl bg-teal-600 text-white font-bold text-lg shadow-xs">
                {(form.name || 'H').slice(0, 2).toUpperCase()}
              </div>
              <div>
                <h3 className="text-base font-bold text-slate-900 dark:text-white">{form.name}</h3>
                <p className="text-xs text-slate-500 dark:text-slate-400">
                  {form.city ? `${form.city}, ` : ''}{form.country || ''} • {form.phone || (isAr ? 'لا يوجد رقم هاتف' : 'No phone')}
                </p>
              </div>
            </div>
            <div className="flex items-center gap-2">
              <span className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-xl bg-teal-100/80 dark:bg-teal-900/40 text-teal-800 dark:text-teal-300 text-xs font-bold">
                <span className="h-2 w-2 rounded-full bg-teal-500 animate-pulse" />
                {isAr ? 'المنشأة نشطة' : 'Facility Active'}
              </span>
            </div>
          </div>

          {/* Section 1: Facility Information */}
          <Card className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl">
            <CardHeader>
              <CardTitle className="text-base font-bold text-slate-900 dark:text-white">{t('admin.general')}</CardTitle>
              <p className="text-xs text-slate-500 dark:text-slate-400 mt-0.5">{isAr ? 'البيانات الأساسية للمستشفى، العنوان، ومعلومات التواصل' : 'Hospital basic info, address, and primary contact'}</p>
            </CardHeader>
            <CardContent className="space-y-4">
              <div className="grid gap-4 sm:grid-cols-2">
                <Input label={t('common.name')} required value={form.name} onChange={(e) => set('name', e.target.value)} />
                <Input label={t('common.city')} value={form.city} onChange={(e) => set('city', e.target.value)} />
                <Input label={t('common.country')} value={form.country} onChange={(e) => set('country', e.target.value)} />
                <Input label={t('common.phone')} value={form.phone} onChange={(e) => set('phone', e.target.value)} />
                <Input label={t('common.email')} type="email" value={form.email} onChange={(e) => set('email', e.target.value)} />
              </div>
              <Input label={t('common.address')} value={form.address} onChange={(e) => set('address', e.target.value)} />
            </CardContent>
          </Card>

          {/* Section 2: Clinical Operations & Queue Rules */}
          <Card className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl">
            <CardHeader>
              <CardTitle className="text-base font-bold text-slate-900 dark:text-white">{t('admin.operations')}</CardTitle>
              <p className="text-xs text-slate-500 dark:text-slate-400 mt-0.5">{isAr ? 'قواعد تسجيل الحضور، نافذة الانتظار، وتفعيل الحالات الفورية' : 'Check-in window, reminder rules, and walk-in eligibility'}</p>
            </CardHeader>
            <CardContent className="space-y-5">
              <div className="grid gap-4 grid-cols-1 sm:grid-cols-2 lg:grid-cols-3">
                <Input
                  label={t('admin.emergencyContactPhone')}
                  value={form.emergency_contact_phone}
                  onChange={(e) => set('emergency_contact_phone', e.target.value)}
                  placeholder="+20..."
                />
                <Input
                  label={t('admin.reminderLeadHours')}
                  type="number"
                  min={1}
                  max={72}
                  value={form.reminder_hours}
                  onChange={(e) => set('reminder_hours', e.target.value)}
                />
                <Input
                  label={t('admin.checkinWindowMinutes')}
                  type="number"
                  min={15}
                  max={480}
                  value={form.checkin_window_minutes}
                  onChange={(e) => set('checkin_window_minutes', e.target.value)}
                />
              </div>

              <div className="p-4 rounded-xl border border-slate-200/80 dark:border-white/10 bg-slate-50/60 dark:bg-white/[0.02]">
                <label className="flex items-center gap-3 cursor-pointer select-none">
                  <input
                    type="checkbox"
                    checked={form.walkin_enabled}
                    onChange={(e) => set('walkin_enabled', e.target.checked)}
                    className="h-4 w-4 rounded border-slate-300 dark:border-slate-700 text-teal-600 focus:ring-teal-500 cursor-pointer"
                  />
                  <div>
                    <span className="text-sm font-bold text-slate-900 dark:text-white">{t('admin.walkinEnabled')}</span>
                    <p className="text-xs text-slate-500 dark:text-slate-400">
                      {isAr
                        ? 'السماح لمكتب الاستقبال بإدراج مرضى بدون حجز مسبق في طوابير العيادات مباشرة'
                        : 'Allow reception to insert walk-in patients directly into live clinic queues'}
                    </p>
                  </div>
                </label>
              </div>

              <div className="flex justify-stretch border-t border-slate-100 pt-4 dark:border-white/10 sm:justify-end">
                <Button
                  className="w-full sm:w-auto min-h-11 rounded-xl px-6"
                  onClick={() => saveMutation.mutate()}
                  loading={saveMutation.isPending}
                  disabled={!form.name.trim()}
                >
                  {t('admin.saveSettings')}
                </Button>
              </div>
            </CardContent>
          </Card>
        </>
      )}
    </div>
  );
}
