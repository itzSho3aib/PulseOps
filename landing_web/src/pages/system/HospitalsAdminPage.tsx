import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { hospitalsApi } from '@/api/hospitals';
import { PageHeader } from '@/components/PageHeader';
import { ActiveBadge } from '@/components/StatusBadge';
import { Button } from '@/components/ui/Button';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import { Dialog } from '@/components/ui/Dialog';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { Input } from '@/components/ui/Input';
import { Skeleton } from '@/components/ui/Skeleton';
import { TBody, TD, TH, THead, TR, Table, TableRowCard } from '@/components/ui/Table';
import { useToast } from '@/components/ui/Toast';
import { useT, useLang } from '@/i18n';
import { localizeHospital } from '@/i18n/helpers';
import type { Hospital } from '@/types/api';

export default function HospitalsAdminPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const toast = useToast();
  const queryClient = useQueryClient();
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState<'all' | 'active' | 'inactive'>('all');
  const [editing, setEditing] = useState<Hospital | 'new' | null>(null);
  const [deleting, setDeleting] = useState<Hospital | null>(null);

  const listQuery = useQuery({
    queryKey: ['hospitals', 'admin', search],
    queryFn: () => hospitalsApi.list({ search: search || undefined, page_size: 100 }),
  });

  const invalidate = () => void queryClient.invalidateQueries({ queryKey: ['hospitals'] });

  const removeMutation = useMutation({
    mutationFn: (id: string) => hospitalsApi.remove(id),
    onSuccess: () => {
      invalidate();
      toast.success(t('system.hospitalDeactivated'));
    },
    onError: (e) => toast.error(t('admin.deleteFailed'), e instanceof Error ? e.message : undefined),
  });

  const rawItems = listQuery.data?.items ?? [];
  const items = rawItems.filter((h) => {
    if (statusFilter === 'active' && !h.is_active) return false;
    if (statusFilter === 'inactive' && h.is_active) return false;
    return true;
  });

  const totalHospitals = rawItems.length;
  const activeHospitals = rawItems.filter((h) => h.is_active).length;
  const uniqueCities = new Set(rawItems.map((h) => h.city).filter(Boolean)).size;

  return (
    <div className="space-y-6">
      <PageHeader
        title={t('nav.hospitals')}
        description={t('system.hospitalsDescPage')}
        actions={
          <Button size="sm" className="min-h-10 rounded-xl" onClick={() => setEditing('new')}>
            {t('system.newHospital')}
          </Button>
        }
      />

      {/* KPI Stats Bar */}
      <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
        <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-slate-500 dark:text-slate-400">{isAr ? 'إجمالي المستشفيات' : 'Total Hospitals'}</p>
          <p className="mt-1 text-2xl font-black text-slate-900 dark:text-white font-mono">{totalHospitals}</p>
        </div>
        <div className="rounded-2xl border border-teal-500/20 bg-teal-50/50 dark:bg-teal-950/20 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-teal-700 dark:text-teal-400">{isAr ? 'مستشفيات نشطة' : 'Active Hospitals'}</p>
          <p className="mt-1 text-2xl font-black text-teal-600 dark:text-teal-400 font-mono">{activeHospitals}</p>
        </div>
        <div className="col-span-2 sm:col-span-1 rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-slate-500 dark:text-slate-400">{isAr ? 'مدن ومحافظات' : 'Cities Served'}</p>
          <p className="mt-1 text-2xl font-black text-slate-900 dark:text-white font-mono">{uniqueCities}</p>
        </div>
      </div>

      {/* Search and Filters Bar */}
      <div className="flex flex-wrap items-center gap-3">
        <div className="flex-1 min-w-[200px]">
          <Input
            placeholder={isAr ? 'بحث باسم المستشفى، الكود، المدينة...' : 'Search by hospital name, code, city...'}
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
          title={isAr ? 'تعذر تحميل المستشفيات' : 'Failed to load hospitals'}
          description={listQuery.error instanceof Error ? listQuery.error.message : undefined}
          onRetry={() => listQuery.refetch()}
          retryLabel={t('common.retry')}
        />
      ) : items.length === 0 ? (
        <EmptyState
          title={search ? (isAr ? 'لا توجد نتائج مطابقة' : 'No matching hospitals') : t('system.noHospitals')}
          description={search ? (isAr ? 'جرب البحث بكلمة أخرى أو تعديل فلتر الحالة' : 'Try adjusting your search criteria') : t('system.createFirstFacility')}
        />
      ) : (
        <>
          <div className="hidden overflow-hidden rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl md:block">
            <Table>
              <THead>
                <TR className="hover:bg-transparent bg-slate-50/70 dark:bg-white/[0.02]">
                  <TH>{t('admin.thName')}</TH>
                  <TH>{t('admin.thCode')}</TH>
                  <TH>{t('system.thCity')}</TH>
                  <TH>{t('common.phone')}</TH>
                  <TH>{t('common.status')}</TH>
                  <TH className="text-end">{t('common.actions')}</TH>
                </TR>
              </THead>
              <TBody>
                {items.map((h) => (
                  <TR key={h.id} className="hover:bg-slate-50/60 dark:hover:bg-white/[0.02] transition-colors">
                    <TD>
                      <div className="flex items-center gap-3">
                        <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-teal-50 dark:bg-teal-950/60 text-teal-600 dark:text-teal-400 font-bold border border-teal-100 dark:border-teal-800/40 text-xs">
                          {(h.name || 'H').slice(0, 2).toUpperCase()}
                        </div>
                        <span className="font-bold text-slate-900 dark:text-white">{localizeHospital(h.name, t)}</span>
                      </div>
                    </TD>
                    <TD>
                      <span className="font-mono text-xs font-bold text-teal-600 dark:text-teal-400 px-2 py-0.5 rounded-md bg-teal-50 dark:bg-teal-950/40 border border-teal-200/60 dark:border-teal-800/40">
                        {h.code}
                      </span>
                    </TD>
                    <TD className="text-xs text-slate-600 dark:text-slate-300 font-medium">{h.city ?? '—'}</TD>
                    <TD className="text-xs text-slate-600 dark:text-slate-300 font-mono">{h.phone ?? '—'}</TD>
                    <TD>
                      <ActiveBadge active={h.is_active} />
                    </TD>
                    <TD className="text-end">
                      <div className="flex justify-end gap-1.5">
                        <Button size="sm" variant="secondary" onClick={() => setEditing(h)} className="rounded-xl">
                          {t('common.edit')}
                        </Button>
                        <Button
                          size="sm"
                          variant="ghost"
                          disabled={!h.is_active}
                          onClick={() => setDeleting(h)}
                          className="rounded-xl text-rose-600 dark:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/30"
                        >
                          {t('admin.deactivate')}
                        </Button>
                      </div>
                    </TD>
                  </TR>
                ))}
              </TBody>
            </Table>
          </div>

          <div className="space-y-3 md:hidden">
            {items.map((h) => (
              <TableRowCard
                key={h.id}
                title={localizeHospital(h.name, t)}
                subtitle={h.city ?? undefined}
                fields={[
                  { label: t('admin.thCode'), value: h.code },
                  { label: t('common.phone'), value: h.phone ?? '—' },
                ]}
                badge={<ActiveBadge active={h.is_active} />}
                action={
                  <div className="flex gap-2">
                    <Button size="sm" variant="secondary" onClick={() => setEditing(h)} className="rounded-xl">
                      {t('common.edit')}
                    </Button>
                    <Button
                      size="sm"
                      variant="ghost"
                      disabled={!h.is_active}
                      onClick={() => setDeleting(h)}
                      className="rounded-xl text-rose-600 dark:text-rose-400"
                    >
                      {t('admin.deactivate')}
                    </Button>
                  </div>
                }
              />
            ))}
          </div>
        </>
      )}

      <HospitalDialog
        key={editing === 'new' ? 'new' : editing?.id ?? 'closed'}
        hospital={editing === 'new' || editing === null ? null : editing}
        open={editing !== null}
        onClose={() => setEditing(null)}
        onSaved={invalidate}
      />

      <ConfirmDialog
        open={deleting !== null}
        onClose={() => setDeleting(null)}
        title={t('system.deactivateHospitalTitle')}
        message={t('system.deactivateHospitalMsg', { name: deleting?.name ?? '' })}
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

function HospitalDialog({
  hospital,
  open,
  onClose,
  onSaved,
}: {
  hospital: Hospital | null;
  open: boolean;
  onClose: () => void;
  onSaved: () => void;
}) {
  const toast = useToast();
  const t = useT();
  const [name, setName] = useState(hospital?.name ?? '');
  const [code, setCode] = useState(hospital?.code ?? '');
  const [address, setAddress] = useState(hospital?.address ?? '');
  const [city, setCity] = useState(hospital?.city ?? '');
  const [country, setCountry] = useState(hospital?.country ?? '');
  const [phone, setPhone] = useState(hospital?.phone ?? '');
  const [email, setEmail] = useState(hospital?.email ?? '');
  const [error, setError] = useState<string | null>(null);

  const saveMutation = useMutation({
    mutationFn: () => {
      if (hospital) {
        return hospitalsApi.update(hospital.id, {
          name: name.trim(),
          address: address || null,
          city: city || null,
          country: country || null,
          phone: phone || null,
          email: email || null,
        });
      }
      return hospitalsApi.create({
        name: name.trim(),
        code: code.trim(),
        address: address || null,
        city: city || null,
        country: country || null,
        phone: phone || null,
        email: email || null,
      });
    },
    onSuccess: () => {
      onSaved();
      toast.success(hospital ? t('system.hospitalUpdated') : t('system.hospitalCreated'));
      onClose();
    },
    onError: (e) => setError(e instanceof Error ? e.message : t('admin.saveFailed')),
  });

  return (
    <Dialog
      open={open}
      onClose={onClose}
      title={hospital ? t('system.editHospital', { name: hospital.name }) : t('system.newHospital')}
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
            disabled={!name.trim() || (!hospital && !code.trim())}
          >
            {t('common.save')}
          </Button>
        </>
      }
    >
      <div className="space-y-4">
        <div className="grid gap-4 sm:grid-cols-2">
          <Input label={t('admin.thName')} required value={name} onChange={(e) => setName(e.target.value)} />
          <Input
            label={t('admin.thCode')}
            required={!hospital}
            disabled={Boolean(hospital)}
            value={code}
            onChange={(e) => setCode(e.target.value)}
            hint={hospital ? t('admin.codeImmutable') : t('system.codeHint')}
          />
          <Input label={t('common.city')} value={city} onChange={(e) => setCity(e.target.value)} />
          <Input label={t('common.country')} value={country} onChange={(e) => setCountry(e.target.value)} />
          <Input label={t('common.phone')} value={phone} onChange={(e) => setPhone(e.target.value)} />
          <Input label={t('common.email')} type="email" value={email} onChange={(e) => setEmail(e.target.value)} />
        </div>
        <Input label={t('common.address')} value={address} onChange={(e) => setAddress(e.target.value)} />
        {error && <p className="text-xs text-red-600 dark:text-red-400">{error}</p>}
      </div>
    </Dialog>
  );
}
