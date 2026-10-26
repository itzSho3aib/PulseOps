import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useState } from 'react';
import { patientsApi, type BarcodeLookup } from '@/api/patients';
import { Dialog } from '@/components/ui/Dialog';
import { Input } from '@/components/ui/Input';
import { useToast } from '@/components/ui/Toast';
import { IconBarcode, IconCheck, IconLoader, IconShield, IconUserCheck } from '@/components/ui/icons';
import { useLang } from '@/i18n';
import { formatTime } from '@/lib/utils';

interface BarcodeCheckInDialogProps {
  open: boolean;
  onClose: () => void;
}

/** Reception workflow for USB/Bluetooth keyboard-wedge barcode scanners and manual fallback entry. */
export function BarcodeCheckInDialog({ open, onClose }: BarcodeCheckInDialogProps) {
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const toast = useToast();
  const queryClient = useQueryClient();
  const [barcode, setBarcode] = useState('');
  const [lookup, setLookup] = useState<BarcodeLookup | null>(null);
  const [checkedIn, setCheckedIn] = useState(false);

  const lookupMutation = useMutation({
    mutationFn: (value: string) => patientsApi.lookupBarcode(value),
    onSuccess: (result) => {
      setLookup(result);
      setCheckedIn(false);
    },
    onError: (error: Error) => {
      setLookup(null);
      toast.error(isAr ? 'تعذر العثور على الموعد' : 'Appointment not found', error.message);
    },
  });
  const checkInMutation = useMutation({
    mutationFn: () => patientsApi.barcodeCheckIn({
      barcode: lookup!.patient.patient_identifier,
      appointment_id: lookup!.appointment.id,
    }),
    onSuccess: (result) => {
      setCheckedIn(true);
      void queryClient.invalidateQueries({ queryKey: ['appointments'] });
      void queryClient.invalidateQueries({ queryKey: ['queues'] });
      void queryClient.invalidateQueries({ queryKey: ['ops'] });
      const ticket = result.queue_entry?.ticket_number;
      toast.success(
        isAr ? 'تم تسجيل الحضور' : 'Arrival confirmed',
        ticket ? (isAr ? `رقم التذكرة #${ticket}` : `Ticket #${ticket}`) : undefined,
      );
    },
    onError: (error: Error) => toast.error(isAr ? 'تعذر تسجيل الحضور' : 'Check-in failed', error.message),
  });

  const resetAndClose = () => {
    setBarcode('');
    setLookup(null);
    setCheckedIn(false);
    onClose();
  };
  const submitLookup = () => {
    const value = barcode.trim();
    if (!value || lookupMutation.isPending) return;
    lookupMutation.mutate(value);
  };
  const statusText = (result: BarcodeLookup) => {
    if (result.eligibility === 'ALREADY_CHECKED_IN') return isAr ? 'تم تسجيل الحضور مسبقاً' : 'Already checked in';
    if (result.eligibility === 'CANCELLED') return isAr ? 'الموعد ملغي' : 'Appointment cancelled';
    if (result.eligibility === 'ELIGIBLE') return isAr ? 'جاهز لتأكيد الحضور' : 'Ready to confirm arrival';
    return isAr ? 'غير مؤهل لتسجيل الحضور حالياً' : 'Not eligible for check-in right now';
  };

  return (
    <Dialog
      open={open}
      onClose={resetAndClose}
      title={isAr ? 'مسح باركود المريض' : 'Scan patient barcode'}
      description={isAr ? 'يدعم قارئات الباركود المتصلة كلوحة مفاتيح، أو الإدخال اليدوي.' : 'Supports keyboard-wedge barcode scanners and manual entry.'}
      size="md"
      footer={
        <button type="button" onClick={resetAndClose} className="rounded-xl border border-slate-300 px-4 py-2 text-xs font-bold text-slate-700 dark:border-white/15 dark:text-slate-200">
          {isAr ? 'إغلاق' : 'Close'}
        </button>
      }
    >
      <form
        className="space-y-4"
        onSubmit={(event) => {
          event.preventDefault();
          submitLookup();
        }}
      >
        <Input
          value={barcode}
          onChange={(event) => {
            setBarcode(event.target.value);
            if (lookup) setLookup(null);
          }}
          placeholder="PO-A1B2C3D4E5F6"
          autoComplete="off"
          spellCheck={false}
          dir="ltr"
          aria-label={isAr ? 'قيمة الباركود' : 'Barcode value'}
          leading={<IconBarcode size={18} className="text-indigo-600 dark:text-indigo-300" />}
        />
        <button
          type="submit"
          disabled={!barcode.trim() || lookupMutation.isPending}
          className="inline-flex min-h-10 w-full items-center justify-center gap-2 rounded-xl bg-indigo-600 px-4 py-2 text-xs font-black text-white transition hover:bg-indigo-500 disabled:cursor-not-allowed disabled:opacity-50"
        >
          {lookupMutation.isPending ? <IconLoader size={16} className="animate-spin" /> : <IconBarcode size={16} />}
          {isAr ? 'التحقق من الباركود' : 'Verify barcode'}
        </button>

        {lookup && (
          <div className="rounded-2xl border border-slate-200 bg-slate-50 p-4 dark:border-white/10 dark:bg-white/[0.03]">
            <div className="flex items-start justify-between gap-3">
              <div className="min-w-0">
                <p className="text-sm font-black text-slate-900 dark:text-white" dir="auto">{lookup.patient.name}</p>
                <p className="mt-1 font-mono text-[11px] font-semibold tracking-wider text-slate-500" dir="ltr">{lookup.patient.patient_identifier}</p>
              </div>
              <span className={`rounded-full px-2.5 py-1 text-[10px] font-black ${lookup.can_check_in ? 'bg-emerald-100 text-emerald-800 dark:bg-emerald-500/15 dark:text-emerald-300' : 'bg-amber-100 text-amber-800 dark:bg-amber-500/15 dark:text-amber-300'}`}>
                {statusText(lookup)}
              </span>
            </div>
            <div className="mt-4 grid grid-cols-2 gap-3 border-t border-slate-200 pt-3 text-xs dark:border-white/10">
              <div><p className="text-slate-400">{isAr ? 'الطبيب' : 'Doctor'}</p><p className="mt-1 font-bold text-slate-700 dark:text-slate-200">{lookup.appointment.doctor?.name ?? '—'}</p></div>
              <div><p className="text-slate-400">{isAr ? 'الموعد' : 'Appointment'}</p><p className="mt-1 font-bold text-slate-700 dark:text-slate-200">{lookup.appointment.date} · {formatTime(lookup.appointment.start_time)}</p></div>
            </div>
            <div className="mt-4 flex items-center gap-2 text-[11px] text-slate-500 dark:text-slate-400">
              <IconShield size={14} className="text-emerald-600 dark:text-emerald-400" />
              {isAr ? 'تم التحقق ضمن نطاق المستشفى الحالي.' : 'Verified within the active hospital scope.'}
            </div>
            {lookup.can_check_in && !checkedIn && (
              <button
                type="button"
                disabled={checkInMutation.isPending}
                onClick={() => checkInMutation.mutate()}
                className="mt-4 inline-flex min-h-10 w-full items-center justify-center gap-2 rounded-xl bg-emerald-600 px-4 py-2 text-xs font-black text-white transition hover:bg-emerald-500 disabled:opacity-50"
              >
                {checkInMutation.isPending ? <IconLoader size={16} className="animate-spin" /> : <IconUserCheck size={16} />}
                {isAr ? 'تأكيد تسجيل الحضور' : 'Confirm check-in'}
              </button>
            )}
            {checkedIn && (
              <div className="mt-4 flex items-center justify-center gap-2 rounded-xl bg-emerald-50 px-3 py-2.5 text-xs font-bold text-emerald-700 dark:bg-emerald-500/10 dark:text-emerald-300">
                <IconCheck size={16} /> {isAr ? 'تمت إضافة المريض إلى الطابور.' : 'Patient has been added to the queue.'}
              </div>
            )}
          </div>
        )}
      </form>
    </Dialog>
  );
}
