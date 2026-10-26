import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useEffect, useRef, useState } from 'react';
import { ragApi } from '@/api/rag';
import { PageHeader } from '@/components/PageHeader';
import { Alert } from '@/components/ui/Alert';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/Card';
import { ConfirmDialog } from '@/components/ui/ConfirmDialog';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';
import { Input, Select } from '@/components/ui/Input';
import { Skeleton } from '@/components/ui/Skeleton';
import { TBody, TD, TH, THead, TR, Table, TableRowCard } from '@/components/ui/Table';
import { useToast } from '@/components/ui/Toast';
import { DOCUMENT_TYPES, type DocumentType, type RagDocument, type RagSearchResult } from '@/types/api';
import { useT, useLang, safeEnumT } from '@/i18n';
import { formatDateTime } from '@/i18n/helpers';
import { formatBytes } from '@/lib/utils';
import { IconFileText, IconSearch, IconUpload } from '@/components/ui/icons';

const PROCESSING_STATUSES = new Set(['PENDING', 'PROCESSING']);

export default function RagDocumentsPage() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const toast = useToast();
  const queryClient = useQueryClient();

  const [deleting, setDeleting] = useState<RagDocument | null>(null);
  const fileRef = useRef<HTMLInputElement>(null);
  const [file, setFile] = useState<File | null>(null);
  const [documentType, setDocumentType] = useState<DocumentType>('RULES');
  const [version, setVersion] = useState('');

  const listQuery = useQuery({
    queryKey: ['rag', 'documents'],
    queryFn: () => ragApi.list(),
    refetchInterval: (query) => {
      const items = query.state.data?.items ?? [];
      return items.some((d) => PROCESSING_STATUSES.has(d.status)) ? 4000 : false;
    },
  });

  const uploadMutation = useMutation({
    mutationFn: () => {
      if (!file) throw new Error(t('rag.choosePdfFirst'));
      return ragApi.upload(file, documentType, version ? Number(version) : undefined);
    },
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['rag'] });
      toast.success(t('rag.uploadStarted'), t('rag.processingMessage'));
      setFile(null);
      setVersion('');
      if (fileRef.current) fileRef.current.value = '';
    },
    onError: (e) => toast.error(t('rag.uploadFailed'), e instanceof Error ? e.message : undefined),
  });

  const removeMutation = useMutation({
    mutationFn: (id: string) => ragApi.remove(id),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['rag'] });
      toast.success(t('rag.docDeleted'));
    },
    onError: (e) => toast.error(t('admin.deleteFailed'), e instanceof Error ? e.message : undefined),
  });

  const items = listQuery.data?.items ?? [];

  return (
    <div className="space-y-6">
      <PageHeader title={t('nav.ragDocuments')} description={t('rag.desc')} />

      <Card className="rounded-2xl border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl shadow-xs">
        <CardHeader className="border-b border-slate-100 dark:border-white/[0.06] pb-4">
          <CardTitle className="text-base font-bold text-slate-900 dark:text-white">{t('rag.uploadDocument')}</CardTitle>
        </CardHeader>
        <CardContent className="pt-4">
          <div className="grid gap-3 sm:flex sm:flex-wrap sm:items-end sm:gap-3">
            <div className="sm:w-64">
              <label htmlFor="rag-file" className="mb-1.5 block text-xs font-semibold text-slate-700 dark:text-slate-300">
                {t('rag.pdfFile')}
              </label>
              <input
                id="rag-file"
                ref={fileRef}
                type="file"
                accept="application/pdf"
                onChange={(e) => setFile(e.target.files?.[0] ?? null)}
                className="w-full min-h-11 rounded-xl border border-slate-200 bg-white px-3 py-2 text-xs text-slate-700 file:me-3 file:rounded-lg file:border-0 file:bg-teal-50 file:px-3 file:py-1.5 file:text-xs file:font-semibold file:text-teal-700 hover:file:bg-teal-100 dark:border-white/10 dark:bg-slate-900 dark:text-slate-300 dark:file:bg-teal-950/60 dark:file:text-teal-300"
              />
            </div>
            <div className="sm:w-52">
              <Select label={t('rag.documentType')} value={documentType} onChange={(e) => setDocumentType(e.target.value as DocumentType)}>
                {DOCUMENT_TYPES.map((dt) => (
                  <option key={dt} value={dt}>
                    {safeEnumT(t, 'rag.type', dt)}
                  </option>
                ))}
              </Select>
            </div>
            <div className="sm:w-28">
              <Input label={t('rag.version')} type="number" min={1} value={version} onChange={(e) => setVersion(e.target.value)} />
            </div>
            <Button className="w-full min-h-11 sm:w-auto rounded-xl" onClick={() => uploadMutation.mutate()} loading={uploadMutation.isPending} disabled={!file}>
              <IconUpload size={15} /> {t('rag.upload')}
            </Button>
          </div>
        </CardContent>
      </Card>

      <Card className="rounded-2xl border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl shadow-xs overflow-hidden">
        <CardContent className="p-0">
          {listQuery.isLoading ? (
            <div className="space-y-2 p-5">
              {Array.from({ length: 3 }).map((_, i) => (
                <Skeleton key={i} className="h-12 rounded-xl" />
              ))}
            </div>
          ) : listQuery.isError ? (
            <div className="p-6">
              <ErrorState
                title={isAr ? 'تعذر تحميل المستندات' : 'Failed to load documents'}
                description={listQuery.error instanceof Error ? listQuery.error.message : undefined}
                onRetry={() => listQuery.refetch()}
                retryLabel={t('common.retry')}
              />
            </div>
          ) : items.length === 0 ? (
            <div className="p-8">
              <EmptyState title={t('rag.noDocuments')} description={t('rag.uploadFirst')} icon={<IconFileText size={22} />} />
            </div>
          ) : (
            <>
              <div className="hidden md:block">
                <Table>
                  <THead>
                    <TR className="hover:bg-transparent">
                      <TH>{t('rag.thFile')}</TH>
                      <TH>{t('rag.thType')}</TH>
                      <TH>{t('rag.version')}</TH>
                      <TH>{t('rag.thPages')}</TH>
                      <TH>{t('rag.thSize')}</TH>
                      <TH>{t('common.status')}</TH>
                      <TH>{t('rag.thUploaded')}</TH>
                      <TH className="text-end">{t('common.actions')}</TH>
                    </TR>
                  </THead>
                  <TBody>
                    {items.map((d) => (
                      <TR key={d.id}>
                        <TD className="max-w-56">
                          <div className="flex items-center gap-2">
                            <IconFileText size={15} className="shrink-0 text-slate-400 dark:text-slate-500" />
                            <span className="truncate font-medium text-slate-800 dark:text-slate-200" title={d.filename}>
                              {d.filename}
                            </span>
                          </div>
                          {d.error && <p className="mt-0.5 text-[10px] text-red-600 dark:text-red-400">{d.error}</p>}
                        </TD>
                        <TD className="text-xs">{safeEnumT(t, 'rag.type', d.document_type)}</TD>
                        <TD>v{d.version}</TD>
                        <TD>{d.page_count ?? '—'}</TD>
                        <TD className="text-xs">{formatBytes(d.size_bytes)}</TD>
                        <TD>
                          <StatusBadge status={d.status} />
                        </TD>
                        <TD className="text-xs text-slate-500 dark:text-slate-400">{formatDateTime(d.created_at, lang)}</TD>
                        <TD className="text-end">
                          <Button size="sm" variant="ghost" onClick={() => setDeleting(d)}>
                            {t('common.delete')}
                          </Button>
                        </TD>
                      </TR>
                    ))}
                  </TBody>
                </Table>
              </div>

              <div className="space-y-2 p-4 md:hidden">
                {items.map((d) => (
                  <TableRowCard
                    key={d.id}
                    title={d.filename}
                    subtitle={`${safeEnumT(t, 'rag.type', d.document_type)} · v${d.version}`}
                    fields={[
                      { label: t('rag.thPages'), value: String(d.page_count ?? '—') },
                      { label: t('rag.thSize'), value: formatBytes(d.size_bytes) },
                      { label: t('rag.thUploaded'), value: formatDateTime(d.created_at, lang) },
                    ]}
                    badge={<StatusBadge status={d.status} />}
                    action={
                      <Button size="md" variant="ghost" onClick={() => setDeleting(d)}>
                        {t('common.delete')}
                      </Button>
                    }
                  />
                ))}
              </div>
            </>
          )}
        </CardContent>
      </Card>

      <TestSearchPanel />

      <ConfirmDialog
        open={deleting !== null}
        onClose={() => setDeleting(null)}
        title={t('rag.deleteDocument')}
        message={t('rag.deleteDocMsg', { name: deleting?.filename ?? '' })}
        confirmLabel={t('common.delete')}
        variant="danger"
        onConfirm={async () => {
          if (!deleting) return;
          await removeMutation.mutateAsync(deleting.id);
        }}
      />
    </div>
  );
}

function StatusBadge({ status }: { status: string }) {
  const t = useT();
  const variant =
    status === 'READY' ? 'green' : status === 'FAILED' ? 'red' : status === 'PROCESSING' ? 'amber' : 'gray';
  return (
    <Badge variant={variant} dot={status === 'PROCESSING'}>
      {safeEnumT(t, 'status', status)}
    </Badge>
  );
}

function TestSearchPanel() {
  const t = useT();
  const [query, setQuery] = useState('');
  const [results, setResults] = useState<RagSearchResult[] | null>(null);
  const [degradedMessage, setDegradedMessage] = useState<string | null>(null);

  const searchMutation = useMutation({
    mutationFn: () => ragApi.search(query.trim(), 4),
    onSuccess: (res) => {
      setResults(res.results);
      setDegradedMessage(res.degraded ? (res.message ?? t('rag.searchDegraded')) : null);
    },
    onError: () => setResults([]),
  });

  return (
    <Card className="rounded-2xl border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-[#0c182c]/90 backdrop-blur-xl shadow-xs">
      <CardHeader className="border-b border-slate-100 dark:border-white/[0.06] pb-4">
        <CardTitle className="flex items-center gap-2 text-base font-bold text-slate-900 dark:text-white">
          <IconSearch size={15} /> {t('rag.testSemanticSearch')}
        </CardTitle>
      </CardHeader>
      <CardContent className="space-y-4 pt-4">
        <form
          className="flex flex-col gap-3 sm:flex-row sm:flex-wrap sm:items-end"
          onSubmit={(e) => {
            e.preventDefault();
            if (query.trim().length >= 2) searchMutation.mutate();
          }}
        >
          <div className="w-full sm:min-w-64 sm:flex-1">
            <Input
              label={t('rag.query')}
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              placeholder={t('rag.queryExample')}
            />
          </div>
          <Button type="submit" className="min-h-11 w-full sm:w-auto" loading={searchMutation.isPending} disabled={query.trim().length < 2}>
            {t('common.search')}
          </Button>
        </form>

        {degradedMessage && <Alert variant="warning">{degradedMessage}</Alert>}

        {results === null ? null : results.length === 0 ? (
          <p className="text-xs text-slate-400 dark:text-slate-500">{t('rag.noResults')}</p>
        ) : (
          <ul className="space-y-2">
            {results.map((r, i) => (
              <li key={`${r.document_id}-${i}`} className="rounded-lg border border-slate-200 dark:border-slate-800 px-3 py-2.5">
                <div className="flex flex-wrap items-center gap-2 text-xs">
                  <IconFileText size={13} className="text-slate-400 dark:text-slate-500" />
                  <span className="font-medium text-slate-800 dark:text-slate-200">{r.filename}</span>
                  <span className="rounded bg-slate-100 dark:bg-slate-800 px-1.5 py-0.5 text-[10px] text-slate-500 dark:text-slate-400">p. {r.page_number}</span>
                  <span className="rounded bg-slate-100 dark:bg-slate-800 px-1.5 py-0.5 text-[10px] text-slate-500 dark:text-slate-400">{t('rag.chunk', { index: r.chunk_index })}</span>
                  <Badge variant="teal">{t('rag.score', { score: r.score.toFixed(3) })}</Badge>
                  {r.injection_flagged && <Badge variant="red">{t('rag.flagged')}</Badge>}
                </div>
                <p className="mt-1.5 line-clamp-3 text-xs text-slate-600 dark:text-slate-400">{r.content}</p>
              </li>
            ))}
          </ul>
        )}
      </CardContent>
    </Card>
  );
}
