import { useQuery } from '@tanstack/react-query';
import { useAuth } from '@/auth/AuthContext';
import { useT, useLang } from '@/i18n';
import { formatDateTime, localizeHospital } from '@/i18n/helpers';
import { mlApi } from '@/api/ml';
import { useTheme } from '@/theme/ThemeContext';
import { ThemeToggle } from '@/components/ThemeToggle';
import { LanguageSwitcher } from '@/components/LanguageSwitcher';
import { PageHeader } from '@/components/PageHeader';
import { Badge } from '@/components/ui/Badge';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/Card';
import { Skeleton, SkeletonText } from '@/components/ui/Skeleton';

export default function ProfilePage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const { theme } = useTheme();
  const { user, roles, permissions, activeHospital, doctorProfileId, patientProfileId, hasRole } = useAuth();

  const showModels = hasRole('HOSPITAL_ADMIN', 'DEPARTMENT_MANAGER', 'SYSTEM_ADMIN');
  const modelsQuery = useQuery({
    queryKey: ['ml', 'models'],
    queryFn: () => mlApi.models(),
    enabled: showModels,
    retry: false,
  });

  return (
    <div className="mx-auto max-w-4xl space-y-6">
      <PageHeader title={t('nav.profile')} description={t('profile.desc')} />

      {/* User Hero Banner */}
      <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-6 shadow-xs backdrop-blur-xl flex flex-wrap items-center justify-between gap-4">
        <div className="flex items-center gap-4">
          <div className="flex h-16 w-16 shrink-0 items-center justify-center rounded-2xl bg-teal-600 text-xl font-bold text-white shadow-xs">
            {(user?.full_name ?? 'U')
              .split(' ')
              .map((p) => p[0])
              .slice(0, 2)
              .join('')
              .toUpperCase()}
          </div>
          <div className="min-w-0">
            <h2 className="truncate text-lg font-bold text-slate-900 dark:text-white">{user?.full_name}</h2>
            <p className="truncate text-xs font-mono text-slate-500 dark:text-slate-400">{user?.email}</p>
            <div className="mt-2 flex flex-wrap gap-1.5">
              {roles.map((r) => (
                <Badge key={r} variant="teal">
                  {t(`role.${r}`)}
                </Badge>
              ))}
              <Badge variant={user?.is_active ? 'green' : 'gray'} dot>
                {user?.is_active ? t('status.active') : t('status.inactive')}
              </Badge>
            </div>
          </div>
        </div>
      </div>

      {/* Account Info Details */}
      <Card className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl">
        <CardHeader>
          <CardTitle className="text-base font-bold text-slate-900 dark:text-white">{t('profile.account')}</CardTitle>
        </CardHeader>
        <CardContent className="space-y-4">
          <dl className="grid gap-3 sm:grid-cols-2">
            <Field label={t('common.phone')} value={user?.phone ?? '—'} />
            <Field label={t('common.status')} value={user?.is_active ? t('status.active') : t('status.inactive')} />
            <Field label={t('common.activeHospital')} value={activeHospital ? localizeHospital(activeHospital.name, t) : t('profile.noHospital')} />
            <Field
              label={t('profile.scoping')}
              value={doctorProfileId ? t('profile.doctorProfile', { id: doctorProfileId.slice(0, 8) }) : patientProfileId ? t('profile.patientProfile', { id: patientProfileId.slice(0, 8) }) : t('profile.staff')}
            />
          </dl>

          {permissions.length > 0 && (
            <div className="pt-2">
              <p className="mb-2 text-xs font-bold text-slate-700 dark:text-slate-300">{t('profile.permissions')}</p>
              <div className="flex max-h-36 flex-wrap gap-1.5 overflow-y-auto p-3 rounded-xl border border-slate-200/80 dark:border-white/5 bg-slate-50/50 dark:bg-white/[0.02]">
                {permissions.map((p) => (
                  <Badge key={p} variant="gray" className="font-mono text-[10px]">
                    {p}
                  </Badge>
                ))}
              </div>
            </div>
          )}
        </CardContent>
      </Card>

      {/* Preferences & Appearance */}
      <Card className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl">
        <CardHeader>
          <CardTitle className="text-base font-bold text-slate-900 dark:text-white">{t('common.theme')}</CardTitle>
        </CardHeader>
        <CardContent className="space-y-4">
          <div className="flex items-center justify-between gap-4 rounded-xl border border-slate-200/80 dark:border-white/10 bg-slate-50/60 dark:bg-white/[0.02] p-4">
            <div>
              <p className="text-sm font-bold text-slate-900 dark:text-white">{t('common.toggleTheme')}</p>
              <p className="text-xs text-slate-500 dark:text-slate-400">
                {theme === 'dark' ? (isAr ? 'الوضع الليلي (نشط)' : 'Dark Mode (Active)') : (isAr ? 'الوضع النهاري (نشط)' : 'Light Mode (Active)')}
              </p>
            </div>
            <ThemeToggle />
          </div>

          <div className="flex items-center justify-between gap-4 rounded-xl border border-slate-200/80 dark:border-white/10 bg-slate-50/60 dark:bg-white/[0.02] p-4">
            <div>
              <p className="text-sm font-bold text-slate-900 dark:text-white">{t('common.language')}</p>
              <p className="text-xs text-slate-500 dark:text-slate-400">
                {lang === 'ar' ? 'العربية (RTL)' : 'English (LTR)'}
              </p>
            </div>
            <LanguageSwitcher />
          </div>
        </CardContent>
      </Card>

      {showModels && (
        <Card>
          <CardHeader>
            <CardTitle>{t('ml.modelsTitle')}</CardTitle>
          </CardHeader>
          <CardContent>
            {modelsQuery.isLoading ? (
              <SkeletonText lines={2} />
            ) : modelsQuery.isError ? (
              <p className="text-xs text-slate-500 dark:text-slate-400">{t('ml.registryUnavailable')}</p>
            ) : (
              <ul className="space-y-2">
                {(modelsQuery.data ?? []).map((m) => (
                  <li key={m.name} className="flex flex-wrap items-center justify-between gap-2 rounded-lg border border-slate-200 px-3 py-2 dark:border-slate-800">
                    <div className="min-w-0">
                      <p className="truncate text-sm font-medium text-slate-800 dark:text-slate-200">{m.name}</p>
                      <p className="text-[11px] text-slate-500 dark:text-slate-400">
                        {m.version ?? 'v—'} · {m.trained_at ? t('ml.trained', { time: formatDateTime(m.trained_at, lang) }) : t('ml.neverTrained')}
                      </p>
                    </div>
                    {m.metrics && (
                      <div className="flex flex-wrap gap-1.5">
                        {Object.entries(m.metrics).slice(0, 3).map(([k, v]) => (
                          <Badge key={k} variant="gray" className="font-mono text-[10px]">
                            {k}: {typeof v === 'number' ? v.toFixed(3) : String(v)}
                          </Badge>
                        ))}
                      </div>
                    )}
                  </li>
                ))}
                {(modelsQuery.data ?? []).length === 0 && <li className="text-xs text-slate-400 dark:text-slate-500">{t('ml.noModels')}</li>}
              </ul>
            )}
          </CardContent>
        </Card>
      )}
    </div>
  );
}

function Field({ label, value }: { label: string; value: string }) {
  return (
    <div className="rounded-lg bg-slate-50 dark:bg-slate-900/60 px-3 py-2">
      <dt className="text-[10px] font-semibold uppercase tracking-wide text-slate-500 dark:text-slate-400">{label}</dt>
      <dd className="mt-0.5 truncate text-sm font-medium text-slate-800 dark:text-slate-200">{value}</dd>
    </div>
  );
}
