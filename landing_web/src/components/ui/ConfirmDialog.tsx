import { useState, type ReactNode } from 'react';
import { useT } from '@/i18n';
import { Button } from './Button';
import { Dialog } from './Dialog';
import { Textarea } from './Input';

export interface ConfirmDialogProps {
  open: boolean;
  onClose: () => void;
  onConfirm: (note?: string) => Promise<void> | void;
  title: string;
  message: ReactNode;
  confirmLabel?: string;
  cancelLabel?: string;
  variant?: 'primary' | 'danger';
  /** Show a required/optional note textarea (e.g. cancellation reason). */
  withNote?: boolean;
  noteLabel?: string;
  noteRequired?: boolean;
}

export function ConfirmDialog({
  open,
  onClose,
  onConfirm,
  title,
  message,
  confirmLabel,
  cancelLabel,
  variant = 'primary',
  withNote = false,
  noteLabel,
  noteRequired = false,
}: ConfirmDialogProps) {
  const t = useT();
  const resolvedConfirmLabel = confirmLabel ?? t('common.confirm');
  const resolvedCancelLabel = cancelLabel ?? t('common.cancel');
  const resolvedNoteLabel = noteLabel ?? t('common.note');
  const [loading, setLoading] = useState(false);
  const [note, setNote] = useState('');
  const [error, setError] = useState<string | null>(null);

  const handleConfirm = async () => {
    if (withNote && noteRequired && !note.trim()) {
      setError(`${resolvedNoteLabel} ${t('common.isRequired')}`);
      return;
    }
    setLoading(true);
    setError(null);
    try {
      await onConfirm(note);
      setNote('');
      onClose();
    } catch (err) {
      setError(err instanceof Error ? err.message : t('common.actionFailed'));
    } finally {
      setLoading(false);
    }
  };

  return (
    <Dialog
      open={open}
      onClose={() => {
        if (!loading) onClose();
      }}
      title={title}
      size="sm"
      footer={
        <>
          <Button variant="secondary" onClick={onClose} disabled={loading}>
            {resolvedCancelLabel}
          </Button>
          <Button variant={variant} onClick={handleConfirm} loading={loading}>
            {resolvedConfirmLabel}
          </Button>
        </>
      }
    >
      <div className="text-sm text-slate-600 dark:text-slate-400">{message}</div>
      {withNote && (
        <div className="mt-4">
          <Textarea
            label={noteRequired ? resolvedNoteLabel : `${resolvedNoteLabel} ${t('common.optional')}`}
            value={note}
            onChange={(e) => {
              setNote(e.target.value);
              setError(null);
            }}
            error={error}
            maxLength={500}
            rows={3}
          />
        </div>
      )}
      {!withNote && error && <p className="mt-3 text-xs text-red-600 dark:text-red-400">{error}</p>}
    </Dialog>
  );
}
