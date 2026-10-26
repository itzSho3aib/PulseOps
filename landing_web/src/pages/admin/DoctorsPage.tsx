import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { departmentsApi } from '@/api/departments';
import { doctorsApi } from '@/api/doctors';
import { PageHeader } from '@/components/PageHeader';
import { ActiveBadge } from '@/components/StatusBadge';
import { Button } from '@/components/ui/Button';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import { Dialog } from '@/components/ui/Dialog';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { Input, Select, Textarea } from '@/components/ui/Input';
import { Skeleton } from '@/components/ui/Skeleton';
import { TBody, TD, TH, THead, TR, Table, TableRowCard } from '@/components/ui/Table';
import { useToast } from '@/components/ui/Toast';
import { useAuth } from '@/auth/AuthContext';
import { useT, useLang } from '@/i18n';
import { localizeDepartment, localizeDoctorFullName, localizeDoctorName, localizeHospital } from '@/i18n/helpers';
import type { Doctor } from '@/types/api';

export default function DoctorsPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const { activeHospital } = useAuth();
  const toast = useToast();
  const queryClient = useQueryClient();
  const hospitalId = activeHospital?.id ?? '';

  const [search, setSearch] = useState('');
  const [deptFilter, setDeptFilter] = useState('');
  const [statusFilter, setStatusFilter] = useState<'all' | 'active' | 'inactive'>('all');
  const [editing, setEditing] = useState<Doctor | 'new' | null>(null);
  const [deleting, setDeleting] = useState<Doctor | null>(null);

  const departmentsQuery = useQuery({
    queryKey: ['departments', 'manage', hospitalId],
    queryFn: () => departmentsApi.list(hospitalId),
    enabled: Boolean(hospitalId),
  });

  const listQuery = useQuery({
    queryKey: ['doctors', 'manage', hospitalId],
    queryFn: () => doctorsApi.list({ hospital_id: hospitalId, page_size: 100 }),
    enabled: Boolean(hospitalId),
  });

  const invalidate = () => void queryClient.invalidateQueries({ queryKey: ['doctors'] });

  const removeMutation = useMutation({
    mutationFn: (id: string) => doctorsApi.remove(id),
    onSuccess: () => {
      invalidate();
      toast.success(t('admin.doctorRemoved'));
    },
    onError: (e) => toast.error(t('admin.deleteFailed'), e instanceof Error ? e.message : undefined),
  });

  const rawItems = listQuery.data?.items ?? [];
  const departments = departmentsQuery.data ?? [];

  const items = rawItems.filter((d) => {
    if (deptFilter && d.department?.id !== deptFilter) return false;
    if (statusFilter === 'active' && !d.is_active) return false;
    if (statusFilter === 'inactive' && d.is_active) return false;
    if (search.trim()) {
      const q = search.toLowerCase();
      const matchName = (d.name || '').toLowerCase().includes(q);
      const matchLicense = (d.license_number || '').toLowerCase().includes(q);
      const matchDept = (d.department?.name || '').toLowerCase().includes(q);
      return matchName || matchLicense || matchDept;
    }
    return true;
  });

  const totalDocs = rawItems.length;
  const activeDocs = rawItems.filter((d) => d.is_active).length;
  const avgConsult = totalDocs > 0 ? Math.round(rawItems.reduce((acc, d) => acc + (d.consultation_minutes || 20), 0) / totalDocs) : 20;

  return (
    <div className="space-y-6">
      <PageHeader
        title={t('nav.doctors')}
        description={activeHospital ? localizeHospital(activeHospital.name, t) : t('admin.manageDoctors')}
        actions={
          <Button size="sm" onClick={() => setEditing('new')} disabled={!hospitalId} className="min-h-10 rounded-xl">
            {t('admin.addDoctor')}
          </Button>
        }
      />

      {/* KPI Stats Bar */}
      <div className="grid grid-cols-2 gap-3 sm:grid-cols-4">
        <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-slate-500 dark:text-slate-400">{isAr ? 'إجمالي الأطباء' : 'Total Doctors'}</p>
          <p className="mt-1 text-2xl font-black text-slate-900 dark:text-white font-mono">{totalDocs}</p>
        </div>
        <div className="rounded-2xl border border-teal-500/20 bg-teal-50/50 dark:bg-teal-950/20 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-teal-700 dark:text-teal-400">{isAr ? 'أطباء مداومون' : 'Active Doctors'}</p>
          <p className="mt-1 text-2xl font-black text-teal-600 dark:text-teal-400 font-mono">{activeDocs}</p>
        </div>
        <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-slate-500 dark:text-slate-400">{isAr ? 'متوسط وقت الكشف' : 'Avg Consultation'}</p>
          <p className="mt-1 text-2xl font-black text-slate-900 dark:text-white font-mono">{avgConsult} <span className="text-xs font-normal text-slate-400">{isAr ? 'دقيقة' : 'min'}</span></p>
        </div>
        <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-slate-500 dark:text-slate-400">{isAr ? 'الأقسام المغطاة' : 'Depts Represented'}</p>
          <p className="mt-1 text-2xl font-black text-slate-900 dark:text-white font-mono">{departments.length}</p>
        </div>
      </div>

      {/* Search and Filters Bar */}
      <div className="flex flex-wrap items-center gap-3">
        <div className="flex-1 min-w-[200px]">
          <Input
            placeholder={isAr ? 'بحث باسم الطبيب، رقم الترخيص...' : 'Search by doctor name or license...'}
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            className="w-full"
          />
        </div>
        <div className="w-full sm:w-48">
          <Select
            value={deptFilter}
            onChange={(e) => setDeptFilter(e.target.value)}
          >
            <option value="">{isAr ? 'كافة الأقسام' : 'All Departments'}</option>
            {departments.map((d) => (
              <option key={d.id} value={d.id}>
                {localizeDepartment(d.name, t)}
              </option>
            ))}
          </Select>
        </div>
        <div className="flex items-center gap-1.5 rounded-xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-1 shadow-xs">
          <button
            type="button"
            onClick={() => setStatusFilter('all')}
            className={`rounded-lg px-3 py-1.5 text-xs font-bold transition-all ${
              statusFilter === 'all'
                ? 'bg-teal-600 text-white shadow-xs'
                : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white'
            }`}
          >
            {isAr ? 'الكل' : 'All'}
          </button>
          <button
            type="button"
            onClick={() => setStatusFilter('active')}
            className={`rounded-lg px-3 py-1.5 text-xs font-bold transition-all ${
              statusFilter === 'active'
                ? 'bg-teal-600 text-white shadow-xs'
                : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white'
            }`}
          >
            {isAr ? 'النشطون' : 'Active'}
          </button>
          <button
            type="button"
            onClick={() => setStatusFilter('inactive')}
            className={`rounded-lg px-3 py-1.5 text-xs font-bold transition-all ${
              statusFilter === 'inactive'
                ? 'bg-teal-600 text-white shadow-xs'
                : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white'
            }`}
          >
            {isAr ? 'المعطلون' : 'Inactive'}
          </button>
        </div>
      </div>

      <div>
        {listQuery.isLoading ? (
          <div className="space-y-2 rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 backdrop-blur-xl">
            {Array.from({ length: 4 }).map((_, i) => (
              <Skeleton key={i} className="h-12 rounded-xl" />
            ))}
          </div>
        ) : listQuery.isError ? (
          <ErrorState
            title={isAr ? 'تعذر تحميل الأطباء' : 'Failed to load doctors'}
            description={listQuery.error instanceof Error ? listQuery.error.message : undefined}
            onRetry={() => listQuery.refetch()}
            retryLabel={t('common.retry')}
          />
        ) : items.length === 0 ? (
          <EmptyState
            title={search || deptFilter ? (isAr ? 'لا يوجد أطباء مطابقون' : 'No matching doctors') : t('admin.noDoctors')}
            description={search || deptFilter ? (isAr ? 'جرب تغيير معايير البحث أو اختيار قسم آخر' : 'Try adjusting your search filters') : t('admin.addFirstDoctor')}
          />
        ) : (
          <>
            <div className="hidden overflow-hidden rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl md:block">
              <Table>
                <THead>
                  <TR className="hover:bg-transparent bg-slate-50/70 dark:bg-white/[0.02]">
                    <TH>{t('admin.thDoctor')}</TH>
                    <TH>{t('common.department')}</TH>
                    <TH>{t('admin.thLicense')}</TH>
                    <TH>{t('admin.thConsultation')}</TH>
                    <TH>{t('common.status')}</TH>
                    <TH className="text-end">{t('common.actions')}</TH>
                  </TR>
                </THead>
                <TBody>
                  {items.map((d) => (
                    <TR key={d.id} className="hover:bg-slate-50/60 dark:hover:bg-white/[0.02] transition-colors">
                      <TD>
                        <div className="flex items-center gap-3">
                          <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-teal-50 dark:bg-teal-950/60 text-teal-600 dark:text-teal-400 font-bold border border-teal-100 dark:border-teal-800/40 text-xs">
                            {(d.name || 'D').slice(0, 2).toUpperCase()}
                          </div>
                          <div>
                            <div className="font-bold text-slate-900 dark:text-white">
                              {localizeDoctorFullName(d.title, d.name, lang)}
                            </div>
                            <div className="text-xs text-slate-500 dark:text-slate-400 font-mono">{d.license_number}</div>
                          </div>
                        </div>
                      </TD>
                      <TD>
                        <span className="inline-flex items-center px-2 py-0.5 rounded-lg bg-slate-100 dark:bg-slate-800 text-xs font-semibold text-slate-700 dark:text-slate-300">
                          {d.department ? localizeDepartment(d.department.name, t) : '—'}
                        </span>
                      </TD>
                      <TD className="font-mono text-xs text-slate-600 dark:text-slate-300 font-medium">{d.license_number}</TD>
                      <TD className="text-xs font-bold text-teal-600 dark:text-teal-400">{t('admin.minShort', { minutes: d.consultation_minutes })}</TD>
                      <TD>
                        <ActiveBadge active={d.is_active} />
                      </TD>
                      <TD className="text-end">
                        <div className="flex justify-end gap-1.5">
                          <Button size="sm" variant="secondary" onClick={() => setEditing(d)} className="rounded-xl">
                            {t('common.edit')}
                          </Button>
                          <Button size="sm" variant="ghost" onClick={() => setDeleting(d)} className="rounded-xl text-rose-600 dark:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/30">
                            {t('common.delete')}
                          </Button>
                        </div>
                      </TD>
                    </TR>
                  ))}
                </TBody>
              </Table>
            </div>

            <div className="space-y-3 md:hidden">
              {items.map((d) => (
                <TableRowCard
                  key={d.id}
                  title={localizeDoctorFullName(d.title, d.name, lang)}
                  subtitle={d.license_number}
                  fields={[
                    { label: t('common.department'), value: d.department ? localizeDepartment(d.department.name, t) : '—' },
                    { label: t('admin.thConsultation'), value: t('admin.minShort', { minutes: d.consultation_minutes }) },
                  ]}
                  badge={<ActiveBadge active={d.is_active} />}
                  action={
                    <div className="flex gap-2">
                      <Button size="sm" variant="secondary" onClick={() => setEditing(d)} className="rounded-xl">
                        {t('common.edit')}
                      </Button>
                      <Button size="sm" variant="ghost" onClick={() => setDeleting(d)} className="rounded-xl text-rose-600 dark:text-rose-400">
                        {t('common.delete')}
                      </Button>
                    </div>
                  }
                />
              ))}
            </div>
          </>
        )}
      </div>

      <DoctorDialog
        key={editing === 'new' ? 'new' : editing?.id ?? 'closed'}
        doctor={editing === 'new' || editing === null ? null : editing}
        open={editing !== null}
        hospitalId={hospitalId}
        departments={departmentsQuery.data ?? []}
        onClose={() => setEditing(null)}
        onSaved={invalidate}
      />

      <ConfirmDialog
        open={deleting !== null}
        onClose={() => setDeleting(null)}
        title={t('admin.removeDoctorTitle')}
        message={t('admin.removeDoctorMsg', { name: localizeDoctorName(deleting?.name, lang) })}
        confirmLabel={t('admin.remove')}
        variant="danger"
        onConfirm={async () => {
          if (!deleting) return;
          await removeMutation.mutateAsync(deleting.id);
        }}
      />
    </div>
  );
}

function DoctorDialog({
  doctor,
  open,
  hospitalId,
  departments,
  onClose,
  onSaved,
}: {
  doctor: Doctor | null;
  open: boolean;
  hospitalId: string;
  departments: Array<{ id: string; name: string; code: string }>;
  onClose: () => void;
  onSaved: () => void;
}) {
  const toast = useToast();
  const t = useT();
  const { lang } = useLang();
  const [departmentId, setDepartmentId] = useState(doctor?.department?.id ?? '');
  const [title, setTitle] = useState(doctor?.title ?? 'Specialist');
  const [consultationMinutes, setConsultationMinutes] = useState(String(doctor?.consultation_minutes ?? 20));
  const [bio, setBio] = useState(doctor?.bio ?? '');
  const [isActive, setIsActive] = useState(doctor?.is_active ?? true);
  // create-only (user account part)
  const [fullName, setFullName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [phone, setPhone] = useState('');
  const [license, setLicense] = useState('');
  const [error, setError] = useState<string | null>(null);

  const saveMutation = useMutation({
    mutationFn: () => {
      if (doctor) {
        return doctorsApi.update(doctor.id, {
          title,
          consultation_minutes: Number(consultationMinutes) || undefined,
          bio: bio || null,
          is_active: isActive,
          department_id: departmentId || undefined,
        });
      }
      return doctorsApi.create({
        hospital_id: hospitalId,
        department_id: departmentId,
        user: { email: email.trim(), password, full_name: fullName.trim(), phone: phone || undefined },
        title,
        license_number: license.trim(),
        consultation_minutes: Number(consultationMinutes) || 20,
        bio: bio || null,
      });
    },
    onSuccess: () => {
      onSaved();
      toast.success(doctor ? t('admin.doctorUpdated') : t('admin.doctorAdded'));
      onClose();
    },
    onError: (e) => setError(e instanceof Error ? e.message : t('admin.saveFailed')),
  });

  const canSave = doctor
    ? Boolean(departmentId)
    : Boolean(departmentId && email.trim() && password.length >= 8 && fullName.trim() && license.trim());

  return (
    <Dialog
      open={open}
      onClose={onClose}
      title={doctor ? t('admin.editDoctorWith', { name: localizeDoctorFullName(doctor.title, doctor.name, lang) }) : t('admin.addDoctor')}
      size="lg"
      footer={
        <>
          <Button variant="secondary" onClick={onClose} disabled={saveMutation.isPending}>
            {t('common.cancel')}
          </Button>
          <Button
            onClick={() => {
              setError(null);
              saveMutation.mutate();
            }}
            loading={saveMutation.isPending}
            disabled={!canSave}
          >
            {t('common.save')}
          </Button>
        </>
      }
    >
      <div className="space-y-4">
        {!doctor && (
          <div className="rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-900/60 p-4">
            <p className="mb-3 text-xs font-semibold uppercase tracking-wide text-slate-500 dark:text-slate-400">{t('admin.userAccount')}</p>
            <div className="grid gap-3 sm:grid-cols-2">
              <Input label={t('common.fullName')} required value={fullName} onChange={(e) => setFullName(e.target.value)} />
              <Input label={t('common.email')} type="email" required value={email} onChange={(e) => setEmail(e.target.value)} />
              <Input label={t('common.password')} type="password" required value={password} onChange={(e) => setPassword(e.target.value)} hint={t('admin.min8Chars')} />
              <Input label={t('common.phone')} value={phone} onChange={(e) => setPhone(e.target.value)} />
            </div>
          </div>
        )}

        <div className="grid gap-3 sm:grid-cols-2">
          <Select label={t('common.department')} required value={departmentId} onChange={(e) => setDepartmentId(e.target.value)} placeholder={t('admin.select')}>
            {departments.map((d) => (
              <option key={d.id} value={d.id}>
                {localizeDepartment(d.name, t)}
              </option>
            ))}
          </Select>
          <Input label={t('admin.title')} value={title} onChange={(e) => setTitle(e.target.value)} placeholder={t('admin.titlePlaceholder')} />
          {!doctor && <Input label={t('admin.licenseNumber')} required value={license} onChange={(e) => setLicense(e.target.value)} />}
          <Input
            label={t('admin.consultationMinutes')}
            type="number"
            min={5}
            max={120}
            value={consultationMinutes}
            onChange={(e) => setConsultationMinutes(e.target.value)}
          />
        </div>

        <Textarea label={t('admin.bio')} value={bio} onChange={(e) => setBio(e.target.value)} />

        {doctor && (
          <label className="flex items-center gap-2 text-sm text-slate-700 dark:text-slate-300">
            <input
              type="checkbox"
              checked={isActive}
              onChange={(e) => setIsActive(e.target.checked)}
              className="h-4 w-4 rounded border-slate-300 dark:border-slate-700 text-primary-600 focus:ring-primary-500"
            />
            {t('admin.activeBookable')}
          </label>
        )}

        {error && <p className="text-xs text-red-600 dark:text-red-400">{error}</p>}
      </div>
    </Dialog>
  );
}
