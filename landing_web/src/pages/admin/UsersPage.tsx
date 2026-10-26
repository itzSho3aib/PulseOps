import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { departmentsApi } from '@/api/departments';
import { usersApi } from '@/api/users';
import { PageHeader } from '@/components/PageHeader';
import { Button } from '@/components/ui/Button';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import { Dialog } from '@/components/ui/Dialog';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { Badge } from '@/components/ui/Badge';
import { Input, Select } from '@/components/ui/Input';
import { Skeleton } from '@/components/ui/Skeleton';
import { TBody, TD, TH, THead, TR, Table, TableRowCard } from '@/components/ui/Table';
import { useToast } from '@/components/ui/Toast';
import { useAuth } from '@/auth/AuthContext';
import { useT, useLang } from '@/i18n';
import { localizeDepartment } from '@/i18n/helpers';
import { ROLES, type Role, type StaffUser } from '@/types/api';

const STAFF_ROLES: Role[] = ROLES.filter((r) => r !== 'PATIENT');

export default function UsersPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const { hasRole, activeHospital } = useAuth();
  const toast = useToast();
  const queryClient = useQueryClient();
  const isSystemAdmin = hasRole('SYSTEM_ADMIN');

  const [roleFilter, setRoleFilter] = useState('');
  const [search, setSearch] = useState('');
  const [creating, setCreating] = useState(false);
  const [deleting, setDeleting] = useState<StaffUser | null>(null);

  const listQuery = useQuery({
    queryKey: ['users', roleFilter, search],
    queryFn: () => usersApi.list({ role: roleFilter || undefined, search: search || undefined, page_size: 50 }),
  });

  const departmentsQuery = useQuery({
    queryKey: ['departments', 'manage', activeHospital?.id],
    queryFn: () => departmentsApi.list(activeHospital?.id ?? ''),
    enabled: !isSystemAdmin && Boolean(activeHospital?.id),
  });

  const invalidate = () => void queryClient.invalidateQueries({ queryKey: ['users'] });

  const removeMutation = useMutation({
    mutationFn: (id: string) => usersApi.remove(id),
    onSuccess: () => {
      invalidate();
      toast.success(t('admin.userRemoved'));
    },
    onError: (e) => toast.error(t('admin.deleteFailed'), e instanceof Error ? e.message : undefined),
  });

  const toggleActive = useMutation({
    mutationFn: ({ id, is_active }: { id: string; is_active: boolean }) => usersApi.update(id, { is_active }),
    onSuccess: () => {
      invalidate();
      toast.success(t('admin.userUpdated'));
    },
    onError: (e) => toast.error(t('admin.updateFailed'), e instanceof Error ? e.message : undefined),
  });

  const items = listQuery.data?.items ?? [];
  const totalUsers = items.length;
  const activeUsers = items.filter((u) => u.is_active).length;
  const roleCounts = items.reduce((acc, u) => {
    if (u.role) acc[u.role] = (acc[u.role] || 0) + 1;
    return acc;
  }, {} as Record<string, number>);

  return (
    <div className="space-y-6">
      <PageHeader
        title={isSystemAdmin ? t('nav.allUsers') : t('nav.users')}
        description={isSystemAdmin ? t('admin.usersDescAll') : t('admin.usersDescStaff')}
        actions={
          <Button size="sm" onClick={() => setCreating(true)} className="min-h-10 rounded-xl">
            {t('admin.newUser')}
          </Button>
        }
      />

      {/* KPI Stats Bar */}
      <div className="grid grid-cols-2 gap-3 sm:grid-cols-4">
        <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-slate-500 dark:text-slate-400">{isAr ? 'إجمالي الحسابات' : 'Total Accounts'}</p>
          <p className="mt-1 text-2xl font-black text-slate-900 dark:text-white font-mono">{totalUsers}</p>
        </div>
        <div className="rounded-2xl border border-teal-500/20 bg-teal-50/50 dark:bg-teal-950/20 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-teal-700 dark:text-teal-400">{isAr ? 'حسابات نشطة' : 'Active Accounts'}</p>
          <p className="mt-1 text-2xl font-black text-teal-600 dark:text-teal-400 font-mono">{activeUsers}</p>
        </div>
        <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-slate-500 dark:text-slate-400">{isAr ? 'كادر الأطباء والتمريض' : 'Clinical Staff'}</p>
          <p className="mt-1 text-2xl font-black text-slate-900 dark:text-white font-mono">
            {(roleCounts['DOCTOR'] || 0) + (roleCounts['NURSE'] || 0)}
          </p>
        </div>
        <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-slate-500 dark:text-slate-400">{isAr ? 'الإدارة والاستقبال' : 'Admin & Front Desk'}</p>
          <p className="mt-1 text-2xl font-black text-slate-900 dark:text-white font-mono">
            {(roleCounts['RECEPTIONIST'] || 0) + (roleCounts['HOSPITAL_ADMIN'] || 0) + (roleCounts['DEPARTMENT_MANAGER'] || 0)}
          </p>
        </div>
      </div>

      {/* Search and Filters Bar */}
      <div className="flex flex-wrap items-center gap-3">
        <div className="flex-1 min-w-[200px]">
          <Input
            placeholder={isAr ? 'بحث بالاسم، البريد الإلكتروني...' : 'Search by name or email...'}
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            className="w-full"
          />
        </div>
        <div className="w-full sm:w-52">
          <Select
            value={roleFilter}
            onChange={(e) => setRoleFilter(e.target.value)}
          >
            <option value="">{isAr ? 'كافة الأدوار والصلاحيات' : 'All Roles & Permissions'}</option>
            {ROLES.map((r) => (
              <option key={r} value={r}>
                {t(`role.${r}`)}
              </option>
            ))}
          </Select>
        </div>
      </div>

      {listQuery.isLoading ? (
        <div className="space-y-2 rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 backdrop-blur-xl">
          {Array.from({ length: 5 }).map((_, i) => (
            <Skeleton key={i} className="h-12 rounded-xl" />
          ))}
        </div>
      ) : listQuery.isError ? (
        <ErrorState
          title={isAr ? 'تعذر تحميل المستخدمين' : 'Failed to load users'}
          description={listQuery.error instanceof Error ? listQuery.error.message : undefined}
          onRetry={() => listQuery.refetch()}
          retryLabel={t('common.retry')}
        />
      ) : items.length === 0 ? (
        <EmptyState title={t('admin.noUsers')} description={t('admin.adjustFilters')} />
      ) : (
        <>
          <div className="hidden overflow-hidden rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl md:block">
            <Table>
              <THead>
                <TR className="hover:bg-transparent bg-slate-50/70 dark:bg-white/[0.02]">
                  <TH>{t('admin.thName')}</TH>
                  <TH>{t('admin.thEmail')}</TH>
                  <TH>{t('admin.thRole')}</TH>
                  {!isSystemAdmin && <TH>{t('admin.thDepartment')}</TH>}
                  <TH>{t('common.status')}</TH>
                  <TH className="text-end">{t('common.actions')}</TH>
                </TR>
              </THead>
              <TBody>
                {items.map((u) => (
                  <TR key={u.id} className="hover:bg-slate-50/60 dark:hover:bg-white/[0.02] transition-colors">
                    <TD>
                      <div className="flex items-center gap-3">
                        <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-teal-50 dark:bg-teal-950/60 text-teal-600 dark:text-teal-400 font-bold border border-teal-100 dark:border-teal-800/40 text-xs">
                          {(u.full_name || 'U').slice(0, 2).toUpperCase()}
                        </div>
                        <span className="font-bold text-slate-900 dark:text-white">{u.full_name}</span>
                      </div>
                    </TD>
                    <TD className="text-xs font-mono text-slate-600 dark:text-slate-300">{u.email}</TD>
                    <TD>
                      {u.role ? (
                        <Badge variant="teal">{t(`role.${u.role}`)}</Badge>
                      ) : (
                        <span className="text-xs text-slate-400 dark:text-slate-500">—</span>
                      )}
                    </TD>
                    {!isSystemAdmin && (
                      <TD className="text-xs font-medium text-slate-600 dark:text-slate-300">
                        {u.department_id?.slice(0, 8) ?? '—'}
                      </TD>
                    )}
                    <TD>
                      <Badge variant={u.is_active ? 'green' : 'gray'} dot>
                        {u.is_active ? t('status.active') : t('status.inactive')}
                      </Badge>
                    </TD>
                    <TD className="text-end">
                      <div className="flex justify-end gap-1.5">
                        <Button
                          size="sm"
                          variant="secondary"
                          disabled={toggleActive.isPending}
                          onClick={() => toggleActive.mutate({ id: u.id, is_active: !u.is_active })}
                          className="rounded-xl"
                        >
                          {u.is_active ? t('admin.deactivate') : t('admin.activate')}
                        </Button>
                        <Button
                          size="sm"
                          variant="ghost"
                          onClick={() => setDeleting(u)}
                          className="rounded-xl text-rose-600 dark:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/30"
                        >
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
            {items.map((u) => (
              <TableRowCard
                key={u.id}
                title={u.full_name}
                subtitle={u.email}
                fields={[
                  { label: t('admin.thRole'), value: u.role ? t(`role.${u.role}`) : '—' },
                  ...(!isSystemAdmin && u.department_id ? [{ label: t('admin.thDepartment'), value: u.department_id.slice(0, 8) }] : []),
                ]}
                badge={
                  <Badge variant={u.is_active ? 'green' : 'gray'} dot>
                    {u.is_active ? t('status.active') : t('status.inactive')}
                  </Badge>
                }
                action={
                  <div className="flex gap-2">
                    <Button
                      size="sm"
                      variant="secondary"
                      disabled={toggleActive.isPending}
                      onClick={() => toggleActive.mutate({ id: u.id, is_active: !u.is_active })}
                      className="rounded-xl"
                    >
                      {u.is_active ? t('admin.deactivate') : t('admin.activate')}
                    </Button>
                    <Button
                      size="sm"
                      variant="ghost"
                      onClick={() => setDeleting(u)}
                      className="rounded-xl text-rose-600 dark:text-rose-400"
                    >
                      {t('common.delete')}
                    </Button>
                  </div>
                }
              />
            ))}
          </div>
        </>
      )}

      <CreateUserDialog
        open={creating}
        onClose={() => setCreating(false)}
        onSaved={invalidate}
        departments={(departmentsQuery.data ?? []).map((d) => ({ id: d.id, name: d.name }))}
      />

      <ConfirmDialog
        open={deleting !== null}
        onClose={() => setDeleting(null)}
        title={t('admin.removeUserTitle')}
        message={t('admin.removeUserMsg', { name: deleting?.full_name ?? '' })}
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

function CreateUserDialog({
  open,
  onClose,
  onSaved,
  departments,
}: {
  open: boolean;
  onClose: () => void;
  onSaved: () => void;
  departments: Array<{ id: string; name: string }>;
}) {
  const toast = useToast();
  const t = useT();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [fullName, setFullName] = useState('');
  const [phone, setPhone] = useState('');
  const [role, setRole] = useState<Role>('RECEPTIONIST');
  const [departmentId, setDepartmentId] = useState('');
  const [error, setError] = useState<string | null>(null);

  const createMutation = useMutation({
    mutationFn: () =>
      usersApi.create({
        email: email.trim(),
        password,
        full_name: fullName.trim(),
        phone: phone || null,
        role,
        department_id: departmentId || null,
      }),
    onSuccess: () => {
      onSaved();
      toast.success(t('admin.userCreated'));
      setEmail('');
      setPassword('');
      setFullName('');
      setPhone('');
      onClose();
    },
    onError: (e) => setError(e instanceof Error ? e.message : t('admin.createFailed')),
  });

  return (
    <Dialog
      open={open}
      onClose={onClose}
      title={t('admin.newUser')}
      footer={
        <>
          <Button variant="secondary" onClick={onClose} disabled={createMutation.isPending}>
            {t('common.cancel')}
          </Button>
          <Button
            onClick={() => {
              setError(null);
              createMutation.mutate();
            }}
            loading={createMutation.isPending}
            disabled={!email.trim() || password.length < 8 || !fullName.trim()}
          >
            {t('admin.create')}
          </Button>
        </>
      }
    >
      <div className="space-y-4">
        <Input label={t('common.fullName')} required value={fullName} onChange={(e) => setFullName(e.target.value)} />
        <Input label={t('common.email')} type="email" required value={email} onChange={(e) => setEmail(e.target.value)} />
        <Input label={t('common.password')} type="password" required value={password} onChange={(e) => setPassword(e.target.value)} hint={t('admin.min8Chars')} />
        <Input label={t('common.phone')} value={phone} onChange={(e) => setPhone(e.target.value)} />
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
          <Select label={t('admin.roleLabel')} required value={role} onChange={(e) => setRole(e.target.value as Role)}>
            {STAFF_ROLES.map((r) => (
              <option key={r} value={r}>
                {t(`role.${r}`)}
              </option>
            ))}
          </Select>
          <Select
            label={t('common.department')}
            value={departmentId}
            onChange={(e) => setDepartmentId(e.target.value)}
            placeholder="—"
            disabled={departments.length === 0}
            hint={departments.length === 0 ? t('admin.noDepartmentsConfigured') : undefined}
          >
            {departments.map((d) => (
              <option key={d.id} value={d.id}>
                {localizeDepartment(d.name, t)}
              </option>
            ))}
          </Select>
        </div>
        {error && <p className="text-xs text-red-600 dark:text-red-400">{error}</p>}
      </div>
    </Dialog>
  );
}
