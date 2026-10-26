import JsBarcode from 'jsbarcode';
import { useEffect, useRef, useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { patientsApi, type PatientBarcode } from '@/api/patients';
import { Dialog } from '@/components/ui/Dialog';
import { IconBarcode, IconRefresh, IconShield } from '@/components/ui/icons';
import { useLang } from '@/i18n';

export function Code128Barcode({ value, expanded = false }: { value: string; expanded?: boolean }) {
  const svgRef = useRef<SVGSVGElement>(null);

  useEffect(() => {
    if (!svgRef.current || !value) return;
    try {
      JsBarcode(svgRef.current, value, {
        format: 'CODE128',
        displayValue: false,
        height: expanded ? 96 : 58,
        margin: expanded ? 14 : 8,
        width: expanded ? 2.35 : 1.5,
        lineColor: '#0f172a',
        background: '#ffffff',
      });
    } catch {
      // The API validates this value; retaining an empty SVG is safer than
      // rendering an arbitrary string as a barcode if it is ever malformed.
      svgRef.current.replaceChildren();
    }
  }, [expanded, value]);

  return <svg ref={svgRef} aria-label={`Code 128 barcode: ${value}`} role="img" className="max-w-full" />;
}

function BarcodeSurface({ barcode, expanded = false }: { barcode: PatientBarcode; expanded?: boolean }) {
  const { lang } = useLang();
  const isAr = lang === 'ar';
  return (
    <div className={expanded ? 'rounded-2xl border border-slate-200 bg-white p-5 text-slate-900 shadow-inner' : 'rounded-xl border border-slate-200 bg-white p-3 text-slate-900'}>
      <Code128Barcode value={barcode.barcode_value} expanded={expanded} />
      <div className="mt-2 flex items-center justify-between gap-2">
        <span className="font-mono text-[11px] font-bold tracking-[0.18em] text-slate-700" dir="ltr">
          {barcode.patient_identifier}
        </span>
        <span className="text-[10px] font-semibold text-slate-400">CODE 128</span>
      </div>
      {expanded && (
        <p className="mt-3 text-xs leading-5 text-slate-500">
          {isAr
            ? 'اعرض هذا الرمز عند الاستقبال. لا يحتوي الرمز على بياناتك الطبية.'
            : 'Show this code at reception. The code contains no clinical information.'}
        </p>
      )}
    </div>
  );
}

/** Patient-owned identity barcode. The value is fetched from the live account, never fabricated on the client. */
export function PatientBarcodeCard() {
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const [open, setOpen] = useState(false);
  const barcodeQuery = useQuery({
    queryKey: ['patients', 'me', 'barcode'],
    queryFn: () => patientsApi.myBarcode(),
    staleTime: 5 * 60_000,
  });

  return (
    <>
      <section className="overflow-hidden rounded-3xl border border-indigo-100 bg-gradient-to-br from-indigo-50 via-white to-teal-50 p-4 shadow-sm dark:border-indigo-900/45 dark:from-[#111c34] dark:via-[#0c182c] dark:to-[#0c2529] sm:p-5">
        <div className="flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
          <div className="flex min-w-0 items-start gap-3">
            <span className="flex h-11 w-11 shrink-0 items-center justify-center rounded-2xl bg-indigo-600 text-white shadow-lg shadow-indigo-500/20">
              <IconBarcode size={21} />
            </span>
            <div>
              <h2 className="text-sm font-black text-slate-900 dark:text-white">
                {isAr ? 'بطاقة الحضور الذكية' : 'Smart arrival pass'}
              </h2>
              <p className="mt-1 text-xs leading-5 text-slate-600 dark:text-slate-300">
                {isAr ? 'باركود شخصي آمن لتسجيل حضورك بسرعة عند الاستقبال.' : 'Your secure personal barcode for faster reception check-in.'}
              </p>
            </div>
          </div>
          {barcodeQuery.isLoading ? (
            <div className="h-10 w-36 animate-pulse rounded-xl bg-slate-200/70 dark:bg-white/10" />
          ) : barcodeQuery.data ? (
            <button
              type="button"
              onClick={() => setOpen(true)}
              className="inline-flex min-h-10 items-center justify-center gap-2 rounded-xl bg-slate-900 px-4 py-2 text-xs font-black text-white shadow-sm transition hover:bg-slate-800 active:scale-[0.98] dark:bg-white dark:text-slate-950 dark:hover:bg-slate-100"
            >
              <IconBarcode size={16} />
              {isAr ? 'عرض الباركود' : 'Show barcode'}
            </button>
          ) : (
            <button
              type="button"
              onClick={() => void barcodeQuery.refetch()}
              className="inline-flex min-h-10 items-center justify-center gap-2 rounded-xl border border-slate-300 bg-white px-4 py-2 text-xs font-bold text-slate-700 transition hover:border-indigo-300 dark:border-white/15 dark:bg-white/5 dark:text-slate-200"
            >
              <IconRefresh size={15} /> {isAr ? 'إعادة المحاولة' : 'Try again'}
            </button>
          )}
        </div>
      </section>

      <Dialog
        open={open && Boolean(barcodeQuery.data)}
        onClose={() => setOpen(false)}
        title={isAr ? 'بطاقة الحضور' : 'Arrival pass'}
        description={isAr ? 'استخدم الباركود عند مكتب الاستقبال لتأكيد الحضور.' : 'Use this barcode at reception to confirm your arrival.'}
        size="sm"
      >
        {barcodeQuery.data && (
          <div className="space-y-4">
            <div className="flex items-center gap-2 text-xs font-semibold text-slate-600 dark:text-slate-300">
              <IconShield size={15} className="text-emerald-600 dark:text-emerald-400" />
              <span>{barcodeQuery.data.patient_name}</span>
            </div>
            <BarcodeSurface barcode={barcodeQuery.data} expanded />
          </div>
        )}
      </Dialog>
    </>
  );
}
