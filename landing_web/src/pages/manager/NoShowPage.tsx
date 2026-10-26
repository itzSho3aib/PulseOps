import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { appointmentsApi } from '@/api/appointments';
import { mlApi } from '@/api/ml';
import { useAuth } from '@/auth/AuthContext';
import { PageHeader } from '@/components/PageHeader';
import { Alert } from '@/components/ui/Alert';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/Card';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { Skeleton } from '@/components/ui/Skeleton';
import { TBody, TD, TH, THead, TR, Table, TableRowCard } from '@/components/ui/Table';
import { useToast } from '@/components/ui/Toast';
import { AppointmentStatusBadge } from '@/components/StatusBadge';
import { useT, useLang } from '@/i18n';
import { formatDate, localizeDoctorName } from '@/i18n/helpers';
import { cn, formatPercent, formatTime } from '@/lib/utils';
import type { Appointment, NoShowPrediction } from '@/types/api';

export default function NoShowPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const toast = useToast();
  const queryClient = useQueryClient();
  const { managedDepartmentId, hasRole } = useAuth();
  const isManager = hasRole('DEPARTMENT_MANAGER') && !hasRole('HOSPITAL_ADMIN', 'SYSTEM_ADMIN');
  const [predictions, setPredictions] = useState<Record<string, NoShowPrediction>>({});
  const [expanded, setExpanded] = useState<string | null>(null);

  const upcomingQuery = useQuery({
    queryKey: ['appointments', 'no-show-candidates', isManager ? managedDepartmentId : 'all'],
    queryFn: () =>
      appointmentsApi.list({
        date_from: new Date().toISOString().slice(0, 10),
        department_id: isManager && managedDepartmentId ? managedDepartmentId : undefined,
        page_size: 100,
      }),
  });

  const predict = useMutation({
    mutationFn: (appointmentId: string) => mlApi.predictNoShow(appointmentId),
    onSuccess: (p) => {
      setPredictions((prev) => ({ ...prev, [p.appointment_id]: p }));
    },
    onError: (e) => toast.error(t('ml.predictionFailed'), e instanceof Error ? e.message : undefined),
  });

  const items = (upcomingQuery.data?.items ?? []).filter(
    (a) =>
      (a.status === 'BOOKED' || a.status === 'CONFIRMED') &&
      (!isManager || !managedDepartmentId || a.department?.id === managedDepartmentId),
  );

  const riskBadge = (p: number) => {
    const pct = Math.round(p * 100);
    const variant = pct >= 70 ? 'red' : pct >= 40 ? 'amber' : 'green';
    return { pct, variant } as const;
  };

  return (
    <div className="space-y-6">
      <PageHeader
        title={t('nav.noShow')}
        description={t('ml.noShowDesc')}
      />

      <Alert variant="info">
        {t('ml.noShowDisclaimer')}
      </Alert>

      <Card className="rounded-2xl border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl shadow-xs overflow-hidden">
        <CardHeader className="border-b border-slate-100 dark:border-white/[0.06] pb-4">
          <CardTitle className="text-base font-bold text-slate-900 dark:text-white">{t('ml.upcomingAppointments')}</CardTitle>
        </CardHeader>
        <CardContent className="p-0">
          {upcomingQuery.isLoading ? (
            <div className="space-y-2 p-5">
              {Array.from({ length: 5 }).map((_, i) => (
                <Skeleton key={i} className="h-12 rounded-xl" />
              ))}
            </div>
          ) : upcomingQuery.isError ? (
            <div className="p-6">
              <ErrorState
                title={isAr ? 'تعذر تحميل المواعيد' : 'Could not load appointments'}
                description={(upcomingQuery.error as Error)?.message}
                onRetry={() => upcomingQuery.refetch()}
                retryLabel={t('common.retry')}
                className="py-8"
              />
            </div>
          ) : items.length === 0 ? (
            <div className="p-8">
              <EmptyState title={t('ml.noUpcomingForPredict')} description={t('ml.nothingToPredict')} />
            </div>
          ) : (
            <>
              {/* Desktop table */}
              <div className="hidden md:block">
                <Table>
                  <THead>
                    <TR className="hover:bg-transparent">
                      <TH>{t('common.when')}</TH>
                      <TH>{t('common.patient')}</TH>
                      <TH>{t('common.doctor')}</TH>
                      <TH>{t('common.status')}</TH>
                      <TH>{t('ml.risk')}</TH>
                      <TH className="text-end">{t('common.actions')}</TH>
                    </TR>
                  </THead>
                  <TBody>
                    {items.map((a) => <Row key={a.id} a={a} />)}
                  </TBody>
                </Table>
              </div>
              {/* Mobile cards */}
              <div className="md:hidden space-y-2 p-4">
                {items.map((a) => <MobileRow key={a.id} a={a} />)}
              </div>
            </>
          )}
        </CardContent>
      </Card>
    </div>
  );

  function RiskToggle({ a, risk }: { a: Appointment; risk: { pct: number; variant: 'red' | 'amber' | 'green' } | null }) {
    const isOpen = expanded === a.id;
    if (!risk) return <span className="text-xs text-slate-400 dark:text-slate-500">—</span>;
    return (
      <button
        type="button"
        onClick={() => setExpanded(isOpen ? null : a.id)}
        className="inline-flex min-h-11 items-center gap-1.5"
        aria-expanded={isOpen}
      >
        <Badge variant={risk.variant}>{risk.pct}%</Badge>
        <span className="text-[10px] text-slate-400 underline dark:text-slate-500">{isOpen ? t('ml.hide') : t('ml.why')}</span>
      </button>
    );
  }

  function PredictButton({ a }: { a: Appointment }) {
    return (
      <Button
        size="sm"
        variant="secondary"
        className="max-sm:min-h-11"
        loading={predict.isPending && predict.variables === a.id}
        onClick={() => predict.mutate(a.id)}
      >
        {t('ml.predict')}
      </Button>
    );
  }

  function Row({ a }: { a: Appointment }) {
    const prediction = predictions[a.id];
    const risk = prediction ? riskBadge(prediction.probability) : null;
    const isOpen = expanded === a.id;

    return (
      <>
        <TR>
          <TD>
            <div className="font-medium text-slate-800 dark:text-slate-200">{formatDate(a.date, lang)}</div>
            <div className="text-xs text-slate-500 dark:text-slate-400">{formatTime(a.start_time)}</div>
          </TD>
          <TD className="text-xs">{a.patient?.name ?? '—'}</TD>
          <TD className="text-xs">{a.doctor ? localizeDoctorName(a.doctor.name, lang) : '—'}</TD>
          <TD>
            <AppointmentStatusBadge status={a.status} />
          </TD>
          <TD>
            <RiskToggle a={a} risk={risk} />
          </TD>
          <TD className="text-end">
            <PredictButton a={a} />
          </TD>
        </TR>
        {isOpen && prediction && (
          <TR>
            <TD colSpan={6}>
              <div className={cn('rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-900/60 p-4')}>
                <FactorsPanel prediction={prediction} />
              </div>
            </TD>
          </TR>
        )}
      </>
    );
  }

  function MobileRow({ a }: { a: Appointment }) {
    const prediction = predictions[a.id];
    const risk = prediction ? riskBadge(prediction.probability) : null;
    const isOpen = expanded === a.id;

    return (
      <div>
        <TableRowCard
          title={a.patient?.name ?? '—'}
          subtitle={a.doctor ? localizeDoctorName(a.doctor.name, lang) : '—'}
          fields={[
            { label: t('common.when'), value: `${formatDate(a.date, lang)} · ${formatTime(a.start_time)}` },
          ]}
          badge={<AppointmentStatusBadge status={a.status} />}
          action={
            <div className="flex w-full flex-wrap items-center justify-between gap-2">
              <RiskToggle a={a} risk={risk} />
              <PredictButton a={a} />
            </div>
          }
        />
        {isOpen && prediction && (
          <div className="mt-2 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-900/60 p-3">
            <FactorsPanel prediction={prediction} />
          </div>
        )}
      </div>
    );
  }

  function FactorsPanel({ prediction }: { prediction: NoShowPrediction }) {
    return (
      <div className="min-w-0">
        <p className="text-xs font-semibold uppercase tracking-wide text-slate-500 dark:text-slate-400">
          {t('ml.contributingFactors', { version: prediction.model_version })}
        </p>
        <ul className="mt-2 space-y-2">
          {prediction.factors.map((f, i) => (
            <li key={`${f.feature}-${i}`} className="flex flex-col gap-1 text-xs sm:flex-row sm:items-center sm:gap-3">
              <span className="min-w-0 shrink-0 font-medium text-slate-700 dark:text-slate-300 sm:w-56 sm:truncate" title={f.description}>
                {f.feature}
              </span>
              <div className="h-2 min-w-0 flex-1 overflow-hidden rounded-full bg-slate-200 dark:bg-slate-700">
                <div
                  className={cn('h-full rounded-full', f.direction === 'increases' ? 'bg-red-500' : 'bg-emerald-500')}
                  style={{ width: `${Math.min(100, Math.abs(f.impact) * 100)}%` }}
                />
              </div>
              <span className={cn('shrink-0 sm:w-24 sm:text-end', f.direction === 'increases' ? 'text-red-600 dark:text-red-400' : 'text-emerald-600')}>
                {f.direction === 'increases' ? t('ml.increases') : f.direction === 'decreases' ? t('ml.decreases') : f.direction} · {f.impact.toFixed(2)}
              </span>
            </li>
          ))}
          {prediction.factors.length === 0 && <li className="text-xs text-slate-400 dark:text-slate-500">{t('ml.noFactorDetail')}</li>}
        </ul>
      </div>
    );
  }
}
