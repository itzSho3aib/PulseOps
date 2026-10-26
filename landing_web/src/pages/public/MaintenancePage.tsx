import { StatusShell } from './ServerErrorPage';
import { useT } from '@/i18n';

export default function MaintenancePage() {
  const t = useT();
  return <StatusShell code="···" title={t('public.maintenance.title')} description={t('public.maintenance.desc')} />;
}
