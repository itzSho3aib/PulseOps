import { useQuery } from '@tanstack/react-query';
import { Link } from 'react-router-dom';
import { appointmentsApi } from '@/api/appointments';
import { AppointmentsTable } from '@/components/AppointmentsTable';
import { PageHeader } from '@/components/PageHeader';
import { Button } from '@/components/ui/Button';
import { Card, CardContent } from '@/components/ui/Card';
import { ErrorState } from '@/components/ui/ErrorState';
import { Tabs } from '@/components/ui/Tabs';
import { IconCalendarPlus } from '@/components/ui/icons';
import { useT, useLang } from '@/i18n';
import { todayStr } from '@/lib/utils';

export default function MyAppointments() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const today = todayStr();

  const upcomingQuery = useQuery({
    queryKey: ['appointments', 'patient', 'page', 'upcoming'],
    queryFn: () =>
      appointmentsApi.list({ mine: true, date_from: today, page_size: 50 }),
  });

  const historyQuery = useQuery({
    queryKey: ['appointments', 'patient', 'page', 'history'],
    queryFn: () => appointmentsApi.list({ mine: true, date_to: today, page_size: 50 }),
  });

  return (
    <div>
      <PageHeader
        title={t('nav.myAppointments')}
        description={t('patient.myAppointmentsPageDesc')}
        actions={
          <Link to="/book">
            <Button size="sm" className="min-h-11 rounded-xl">
              <IconCalendarPlus size={15} /> {t('patient.bookNew')}
            </Button>
          </Link>
        }
      />
      <Card>
        <CardContent>
          <Tabs
            items={[
              {
                id: 'upcoming',
                label: t('patient.upcomingTab'),
                content: upcomingQuery.isError ? (
                  <ErrorState
                    title={isAr ? 'تعذر تحميل المواعيد القادمة' : 'Could not load upcoming appointments'}
                    description={isAr ? 'حدث خطأ أثناء جلب مواعيدك القادمة. أعد المحاولة.' : 'Something went wrong while fetching your upcoming appointments. Please try again.'}
                    onRetry={() => upcomingQuery.refetch()}
                    retryLabel={isAr ? 'إعادة المحاولة' : 'Retry'}
                  />
                ) : (
                  <AppointmentsTable
                    appointments={(upcomingQuery.data?.items ?? [])
                      .filter((a) => a.status === 'BOOKED' || a.status === 'CONFIRMED' || a.status === 'ARRIVED' || a.status === 'WAITING' || a.status === 'IN_CONSULTATION')
                      .sort((a, b) => (a.date || '').localeCompare(b.date || '') || (a.start_time || '').localeCompare(b.start_time || ''))}
                    loading={upcomingQuery.isLoading}
                    showDepartment={false}
                    showHospital
                    emptyTitle={t('patient.noUpcoming')}
                    emptyDescription={t('patient.bookToSee')}
                  />
                ),
              },
              {
                id: 'history',
                label: t('patient.historyTab'),
                content: historyQuery.isError ? (
                  <ErrorState
                    title={isAr ? 'تعذر تحميل سجل المواعيد' : 'Could not load appointment history'}
                    description={isAr ? 'حدث خطأ أثناء جلب سجل مواعيدك. أعد المحاولة.' : 'Something went wrong while fetching your appointment history. Please try again.'}
                    onRetry={() => historyQuery.refetch()}
                    retryLabel={isAr ? 'إعادة المحاولة' : 'Retry'}
                  />
                ) : (
                  <AppointmentsTable
                    appointments={(historyQuery.data?.items ?? []).filter(
                      (a) => a.status === 'COMPLETED' || a.status === 'CANCELLED' || a.status === 'NO_SHOW' || a.status === 'RESCHEDULED',
                    )}
                    loading={historyQuery.isLoading}
                    showDepartment={false}
                    showHospital
                    emptyTitle={t('patient.noPast')}
                    emptyDescription={t('patient.historyWillAppear')}
                  />
                ),
              },
            ]}
          />
        </CardContent>
      </Card>
      <p className="mt-3 text-xs text-slate-400 dark:text-slate-500">{t('patient.checkinTip')}</p>
    </div>
  );
}
