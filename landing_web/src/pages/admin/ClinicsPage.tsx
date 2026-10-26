import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { clinicsApi } from '@/api/clinics';
import { departmentsApi } from '@/api/departments';
import { PageHeader } from '@/components/PageHeader';
import { ActiveBadge } from '@/components/StatusBadge';
import { Button } from '@/components/ui/Button';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import { Dialog } from '@/components/ui/Dialog';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { Input, Select } from '@/components/ui/Input';
import { Skeleton } from '@/components/ui/Skeleton';
import { TBody, TD, TH, THead, TR, Table, TableRowCard } from '@/components/ui/Table';
import { useToast } from '@/components/ui/Toast';
import { useAuth } from '@/auth/AuthContext';
import { useT, useLang } from '@/i18n';
import { localizeDepartment, localizeHospital } from '@/i18n/helpers';
import type { Clinic } from '@/types/api';

export default function ClinicsPage() {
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
  const [editing, setEditing] = useState<Clinic | 'new' | null>(null);
  const [deleting, setDeleting] = useState<Clinic | null>(null);

  const departmentsQuery = useQuery({
    queryKey: ['departments', 'manage', hospitalId],
    queryFn: () => departmentsApi.list(hospitalId),
    enabled: Boolean(hospitalId),
  });

  const listQuery = useQuery({
    queryKey: ['clinics', hospitalId, deptFilter],
    queryFn: () => clinicsApi.list({ hospital_id: hospitalId, department_id: deptFilter || undefined }),
    enabled: Boolean(hospitalId),
  });

  const invalidate = () => void queryClient.invalidateQueries({ queryKey: ['clinics'] });

  const removeMutation = useMutation({
    mutationFn: (id: string) => clinicsApi.remove(id),
    onSuccess: () => {
      invalidate();
      toast.success(t('admin.clinicRemoved'));
    },
    onError: (e) => toast.error(t('admin.deleteFailed'), e instanceof Error ? e.message : undefined),
  });

  const rawItems = listQuery.data ?? [];
  const departments = departmentsQuery.data ?? [];

  const items = rawItems.filter((c) => {
    if (statusFilter === 'active' && !c.is_active) return false;
    if (statusFilter === 'inactive' && c.is_active) return false;
    if (search.trim()) {
      const q = search.toLowerCase();
      const matchName = (c.name || '').toLowerCase().includes(q);
      const matchRoom = (c.room_number || '').toLowerCase().includes(q);
      const matchDept = (c.department?.name || '').toLowerCase().includes(q);
      return matchName || matchRoom || matchDept;
    }
    return true;
  });

  const totalClinics = rawItems.length;
  const activeClinics = rawItems.filter((c) => c.is_active).length;
  const totalCapacity = rawItems.reduce((acc, c) => acc + (c.capacity || 0), 0);

  return (
    <div className="space-y-6">
      <PageHeader
        title={t('nav.clinics')}
        description={activeHospital ? localizeHospital(activeHospital.name, t) : t('admin.roomsCapacity')}
        actions={
          <Button size="sm" onClick={() => setEditing('new')} disabled={!hospitalId} className="min-h-10 rounded-xl">
            {t('admin.newClinic')}
          </Button>
        }
      />

      {/* KPI Stats Bar */}
      <div className="grid grid-cols-2 gap-3 sm:grid-cols-4">
        <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-slate-500 dark:text-slate-400">{isAr ? 'إجمالي العيادات' : 'Total Clinics'}</p>
          <p className="mt-1 text-2xl font-black text-slate-900 dark:text-white font-mono">{totalClinics}</p>
        </div>
        <div className="rounded-2xl border border-teal-500/20 bg-teal-50/50 dark:bg-teal-950/20 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-teal-700 dark:text-teal-400">{isAr ? 'عيادات نشطة' : 'Active Clinics'}</p>
          <p className="mt-1 text-2xl font-black text-teal-600 dark:text-teal-400 font-mono">{activeClinics}</p>
        </div>
        <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-slate-500 dark:text-slate-400">{isAr ? 'الطاقة الاستيعابية الإجمالية' : 'Total Capacity'}</p>
          <p className="mt-1 text-2xl font-black text-slate-900 dark:text-white font-mono">{totalCapacity} <span className="text-xs font-normal text-slate-400">{isAr ? 'مريض' : 'patients'}</span></p>
        </div>
        <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-slate-500 dark:text-slate-400">{isAr ? 'الأقسام التابعة' : 'Depts Covered'}</p>
          <p className="mt-1 text-2xl font-black text-slate-900 dark:text-white font-mono">{departments.length}</p>
        </div>
      </div>

      {/* Search and Filters Bar */}
      <div className="flex flex-wrap items-center gap-3">
        <div className="flex-1 min-w-[200px]">
          <Input
            placeholder={isAr ? 'بحث باسم العيادة، رقم الغرفة...' : 'Search by clinic name, room number...'}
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
            {isAr ? 'النشطة' : 'Active'}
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
            {isAr ? 'المعطلة' : 'Inactive'}
          </button>
        </div>
      </div>

      {listQuery.isLoading ? (
        <div className="space-y-2 rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 backdrop-blur-xl">
          {Array.from({ length: 4 }).map((_, i) => (
            <Skeleton key={i} className="h-12 rounded-xl" />
          ))}
        </div>
      ) : listQuery.isError ? (
        <ErrorState
          title={isAr ? 'تعذر تحميل العيادات' : 'Failed to load clinics'}
          description={listQuery.error instanceof Error ? listQuery.error.message : undefined}
          onRetry={() => listQuery.refetch()}
          retryLabel={t('common.retry')}
        />
      ) : items.length === 0 ? (
        <EmptyState
          title={search || deptFilter ? (isAr ? 'لا توجد عيادات مطابقة' : 'No matching clinics') : t('admin.noClinics')}
          description={search || deptFilter ? (isAr ? 'جرب تغيير كلمة البحث أو فلتر القسم' : 'Try adjusting your search filters') : t('admin.addClinicRooms')}
        />
      ) : (
        <>
          <div className="hidden overflow-hidden rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl md:block">
            <Table>
              <THead>
                <TR className="hover:bg-transparent bg-slate-50/70 dark:bg-white/[0.02]">
                  <TH>{t('admin.thName')}</TH>
                  <TH>{t('common.department')}</TH>
                  <TH>{t('admin.thRoom')}</TH>
                  <TH>{t('admin.thCapacity')}</TH>
                  <TH>{t('common.status')}</TH>
                  <TH className="text-end">{t('common.actions')}</TH>
                </TR>
              </THead>
              <TBody>
                {items.map((c) => (
                  <TR key={c.id} className="hover:bg-slate-50/60 dark:hover:bg-white/[0.02] transition-colors">
                    <TD className="font-bold text-slate-900 dark:text-white">{c.name}</TD>
                    <TD>
                      <span className="inline-flex items-center px-2 py-0.5 rounded-lg bg-slate-100 dark:bg-slate-800 text-xs font-semibold text-slate-700 dark:text-slate-300">
                        {c.department ? localizeDepartment(c.department.name, t) : '—'}
                      </span>
                    </TD>
                    <TD>
                      <span className="font-mono text-xs font-bold text-teal-600 dark:text-teal-400 px-2 py-0.5 rounded-md bg-teal-50 dark:bg-teal-950/40 border border-teal-200/60 dark:border-teal-800/40">
                        {c.room_number ?? '—'}
                      </span>
                    </TD>
                    <TD className="font-mono text-xs font-semibold text-slate-700 dark:text-slate-200">{c.capacity ?? '—'}</TD>
                    <TD>
                      <ActiveBadge active={c.is_active} />
                    </TD>
                    <TD className="text-end">
                      <div className="flex justify-end gap-1.5">
                        <Button size="sm" variant="secondary" onClick={() => setEditing(c)} className="rounded-xl">
                          {t('common.edit')}
                        </Button>
                        <Button size="sm" variant="ghost" onClick={() => setDeleting(c)} className="rounded-xl text-rose-600 dark:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/30">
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
            {items.map((c) => (
              <TableRowCard
                key={c.id}
                title={c.name}
                subtitle={c.department ? localizeDepartment(c.department.name, t) : undefined}
                fields={[
                  { label: t('admin.thRoom'), value: c.room_number ?? '—' },
                  { label: t('admin.thCapacity'), value: String(c.capacity ?? '—') },
                ]}
                badge={<ActiveBadge active={c.is_active} />}
                action={
                  <div className="flex gap-2">
                    <Button size="sm" variant="secondary" onClick={() => setEditing(c)} className="rounded-xl">
                      {t('common.edit')}
                    </Button>
                    <Button size="sm" variant="ghost" onClick={() => setDeleting(c)} className="rounded-xl text-rose-600 dark:text-rose-400">
                      {t('common.delete')}
                    </Button>
                  </div>
                }
              />
            ))}
          </div>
        </>
      )}

      <ClinicDialog
        key={editing === 'new' ? 'new' : editing?.id ?? 'closed'}
        clinic={editing === 'new' || editing === null ? null : editing}
        open={editing !== null}
        hospitalId={hospitalId}
        departments={departmentsQuery.data ?? []}
        onClose={() => setEditing(null)}
        onSaved={invalidate}
      />

      <ConfirmDialog
        open={deleting !== null}
        onClose={() => setDeleting(null)}
        title={t('admin.removeClinicTitle')}
        message={t('admin.removeClinicMsg', { name: deleting?.name ?? '' })}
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

function ClinicDialog({
  clinic,
  open,
  hospitalId,
  departments,
  onClose,
  onSaved,
}: {
  clinic: Clinic | null;
  open: boolean;
  hospitalId: string;
  departments: Array<{ id: string; name: string }>;
  onClose: () => void;
  onSaved: () => void;
}) {
  const toast = useToast();
  const t = useT();
  const [departmentId, setDepartmentId] = useState(clinic?.department_id ?? '');
  const [name, setName] = useState(clinic?.name ?? '');
  const [roomNumber, setRoomNumber] = useState(clinic?.room_number ?? '');
  const [capacity, setCapacity] = useState(clinic?.capacity != null ? String(clinic.capacity) : '');
  const [error, setError] = useState<string | null>(null);

  const saveMutation = useMutation({
    mutationFn: () => {
      if (clinic) {
        return clinicsApi.update(clinic.id, {
          name: name.trim(),
          room_number: roomNumber || null,
          capacity: capacity ? Number(capacity) : null,
        });
      }
      return clinicsApi.create({
        hospital_id: hospitalId,
        department_id: departmentId,
        name: name.trim(),
        room_number: roomNumber || null,
        capacity: capacity ? Number(capacity) : null,
      });
    },
    onSuccess: () => {
      onSaved();
      toast.success(clinic ? t('admin.clinicUpdated') : t('admin.clinicCreated'));
      onClose();
    },
    onError: (e) => setError(e instanceof Error ? e.message : t('admin.saveFailed')),
  });

  return (
    <Dialog
      open={open}
      onClose={onClose}
      title={clinic ? t('admin.editClinic') : t('admin.newClinic')}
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
            disabled={!name.trim() || (!clinic && !departmentId)}
          >
            {t('common.save')}
          </Button>
        </>
      }
    >
      <div className="space-y-4">
        {!clinic && (
          <Select label={t('common.department')} required value={departmentId} onChange={(e) => setDepartmentId(e.target.value)} placeholder={t('admin.select')}>
            {departments.map((d) => (
              <option key={d.id} value={d.id}>
                {localizeDepartment(d.name, t)}
              </option>
            ))}
          </Select>
        )}
        <Input label={t('admin.thName')} required value={name} onChange={(e) => setName(e.target.value)} />
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
          <Input label={t('admin.roomNumber')} value={roomNumber} onChange={(e) => setRoomNumber(e.target.value)} placeholder={t('admin.roomExample')} />
          <Input label={t('admin.thCapacity')} type="number" min={1} max={200} value={capacity} onChange={(e) => setCapacity(e.target.value)} />
        </div>
        {error && <p className="text-xs text-red-600 dark:text-red-400">{error}</p>}
      </div>
    </Dialog>
  );
}
