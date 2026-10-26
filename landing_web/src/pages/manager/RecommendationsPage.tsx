import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { recommendationsApi } from '@/api/recommendations';
import { PageHeader } from '@/components/PageHeader';
import { RecommendationStatusBadge } from '@/components/StatusBadge';
import { Alert } from '@/components/ui/Alert';
import { Button } from '@/components/ui/Button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/Card';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { Select, Textarea } from '@/components/ui/Input';
import { Skeleton } from '@/components/ui/Skeleton';
import { useAuth } from '@/auth/AuthContext';
import { useT, useLang, safeEnumT } from '@/i18n';
import { formatDateTime, localizeDepartment } from '@/i18n/helpers';
import { useToast } from '@/components/ui/Toast';
import { RECOMMENDATION_STATUSES, type Recommendation, type RecommendationStatus } from '@/types/api';

export default function RecommendationsPage() {
  const t = useT();
  const { lang } = useLang();
  const { hasRole, managedDepartmentId } = useAuth();
  const toast = useToast();
  const queryClient = useQueryClient();
  const isAdmin = hasRole('HOSPITAL_ADMIN');
  const isManager = hasRole('DEPARTMENT_MANAGER') && !isAdmin && !hasRole('SYSTEM_ADMIN');

  const [statusFilter, setStatusFilter] = useState('');
  const [reviewTarget, setReviewTarget] = useState<{ rec: Recommendation; kind: 'approve' | 'reject' } | null>(null);
  const [note, setNote] = useState('');
  const [error, setError] = useState<string | null>(null);

  const listQuery = useQuery({
    queryKey: ['recommendations', statusFilter, isManager ? managedDepartmentId : 'all'],
    queryFn: () =>
      recommendationsApi.list({
        status: (statusFilter || undefined) as RecommendationStatus | undefined,
        department_id: isManager && managedDepartmentId ? managedDepartmentId : undefined,
      }),
  });

  const generate = useMutation({
    mutationFn: () => recommendationsApi.generate(),
    onSuccess: (res) => {
      void queryClient.invalidateQueries({ queryKey: ['recommendations'] });
      toast.success(t('rec.generated'), t('rec.generatedCount', { count: res.created ?? 0 }));
    },
    onError: (e) => toast.error(t('rec.generateFailed'), e instanceof Error ? e.message : undefined),
  });

  const review = useMutation({
    mutationFn: ({ rec, kind, reviewNote }: { rec: Recommendation; kind: 'approve' | 'reject'; reviewNote: string }) =>
      kind === 'approve'
        ? recommendationsApi.approve(rec.id, reviewNote || undefined)
        : recommendationsApi.reject(rec.id, reviewNote || undefined),
    onSuccess: (_data, vars) => {
      void queryClient.invalidateQueries({ queryKey: ['recommendations'] });
      toast.success(vars.kind === 'approve' ? t('rec.approvedToast') : t('rec.rejectedToast'));
      setReviewTarget(null);
      setNote('');
    },
    onError: (e) => setError(e instanceof Error ? e.message : t('rec.reviewFailed')),
  });

  const items = (listQuery.data?.items ?? []).filter(
    (r) => !isManager || !managedDepartmentId || r.department_id === managedDepartmentId,
  );
  const pending = items.filter((r) => r.status === 'PENDING');
  const isAr = lang === 'ar';

  return (
    <div className="space-y-6">
      <PageHeader
        title={t('nav.recommendations')}
        description={t('rec.desc')}
        actions={
          <>
            <div className="w-full sm:w-44">
              <Select value={statusFilter} onChange={(e) => setStatusFilter(e.target.value)} aria-label={t('rec.filterByStatus')} placeholder={t('rec.allStatuses')}>
                {RECOMMENDATION_STATUSES.map((s) => (
                  <option key={s} value={s}>
                    {safeEnumT(t, 'status', s)}
                  </option>
                ))}
              </Select>
            </div>
            {isAdmin && (
              <Button size="sm" className="max-sm:min-h-11" onClick={() => generate.mutate()} loading={generate.isPending}>
                {t('rec.generateNow')}
              </Button>
            )}
          </>
        }
      />

      {listQuery.isLoading ? (
        <div className="grid gap-4 md:grid-cols-2">
          <Skeleton className="h-44" />
          <Skeleton className="h-44" />
        </div>
      ) : listQuery.isError ? (
        <Card>
          <ErrorState
            title={isAr ? 'تعذر تحميل التوصيات' : 'Could not load recommendations'}
            description={(listQuery.error as Error)?.message}
            onRetry={() => listQuery.refetch()}
            retryLabel={t('common.retry')}
            className="py-8"
          />
        </Card>
      ) : items.length === 0 ? (
        <Card>
          <CardContent>
            <EmptyState
              title={t('rec.none')}
              description={isAdmin ? t('rec.generateHint') : t('rec.willAppear')}
            />
          </CardContent>
        </Card>
      ) : (
        <>
          {pending.length > 0 && (
            <Alert variant="warning" title={t('rec.pendingReview', { count: pending.length })}>
              {t('rec.reviewWarning')}
            </Alert>
          )}
          <div className="grid gap-4 md:grid-cols-2">
            {items.map((r) => (
              <Card key={r.id} className="rounded-2xl border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl shadow-xs overflow-hidden">
                <CardHeader className="border-b border-slate-100 dark:border-white/[0.06] pb-3">
                  <CardTitle className="flex items-start justify-between gap-2 text-base font-bold text-slate-900 dark:text-white">
                    <span className="min-w-0 flex-1 break-words">{r.title}</span>
                    <RecommendationStatusBadge status={r.status} />
                  </CardTitle>
                </CardHeader>
                <CardContent className="space-y-3 pt-4">
                  <p className="text-sm font-medium text-slate-600 dark:text-slate-300">{r.description}</p>
                  {r.department_name && <p className="text-xs text-slate-500 dark:text-slate-400 font-semibold">{t('rec.departmentLabel', { name: localizeDepartment(r.department_name, t) })}</p>}
                  {r.proposed_action && (
                    <div className="rounded-xl bg-slate-50 dark:bg-white/[0.03] px-3.5 py-2.5 border border-slate-100 dark:border-white/[0.04]">
                      <p className="text-[10px] font-semibold uppercase tracking-wide text-slate-400 dark:text-slate-500">{t('rec.proposedAction')}</p>
                      <p className="mt-0.5 break-words text-xs text-slate-700 dark:text-slate-300">
                        {r.proposed_action.type ?? 'action'}
                        {r.proposed_action.params
                          ? ` · ${Object.entries(r.proposed_action.params)
                              .map(([k, v]) => `${k}=${String(v)}`)
                              .join(', ')}`
                          : ''}
                      </p>
                    </div>
                  )}
                  {r.review_note && (
                    <p className="text-xs text-slate-500 dark:text-slate-400">
                      <span className="font-medium">{t('rec.reviewNote')}</span> {r.review_note}
                    </p>
                  )}
                  <p className="text-[10px] text-slate-400 dark:text-slate-500">
                    {r.reviewed_at ? t('rec.reviewedAt', { time: formatDateTime(r.reviewed_at, lang) }) : t('rec.createdAt', { time: formatDateTime(r.created_at, lang) })}
                  </p>
                  {r.status === 'PENDING' && (
                    <div className="flex flex-wrap justify-end gap-2 border-t border-slate-100 dark:border-slate-800 pt-3">
                      <Button
                        size="sm"
                        className="max-sm:min-h-11"
                        variant="secondary"
                        onClick={() => {
                          setReviewTarget({ rec: r, kind: 'reject' });
                          setError(null);
                        }}
                      >
                        {t('rec.reject')}
                      </Button>
                      <Button
                        size="sm"
                        className="max-sm:min-h-11"
                        onClick={() => {
                          setReviewTarget({ rec: r, kind: 'approve' });
                          setError(null);
                        }}
                      >
                        {t('rec.approve')}
                      </Button>
                    </div>
                  )}
                </CardContent>
              </Card>
            ))}
          </div>
        </>
      )}

      {/* Review dialog */}
      {reviewTarget && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4" role="dialog" aria-modal="true" aria-label={t('rec.reviewDialog')}>
          <div className="absolute inset-0 bg-slate-900/50" onClick={() => setReviewTarget(null)} aria-hidden="true" />
          <Card className="relative z-10 w-full max-w-md">
            <CardHeader>
              <CardTitle>{reviewTarget.kind === 'approve' ? t('rec.approveTitle') : t('rec.rejectTitle')}</CardTitle>
            </CardHeader>
            <CardContent className="space-y-3">
              <p className="text-sm text-slate-600 dark:text-slate-400">
                {reviewTarget.kind === 'approve'
                  ? t('rec.approveBody')
                  : t('rec.rejectBody')}
              </p>
              <Textarea
                label={reviewTarget.kind === 'reject' ? t('rec.noteRejectLabel') : t('rec.noteOptionalLabel')}
                value={note}
                onChange={(e) => setNote(e.target.value)}
                maxLength={500}
              />
              {error && <p className="text-xs text-red-600 dark:text-red-400">{error}</p>}
              <div className="flex flex-wrap justify-end gap-2 border-t border-slate-100 dark:border-slate-800 pt-3">
                <Button variant="secondary" onClick={() => setReviewTarget(null)} disabled={review.isPending}>
                  {t('common.cancel')}
                </Button>
                <Button
                  variant={reviewTarget.kind === 'approve' ? 'primary' : 'danger'}
                  loading={review.isPending}
                  onClick={() => review.mutate({ rec: reviewTarget.rec, kind: reviewTarget.kind, reviewNote: note.trim() })}
                >
                  {reviewTarget.kind === 'approve' ? t('rec.approve') : t('rec.reject')}
                </Button>
              </div>
            </CardContent>
          </Card>
        </div>
      )}
    </div>
  );
}
