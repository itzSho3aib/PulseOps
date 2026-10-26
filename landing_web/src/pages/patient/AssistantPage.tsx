import { AssistantChat } from '@/features/ai/AssistantChat';
import { PageHeader } from '@/components/PageHeader';
import { useT } from '@/i18n';

export default function AssistantPage() {
  const t = useT();
  return (
    <div className="mx-auto max-w-5xl">
      <PageHeader
        title={t('nav.aiAssistant')}
        description={t('ai.pageDescription')}
      />
      <AssistantChat />
    </div>
  );
}
