import { useCallback, useEffect, useRef, type ReactNode } from 'react';
import { createPortal } from 'react-dom';
import { useT } from '@/i18n';
import { cn } from '@/lib/utils';
import { IconX } from './icons';

export interface DialogProps {
  open: boolean;
  onClose: () => void;
  title: string;
  description?: string;
  children: ReactNode;
  footer?: ReactNode;
  size?: 'sm' | 'md' | 'lg' | 'xl';
  /**
   * Always render as a bottom sheet (even on desktop). Used by mobile-only
   * surfaces such as the navigation "More" menu.
   */
  alwaysSheet?: boolean;
}

const sizes: Record<NonNullable<DialogProps['size']>, string> = {
  sm: 'sm:max-w-sm',
  md: 'sm:max-w-lg',
  lg: 'sm:max-w-2xl',
  xl: 'sm:max-w-4xl',
};

/**
 * Responsive dialog.
 *
 * Mobile (<640px): bottom sheet — slides up, drag handle, swipe down to
 * dismiss, safe-area aware, sticky footer. Tablet/desktop: centered modal.
 * This is the single modal primitive for the whole product so every modal in
 * PulseOps behaves natively on touch devices.
 */
export function Dialog({ open, onClose, title, description, children, footer, size = 'md', alwaysSheet = false }: DialogProps) {
  const t = useT();
  const panelRef = useRef<HTMLDivElement>(null);
  const previouslyFocused = useRef<HTMLElement | null>(null);
  // Swipe-to-dismiss state (bottom sheet only).
  const dragState = useRef<{ startY: number; dy: number; dragging: boolean }>({ startY: 0, dy: 0, dragging: false });

  const handleKeyDown = useCallback(
    (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.stopPropagation();
        onClose();
        return;
      }
      if (e.key === 'Tab' && panelRef.current) {
        // Minimal focus trap.
        const focusables = panelRef.current.querySelectorAll<HTMLElement>(
          'button, [href], input, select, textarea, [tabindex]:not([tabindex="-1"])',
        );
        if (focusables.length === 0) return;
        const first = focusables[0];
        const last = focusables[focusables.length - 1];
        if (!e.shiftKey && document.activeElement === last) {
          e.preventDefault();
          first.focus();
        } else if (e.shiftKey && document.activeElement === first) {
          e.preventDefault();
          last.focus();
        }
      }
    },
    [onClose],
  );

  useEffect(() => {
    if (!open) return;
    previouslyFocused.current = document.activeElement as HTMLElement | null;
    document.body.style.overflow = 'hidden';
    document.addEventListener('keydown', handleKeyDown, true);
    const timeout = setTimeout(() => {
      const el = panelRef.current?.querySelector<HTMLElement>(
        'input, select, textarea, button:not([data-autofocus-skip])',
      );
      el?.focus();
    }, 30);
    return () => {
      document.body.style.overflow = '';
      document.removeEventListener('keydown', handleKeyDown, true);
      clearTimeout(timeout);
      previouslyFocused.current?.focus?.();
    };
  }, [open, handleKeyDown]);

  // Bottom-sheet swipe-down-to-dismiss (touch devices).
  const onTouchStart = (e: React.TouchEvent) => {
    if (e.touches.length !== 1) return;
    dragState.current = { startY: e.touches[0].clientY, dy: 0, dragging: true };
  };
  const onTouchMove = (e: React.TouchEvent) => {
    if (!dragState.current.dragging || !panelRef.current) return;
    const dy = Math.max(0, e.touches[0].clientY - dragState.current.startY);
    dragState.current.dy = dy;
    panelRef.current.style.transform = `translateY(${dy}px)`;
    panelRef.current.style.transition = 'none';
  };
  const onTouchEnd = () => {
    if (!dragState.current.dragging) return;
    const { dy } = dragState.current;
    dragState.current.dragging = false;
    if (panelRef.current) {
      panelRef.current.style.transition = '';
      panelRef.current.style.transform = '';
    }
    // Past ~110px or a fast flick: dismiss; otherwise spring back.
    if (dy > 110) onClose();
  };

  if (!open) return null;

  return createPortal(
    <div className="fixed inset-0 z-50 flex items-end justify-center sm:items-center sm:p-4" role="presentation">
      <div
        className="absolute inset-0 bg-slate-950/60 backdrop-blur-sm animate-fade-in"
        onClick={onClose}
        aria-hidden="true"
      />
      <div
        ref={panelRef}
        role="dialog"
        aria-modal="true"
        aria-label={title}
        className={cn(
          'relative z-10 flex w-full flex-col overflow-hidden border border-slate-200/90 bg-white shadow-2xl dark:border-slate-800 dark:bg-[#101726]',
          'max-h-[92dvh] rounded-t-3xl animate-sheet-up motion-reduce:animate-none',
          'sm:max-h-[88vh] sm:rounded-2xl sm:animate-scale-in',
          alwaysSheet ? 'max-w-lg' : sizes[size],
        )}
      >
        {/* Drag handle — mobile bottom sheet affordance */}
        <div
          className="sheet-handle flex shrink-0 justify-center pt-2.5 sm:hidden"
          onTouchStart={onTouchStart}
          onTouchMove={onTouchMove}
          onTouchEnd={onTouchEnd}
          aria-hidden="true"
        >
          <span className="h-1.5 w-12 rounded-full bg-slate-300 dark:bg-slate-700" />
        </div>

        <div className="flex items-start justify-between gap-4 border-b border-slate-100 px-5 py-4 dark:border-slate-800/80">
          <div>
            <h2 className="text-base font-bold text-slate-900 dark:text-slate-100">{title}</h2>
            {description && <p className="mt-0.5 text-xs text-slate-500 dark:text-slate-400">{description}</p>}
          </div>
          <button
            type="button"
            onClick={onClose}
            data-autofocus-skip
            aria-label={t('common.closeDialog')}
            className="rounded-lg p-2 text-slate-400 transition-colors hover:bg-slate-100 hover:text-slate-700 dark:text-slate-400 dark:hover:bg-slate-800 dark:hover:text-slate-200 focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary-600"
          >
            <IconX size={18} />
          </button>
        </div>
        <div className="sheet-scroll flex-1 overflow-y-auto px-5 py-4">{children}</div>
        {footer && (
          <div
            className={cn(
              'flex justify-end gap-2 border-t border-slate-100 bg-slate-50/80 px-5 py-3 dark:border-slate-800/80 dark:bg-slate-900/40',
              // Touch: full-width stacked actions that clear the home indicator
              'max-sm:grid max-sm:grid-cols-2 max-sm:gap-2 max-sm:safe-pb',
              'max-sm:[&>*]:w-full',
            )}
          >
            {footer}
          </div>
        )}
      </div>
    </div>,
    document.body,
  );
}
