import { useQuery } from '@tanstack/react-query';
import { useState } from 'react';
import { Link } from 'react-router-dom';
import { departmentsApi } from '@/api/departments';
import { hospitalsApi } from '@/api/hospitals';
import { PageHeader } from '@/components/PageHeader';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { Card, CardContent } from '@/components/ui/Card';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { Input } from '@/components/ui/Input';
import { Skeleton, SkeletonCard } from '@/components/ui/Skeleton';
import { IconBuilding, IconCalendar, IconMapPin, IconPhone, IconSearch } from '@/components/ui/icons';
import { useDebounce } from '@/hooks/useDebounce';
import { useT, useLang } from '@/i18n';
import { localizeDepartment, localizeHospital } from '@/i18n/helpers';

export default function HospitalSearch() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const [search, setSearch] = useState('');
  const [city, setCity] = useState('');
  const [openId, setOpenId] = useState<string | null>(null);
  const debouncedSearch = useDebounce(search, 300);

  const hospitalsQuery = useQuery({
    queryKey: ['hospitals', 'browse', debouncedSearch, city],
    queryFn: () => hospitalsApi.list({ search: debouncedSearch || undefined, city: city || undefined, page_size: 50 }),
  });

  const detailQuery = useQuery({
    queryKey: ['hospital', openId],
    queryFn: () => hospitalsApi.get(openId as string),
    enabled: Boolean(openId),
  });

  const hospitals = hospitalsQuery.data?.items ?? [];

  return (
    <div className="mx-auto max-w-5xl space-y-6">
      <PageHeader title={t('nav.findHospitals')} description={t('patient.findHospitalsDesc')} />

      {/* Search Toolbar */}
      <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl">
        <div className="grid gap-3 sm:grid-cols-2">
          <Input
            label={t('common.search')}
            placeholder={isAr ? 'ابحث باسم المستشفى أو الكود...' : 'Search by hospital name or code...'}
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            leading={<IconSearch size={16} />}
          />
          <Input
            label={t('common.city')}
            placeholder={isAr ? 'المدينة (مثل: القاهرة، الإسكندرية...)' : 'City (e.g. Cairo, Alexandria...)'}
            value={city}
            onChange={(e) => setCity(e.target.value)}
          />
        </div>
      </div>

      {hospitalsQuery.isLoading ? (
        <div className="grid gap-4 sm:grid-cols-2">
          <SkeletonCard />
          <SkeletonCard />
        </div>
      ) : hospitalsQuery.isError ? (
        <Card className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl">
          <CardContent>
            <ErrorState
              title={isAr ? 'تعذر تحميل المستشفيات' : 'Could not load hospitals'}
              description={isAr ? 'حدث خطأ أثناء جلب قائمة المستشفيات. تحقق من اتصالك وأعد المحاولة.' : 'Something went wrong while loading hospitals. Check your connection and try again.'}
              onRetry={() => hospitalsQuery.refetch()}
              retryLabel={isAr ? 'إعادة المحاولة' : 'Retry'}
            />
          </CardContent>
        </Card>
      ) : hospitals.length === 0 ? (
        <Card className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl">
          <CardContent>
            <EmptyState title={t('patient.noHospitalsMatch')} description={t('patient.tryDifferentName')} icon={<IconBuilding size={22} />} />
          </CardContent>
        </Card>
      ) : (
        <ul className="grid gap-4 sm:grid-cols-2">
          {hospitals.map((h) => (
            <li key={h.id}>
              <Card className="h-full rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl transition-all hover:border-teal-500/40">
                <CardContent className="p-5">
                  <div className="flex items-start justify-between gap-3">
                    <div className="flex items-center gap-3">
                      <div className="flex h-11 w-11 shrink-0 items-center justify-center rounded-xl bg-teal-50 dark:bg-teal-950/60 text-teal-600 dark:text-teal-400 font-bold border border-teal-100 dark:border-teal-800/40 text-sm">
                        {(h.name || 'H').slice(0, 2).toUpperCase()}
                      </div>
                      <div>
                        <h2 className="text-sm sm:text-base font-bold text-slate-900 dark:text-white">
                          {localizeHospital(h.name, t)}
                        </h2>
                        <span className="font-mono text-[11px] text-teal-600 dark:text-teal-400 font-bold">{h.code}</span>
                      </div>
                    </div>
                    {h.city && (
                      <span className="rounded-full bg-teal-50 dark:bg-teal-950/40 border border-teal-200/60 dark:border-teal-800/40 px-2.5 py-0.5 text-[11px] font-bold text-teal-700 dark:text-teal-300 shrink-0">
                        {h.city}
                      </span>
                    )}
                  </div>

                  <p className="mt-3 flex items-center gap-1.5 text-xs text-slate-500 dark:text-slate-400">
                    <IconMapPin size={13} className="text-teal-500 shrink-0" />
                    <span>{[h.address, h.city, h.country].filter(Boolean).join(', ') || '—'}</span>
                  </p>

                  {h.phone && (
                    <p className="mt-1 flex items-center gap-1.5 text-xs text-slate-500 dark:text-slate-400">
                      <IconPhone size={13} className="text-teal-500 shrink-0" />
                      <span dir="ltr" className="font-mono">{h.phone}</span>
                    </p>
                  )}

                  <div className="mt-4 flex flex-wrap items-center gap-2">
                    <Link to={`/book?hospital=${h.id}`}>
                      <Button size="sm" variant="primary" className="min-h-10 rounded-xl text-xs gap-1.5 shadow-xs">
                        <IconCalendar size={13} />
                        {isAr ? 'حجز موعد' : t('patient.bookHere')}
                      </Button>
                    </Link>
                    <Button
                      size="sm"
                      variant="secondary"
                      className="min-h-11 rounded-xl text-xs"
                      onClick={() => setOpenId(openId === h.id ? null : h.id)}
                    >
                      {openId === h.id ? t('patient.hideDepartments') : t('patient.viewDepartments')}
                    </Button>
                  </div>

                  {openId === h.id && (
                    <div className="mt-4 border-t border-slate-100 dark:border-slate-800/80 pt-3.5">
                      {detailQuery.isLoading ? (
                        <Skeleton className="h-20 rounded-xl" />
                      ) : detailQuery.isError ? (
                        <div className="flex items-center justify-between gap-2 rounded-xl border border-red-500/20 bg-red-500/5 px-3 py-2">
                          <span className="text-xs font-semibold text-red-600 dark:text-red-400">
                            {isAr ? 'تعذر تحميل الأقسام' : 'Could not load departments'}
                          </span>
                          <button
                            type="button"
                            onClick={() => detailQuery.refetch()}
                            className="inline-flex min-h-11 items-center text-xs font-bold text-teal-600 dark:text-teal-400 hover:underline"
                          >
                            {isAr ? 'إعادة المحاولة ↻' : 'Retry ↻'}
                          </button>
                        </div>
                      ) : (
                        <div className="space-y-2">
                          <span className="text-[11px] font-bold text-slate-400 dark:text-slate-500 uppercase tracking-wider block">
                            {isAr ? 'العيادات والأقسام المتاحة' : 'Available Departments'}
                          </span>
                          <ul className="space-y-1.5">
                            {(detailQuery.data?.departments ?? []).map((d) => (
                              <li
                                key={d.id}
                                className="flex items-center justify-between rounded-xl bg-slate-50 dark:bg-slate-800/50 px-3 py-2 text-xs transition-colors hover:bg-slate-100 dark:hover:bg-slate-800"
                              >
                                <span className="font-semibold text-slate-800 dark:text-slate-200">
                                  {localizeDepartment(d.name, t)}
                                </span>
                                <Link
                                  to={`/book?hospital=${h.id}&department=${d.id}`}
                                  className="inline-flex min-h-11 items-center text-[11px] font-bold text-teal-600 dark:text-teal-400 hover:underline"
                                >
                                  {isAr ? 'حجز بالعيادة ←' : 'Book Clinic →'}
                                </Link>
                              </li>
                            ))}
                            {(detailQuery.data?.departments ?? []).length === 0 && (
                              <li className="text-xs text-slate-400 dark:text-slate-500 py-1">
                                {t('patient.noDepartmentsListed')}
                              </li>
                            )}
                          </ul>
                        </div>
                      )}
                    </div>
                  )}
                </CardContent>
              </Card>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}
