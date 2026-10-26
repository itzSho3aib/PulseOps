import { PageHeader } from '@/components/PageHeader';
import { QueueBoard } from '@/components/QueueBoard';
import { useT } from '@/i18n';

export default function QueueBoardPage() {
  const t = useT();
  return (
    <div>
      <PageHeader title={t('nav.queueBoard')} description={t('queue.boardDesc')} />
      <QueueBoard />
    </div>
  );
}
