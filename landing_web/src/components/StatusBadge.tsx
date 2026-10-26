import { Badge, type BadgeVariant } from '@/components/ui/Badge';
import { useT } from '@/i18n';
import type { AppointmentStatus, QueueEntryStatus, RecommendationStatus } from '@/types/api';

const appointmentVariants: Record<AppointmentStatus, BadgeVariant> = {
  BOOKED: 'blue',
  CONFIRMED: 'teal',
  ARRIVED: 'sky',
  WAITING: 'amber',
  IN_CONSULTATION: 'violet',
  COMPLETED: 'green',
  CANCELLED: 'gray',
  NO_SHOW: 'red',
  RESCHEDULED: 'indigo',
};

export function AppointmentStatusBadge({ status }: { status: AppointmentStatus }) {
  const t = useT();
  const isLive = status === 'IN_CONSULTATION' || status === 'ARRIVED' || status === 'CONFIRMED';
  return (
    <Badge variant={appointmentVariants[status] ?? 'gray'} dot pulse={isLive}>
      <span>{t(`status.${status}`)}</span>
    </Badge>
  );
}

const queueVariants: Record<QueueEntryStatus, BadgeVariant> = {
  WAITING: 'amber',
  CALLED: 'sky',
  IN_SERVICE: 'violet',
  DONE: 'green',
  SKIPPED: 'gray',
};

export function QueueStatusBadge({ status }: { status: QueueEntryStatus }) {
  const t = useT();
  const isLive = status === 'WAITING' || status === 'CALLED' || status === 'IN_SERVICE';
  return (
    <Badge variant={queueVariants[status] ?? 'gray'} dot pulse={isLive}>
      <span>{t(`status.${status}`)}</span>
    </Badge>
  );
}

export function QueueStateBadge({
  label,
  status,
  isAr = true,
}: {
  label?: string | null;
  status?: QueueEntryStatus;
  isAr?: boolean;
}) {
  const t = useT();
  if (label === 'BEFORE_APPOINTMENT') {
    return (
      <Badge variant="blue" dot pulse>
        <span>{isAr ? 'موعدك لم يحن بعد' : 'Before Appointment'}</span>
      </Badge>
    );
  }
  if (label === 'DOCTOR_DELAYED') {
    return (
      <Badge variant="red" dot pulse>
        <span>{isAr ? 'الطبيب متأخر' : 'Doctor Delayed'}</span>
      </Badge>
    );
  }
  if (label === 'CALLED' || status === 'CALLED') {
    return (
      <Badge variant="green" dot pulse>
        <span>{isAr ? 'حان دورك - تفضل بالدخول' : 'Called - Proceed to Room'}</span>
      </Badge>
    );
  }
  if (label === 'IN_CONSULTATION' || status === 'IN_SERVICE') {
    return (
      <Badge variant="violet" dot pulse>
        <span>{isAr ? 'أنت داخل الكشف' : 'In Consultation'}</span>
      </Badge>
    );
  }
  if (label === 'WAITING' || status === 'WAITING') {
    return (
      <Badge variant="amber" dot pulse>
        <span>{isAr ? 'في الانتظار' : 'Waiting in Line'}</span>
      </Badge>
    );
  }
  return <QueueStatusBadge status={status || 'WAITING'} />;
}


const recommendationVariants: Record<RecommendationStatus, BadgeVariant> = {
  PENDING: 'amber',
  APPROVED: 'green',
  REJECTED: 'red',
  EXECUTED: 'teal',
  DISMISSED: 'gray',
};

export function RecommendationStatusBadge({ status }: { status: RecommendationStatus }) {
  const t = useT();
  return (
    <Badge variant={recommendationVariants[status] ?? 'gray'} dot>
      <span>{t(`status.${status}`)}</span>
    </Badge>
  );
}

export function ActiveBadge({ active }: { active: boolean }) {
  const t = useT();
  return (
    <Badge variant={active ? 'green' : 'gray'} dot pulse={active}>
      {active ? t('status.active') : t('status.inactive')}
    </Badge>
  );
}
