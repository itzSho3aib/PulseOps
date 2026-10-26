import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { departmentsApi } from '@/api/departments';
import { PageHeader } from '@/components/PageHeader';
import { ActiveBadge } from '@/components/StatusBadge';
import { Button } from '@/components/ui/Button';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import { Dialog } from '@/components/ui/Dialog';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { Input, Textarea } from '@/components/ui/Input';
import { Skeleton } from '@/components/ui/Skeleton';
import { TBody, TD, TH, THead, TR, Table, TableRowCard } from '@/components/ui/Table';
import { useToast } from '@/components/ui/Toast';
import { useAuth } from '@/auth/AuthContext';
import { useT, useLang } from '@/i18n';
import { localizeDepartment, localizeHospital } from '@/i18n/helpers';
import type { Department } from '@/types/api';

export default function DepartmentsPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const { activeHospital } = useAuth();
  const toast = useToast();
  const queryClient = useQueryClient();
  const hospitalId = activeHospital?.id ?? '';

  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState<'all' | 'active' | 'inactive'>('all');
  const [editing, setEditing] = useState<Department | 'new' | null>(null);
  const [deleting, setDeleting] = useState<Department | null>(null);

  const listQuery = useQuery({
    queryKey: ['departments', 'manage', hospitalId],
    queryFn: () => departmentsApi.list(hospitalId),
    enabled: Boolean(hospitalId),
  });

  const invalidate = () => void queryClient.invalidateQueries({ queryKey: ['departments'] });

  const removeMutation = useMutation({
    mutationFn: (id: string) => departmentsApi.remove(id),
    onSuccess: () => {
      invalidate();
      toast.success(t('admin.deptDeactivated'));
    },
    onError: (e) => toast.error(t('admin.deleteFailed'), e instanceof Error ? e.message : undefined),
  });

  const rawItems = listQuery.data ?? [];
  const items = rawItems.filter((d) => {
    if (statusFilter === 'active' && !d.is_active) return false;
    if (statusFilter === 'inactive' && d.is_active) return false;
    if (search.trim()) {
      const q = search.toLowerCase();
      const matchName = (d.name || '').toLowerCase().includes(q);
      const matchCode = (d.code || '').toLowerCase().includes(q);
      const matchLoc = (d.location || '').toLowerCase().includes(q);
      return matchName || matchCode || matchLoc;
    }
    return true;
  });

  const totalDepts = rawItems.length;
  const activeDepts = rawItems.filter((d) => d.is_active).length;
  const locationsCount = new Set(rawItems.map((d) => d.location).filter(Boolean)).size;

  return (
    <div className="space-y-6">
      <PageHeader
        title={t('nav.departments')}
        description={activeHospital ? localizeHospital(activeHospital.name, t) : t('admin.manageDepartments')}
        actions={
          <Button size="sm" onClick={() => setEditing('new')} disabled={!hospitalId} className="min-h-10 rounded-xl">
            {t('admin.newDepartment')}
          </Button>
        }
      />

      {/* KPI Stats Bar */}
      <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
        <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-slate-500 dark:text-slate-400">{isAr ? 'إجمالي الأقسام' : 'Total Departments'}</p>
          <p className="mt-1 text-2xl font-black text-slate-900 dark:text-white font-mono">{totalDepts}</p>
        </div>
        <div className="rounded-2xl border border-teal-500/20 bg-teal-50/50 dark:bg-teal-950/20 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-teal-700 dark:text-teal-400">{isAr ? 'أقسام نشطة' : 'Active Departments'}</p>
          <p className="mt-1 text-2xl font-black text-teal-600 dark:text-teal-400 font-mono">{activeDepts}</p>
        </div>
        <div className="col-span-2 sm:col-span-1 rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-slate-500 dark:text-slate-400">{isAr ? 'أجنحة ومواقع' : 'Unique Locations'}</p>
          <p className="mt-1 text-2xl font-black text-slate-900 dark:text-white font-mono">{locationsCount}</p>
        </div>
      </div>

      {/* Search and Filters Bar */}
      <div className="flex flex-wrap items-center gap-3">
        <div className="flex-1 min-w-[200px]">
          <Input
            placeholder={isAr ? 'بحث بالاسم، الكود، أو الموقع...' : 'Search by name, code, or location...'}
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            className="w-full"
          />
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
          title={isAr ? 'تعذر تحميل الأقسام' : 'Failed to load departments'}
          description={listQuery.error instanceof Error ? listQuery.error.message : undefined}
          onRetry={() => listQuery.refetch()}
          retryLabel={t('common.retry')}
        />
      ) : items.length === 0 ? (
        <EmptyState
          title={search ? (isAr ? 'لا توجد نتائج مطابقة' : 'No matching departments') : t('admin.noDepartments')}
          description={search ? (isAr ? 'جرب تغيير كلمة البحث أو فلتر الحالة' : 'Try adjusting your search terms') : t('admin.createFirstDept')}
        />
      ) : (
        <>
          <div className="hidden overflow-hidden rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl md:block">
            <Table>
              <THead>
                <TR className="hover:bg-transparent bg-slate-50/70 dark:bg-white/[0.02]">
                  <TH>{t('admin.thName')}</TH>
                  <TH>{t('admin.thCode')}</TH>
                  <TH>{t('admin.thLocation')}</TH>
                  <TH>{t('common.status')}</TH>
                  <TH className="text-end">{t('common.actions')}</TH>
                </TR>
              </THead>
              <TBody>
                {items.map((d) => (
                  <TR key={d.id} className="hover:bg-slate-50/60 dark:hover:bg-white/[0.02] transition-colors">
                    <TD className="font-bold text-slate-900 dark:text-white">
                      {localizeDepartment(d.name, t)}
                      {d.description && (
                        <p className="mt-0.5 text-xs text-slate-500 dark:text-slate-400 font-normal truncate max-w-xs">{d.description}</p>
                      )}
                    </TD>
                    <TD>
                      <span className="font-mono text-xs font-bold text-teal-600 dark:text-teal-400 px-2 py-0.5 rounded-md bg-teal-50 dark:bg-teal-950/40 border border-teal-200/60 dark:border-teal-800/40">
                        {d.code}
                      </span>
                    </TD>
                    <TD className="text-xs text-slate-600 dark:text-slate-300 font-medium">
                      {d.location ?? '—'}
                    </TD>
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
                title={localizeDepartment(d.name, t)}
                subtitle={d.location ?? undefined}
                fields={[{ label: t('admin.thCode'), value: d.code }]}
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

      <DepartmentDialog
        key={editing === 'new' ? 'new' : editing?.id ?? 'closed'}
        department={editing === 'new' || editing === null ? null : editing}
        open={editing !== null}
        hospitalId={hospitalId}
        onClose={() => setEditing(null)}
        onSaved={invalidate}
      />

      <ConfirmDialog
        open={deleting !== null}
        onClose={() => setDeleting(null)}
        title={t('admin.deactivateDeptTitle')}
        message={t('admin.deactivateDeptMsg', { name: deleting?.name ?? '' })}
        confirmLabel={t('admin.deactivate')}
        variant="danger"
        onConfirm={async () => {
          if (!deleting) return;
          await removeMutation.mutateAsync(deleting.id);
        }}
      />
    </div>
  );
}

function DepartmentDialog({
  department,
  open,
  hospitalId,
  onClose,
  onSaved,
}: {
  department: Department | null;
  open: boolean;
  hospitalId: string;
  onClose: () => void;
  onSaved: () => void;
}) {
  const toast = useToast();
  const t = useT();
  const [name, setName] = useState(department?.name ?? '');
  const [code, setCode] = useState(department?.code ?? '');
  const [description, setDescription] = useState(department?.description ?? '');
  const [location, setLocation] = useState(department?.location ?? '');
  const [error, setError] = useState<string | null>(null);

  const saveMutation = useMutation({
    mutationFn: () => {
      if (department) {
        return departmentsApi.update(department.id, { name: name.trim(), description: description || null, location: location || null });
      }
      return departmentsApi.create({ hospital_id: hospitalId, name: name.trim(), code: code.trim(), description: description || null, location: location || null });
    },
    onSuccess: () => {
      onSaved();
      toast.success(department ? t('admin.deptUpdated') : t('admin.deptCreated'));
      onClose();
    },
    onError: (e) => setError(e instanceof Error ? e.message : t('admin.saveFailed')),
  });

  return (
    <Dialog
      open={open}
      onClose={onClose}
      title={department ? t('admin.editDepartment') : t('admin.newDepartment')}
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
            disabled={!name.trim() || (!department && !code.trim())}
          >
            {t('common.save')}
          </Button>
        </>
      }
    >
      <div className="space-y-4">
        <Input label={t('admin.thName')} required value={name} onChange={(e) => setName(e.target.value)} />
        {!department && <Input label={t('admin.thCode')} required value={code} onChange={(e) => setCode(e.target.value)} hint={t('admin.codeHint')} />}
        {department && <Input label={t('admin.thCode')} value={code} disabled hint={t('admin.codeImmutable')} />}
        <Input label={t('common.location')} value={location} onChange={(e) => setLocation(e.target.value)} placeholder={t('admin.locationExample')} />
        <Textarea label={t('common.description')} value={description} onChange={(e) => setDescription(e.target.value)} />
        {error && <p className="text-xs text-red-600 dark:text-red-400">{error}</p>}
      </div>
    </Dialog>
  );
}
