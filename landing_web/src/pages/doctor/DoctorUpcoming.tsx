import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { appointmentsApi } from '@/api/appointments';
import { AppointmentsTable } from '@/components/AppointmentsTable';
import { PageHeader } from '@/components/PageHeader';
import { Card, CardContent } from '@/components/ui/Card';
import { ErrorState } from '@/components/ui/ErrorState';
import { useT, useLang } from '@/i18n';
import { todayStr } from '@/lib/utils';
import { useDoctorScope } from './DoctorDashboard';

export default function DoctorUpcoming() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const scope = useDoctorScope();
  const today = todayStr();

  const [dateFilter, setDateFilter] = useState<'all' | 'today' | 'future'>('all');

  const upcomingQuery = useQuery({
    queryKey: ['appointments', 'doctor-upcoming', scope],
    queryFn: () => appointmentsApi.list({ ...scope, date_from: today, page_size: 100 }),
  });

  const rawItems = upcomingQuery.data?.items ?? [];
  const items = rawItems.filter((a) => {
    if (dateFilter === 'today') return a.date === today;
    if (dateFilter === 'future') return a.date > today;
    return true;
  });

  const todayCount = rawItems.filter((a) => a.date === today).length;
  const futureCount = rawItems.filter((a) => a.date > today).length;

  return (
    <div className="space-y-6">
      <PageHeader title={t('doctor.upcomingTitle')} description={t('doctor.upcomingDesc')} />

      {/* KPI Stats Bar */}
      <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
        <div className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-slate-500 dark:text-slate-400">{isAr ? 'إجمالي القادم' : 'Total Upcoming'}</p>
          <p className="mt-1 text-2xl font-black text-slate-900 dark:text-white font-mono">{rawItems.length}</p>
        </div>
        <div className="rounded-2xl border border-teal-500/20 bg-teal-50/50 dark:bg-teal-950/20 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-teal-700 dark:text-teal-400">{isAr ? 'مواعيد اليوم' : "Today's Schedule"}</p>
          <p className="mt-1 text-2xl font-black text-teal-600 dark:text-teal-400 font-mono">{todayCount}</p>
        </div>
        <div className="col-span-2 sm:col-span-1 rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 p-4 shadow-xs backdrop-blur-xl">
          <p className="text-xs font-semibold text-slate-500 dark:text-slate-400">{isAr ? 'الأيام القادمة' : 'Future Days'}</p>
          <p className="mt-1 text-2xl font-black text-slate-900 dark:text-white font-mono">{futureCount}</p>
        </div>
      </div>

      {/* Filter Tabs */}
      <div className="flex items-center gap-2">
        <button
          type="button"
          onClick={() => setDateFilter('all')}
          className={`rounded-xl px-4 py-2 text-xs font-bold transition-all ${
            dateFilter === 'all'
              ? 'bg-teal-600 text-white shadow-xs'
              : 'border border-slate-200/90 dark:border-white/10 bg-white/80 dark:bg-[#0c182c]/80 text-slate-600 dark:text-slate-400'
          }`}
        >
          {isAr ? 'كافة المواعيد' : 'All Appointments'} ({rawItems.length})
        </button>
        <button
          type="button"
          onClick={() => setDateFilter('today')}
          className={`rounded-xl px-4 py-2 text-xs font-bold transition-all ${
            dateFilter === 'today'
              ? 'bg-teal-600 text-white shadow-xs'
              : 'border border-slate-200/90 dark:border-white/10 bg-white/80 dark:bg-[#0c182c]/80 text-slate-600 dark:text-slate-400'
          }`}
        >
          {isAr ? 'اليوم' : 'Today'} ({todayCount})
        </button>
        <button
          type="button"
          onClick={() => setDateFilter('future')}
          className={`rounded-xl px-4 py-2 text-xs font-bold transition-all ${
            dateFilter === 'future'
              ? 'bg-teal-600 text-white shadow-xs'
              : 'border border-slate-200/90 dark:border-white/10 bg-white/80 dark:bg-[#0c182c]/80 text-slate-600 dark:text-slate-400'
          }`}
        >
          {isAr ? 'الأيام القادمة' : 'Upcoming Days'} ({futureCount})
        </button>
      </div>

      {upcomingQuery.isError ? (
        <Card className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl">
          <CardContent>
            <ErrorState
              title={isAr ? 'تعذر تحميل المواعيد القادمة' : 'Could not load upcoming appointments'}
              description={isAr ? 'حدث خطأ أثناء جلب قائمة مواعيدك القادمة. أعد المحاولة.' : 'Something went wrong while loading your upcoming appointments. Please try again.'}
              onRetry={() => upcomingQuery.refetch()}
              retryLabel={isAr ? 'إعادة المحاولة' : 'Retry'}
            />
          </CardContent>
        </Card>
      ) : (
        <Card className="rounded-2xl border border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 shadow-xs backdrop-blur-xl overflow-hidden">
          <CardContent className="p-0">
            <AppointmentsTable
              appointments={items}
              loading={upcomingQuery.isLoading}
              emptyTitle={t('doctor.nothingUpcoming')}
              emptyDescription={t('doctor.noScheduledAhead')}
            />
          </CardContent>
        </Card>
      )}
    </div>
  );
}
