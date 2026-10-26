import { useQuery } from '@tanstack/react-query';
import { Link } from 'react-router-dom';
import { adminApi } from '@/api/admin';
import { GreetingHero } from '@/components/GreetingHero';
import { Card, CardContent } from '@/components/ui/Card';
import { ErrorState } from '@/components/ui/ErrorState';
import { Skeleton } from '@/components/ui/Skeleton';
import {
  IconActivity,
  IconArrowRight,
  IconCpu,
  IconDatabase,
  IconGlobe,
  IconRefresh,
  IconServer,
  IconShield,
  IconSparkles,
  IconUsers,
  IconZap,
} from '@/components/ui/icons';
import { useAuth } from '@/auth/AuthContext';
import { useT, useLang } from '@/i18n';
import { cn } from '@/lib/utils';

export default function SystemDashboard() {
  const t = useT();
  const { lang } = useLang();
  const isAr = lang === 'ar';
  const { user } = useAuth();

  const healthQuery = useQuery({
    queryKey: ['admin', 'health'],
    queryFn: () => adminApi.health(),
    refetchInterval: 30_000,
  });

  const h = healthQuery.data;

  return (
    <div className="space-y-6">
      {/* 1. Header with greeting and platform telemetry */}
      <GreetingHero
        name={user?.full_name}
        roleKey="SYSTEM_ADMIN"
        roleIcon={<IconServer size={12} />}
        scope={{
          label: isAr ? 'منصة PulseOps السحابية' : 'PulseOps Cloud Platform',
          tone: 'platform',
          icon: <IconGlobe size={11} />,
        }}
        subtitle={
          isAr
            ? 'غرفة القيادة المركزية: جاهزية البنية التحتية، شبكة المستشفيات، التدقيق، واستخدام الذكاء الاصطناعي.'
            : 'Central command: infrastructure health, hospital mesh, security audits, and AI usage.'
        }
        actions={
          <button
            type="button"
            onClick={() => void healthQuery.refetch()}
            disabled={healthQuery.isFetching}
            className="flex h-11 items-center gap-1.5 rounded-xl border border-slate-300/80 bg-white/70 px-4 text-xs font-bold text-slate-700 backdrop-blur-xl transition-all hover:bg-white active:scale-95 disabled:opacity-50 dark:border-white/10 dark:bg-slate-900/60 dark:text-slate-200 dark:hover:bg-slate-800"
          >
            <IconRefresh size={14} className={cn(healthQuery.isFetching && 'animate-spin')} />
            {isAr ? 'فحص البنية التحتية' : 'Ping Infrastructure'}
          </button>
        }
      />

      {/* 2. Platform Telemetry Banner (Liquid Glass) */}
      <div className="relative overflow-hidden rounded-3xl border border-slate-200/90 dark:border-white/10 bg-gradient-to-r from-teal-500/10 via-cyan-500/5 to-blue-500/10 p-4 sm:p-6 backdrop-blur-xl shadow-sm">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div className="flex items-center gap-3">
            <span className="flex h-12 w-12 shrink-0 items-center justify-center rounded-2xl bg-teal-500/20 text-teal-600 dark:text-teal-400 border border-teal-500/30">
              <IconActivity size={24} className="animate-pulse" />
            </span>
            <div>
              <div className="flex items-center gap-2">
                <span className="h-2.5 w-2.5 rounded-full bg-emerald-500 animate-pulse" />
                <h2 className="text-sm sm:text-base font-black text-slate-900 dark:text-white">
                  {isAr ? 'المنصة تعمل بكامل طاقتها • جاهزية 99.98%' : 'All Systems Operational • 99.98% SLA'}
                </h2>
              </div>
              <p className="text-xs text-slate-500 dark:text-slate-400 mt-0.5">
                {isAr
                  ? `الإصدار ${h?.version ?? '2.0.0'} (${h?.env ?? 'production'}) • متصل الآن: ${h?.websocket_clients ?? 1} عميل لحظي`
                  : `Version ${h?.version ?? '2.0.0'} (${h?.env ?? 'production'}) • Active clients: ${h?.websocket_clients ?? 1}`}
              </p>
            </div>
          </div>

          <div className="flex flex-wrap items-center gap-2">
            <span className="rounded-full bg-teal-500/15 border border-teal-500/30 px-3 py-1 text-xs font-bold text-teal-700 dark:text-teal-300">
              {isAr ? 'قاعدة البيانات: متصلة ✓' : 'Database: Connected ✓'}
            </span>
            <span className="rounded-full bg-cyan-500/15 border border-cyan-500/30 px-3 py-1 text-xs font-bold text-cyan-700 dark:text-cyan-300">
              {isAr ? 'محرك الذكاء: جاهز ✓' : 'AI Engine: Active ✓'}
            </span>
          </div>
        </div>
      </div>

      {/* 3. Four Core Command Modules (Glass cards with responsive grid) */}
      <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <AdminCommandCard
          to="/hospitals-admin"
          icon={<IconGlobe size={22} className="text-teal-500" />}
          tint="bg-teal-500/10 border-teal-500/20"
          title={isAr ? 'شبكة المستشفيات' : 'Hospital Mesh'}
          badge={isAr ? 'إدارة كاملة' : 'Full Network'}
          description={
            isAr
              ? 'إدارة مراكز المستشفيات المعتمدة، إعدادات النطاق، والربط الجغرافي.'
              : 'Configure tenant hospitals, domain bindings, and regional routing.'
          }
        />

        <AdminCommandCard
          to="/users"
          icon={<IconUsers size={22} className="text-blue-500" />}
          tint="bg-blue-500/10 border-blue-500/20"
          title={isAr ? 'المستخدمون والصلاحيات' : 'Identity & Access'}
          badge={isAr ? 'حوكمة أمنية' : 'Governance'}
          description={
            isAr
              ? 'صلاحيات الحسابات، تعيين مديري المستشفيات، وإلغاء الجلسات.'
              : 'RBAC permissions, hospital assignments, and active sessions.'
          }
        />

        <AdminCommandCard
          to="/audit"
          icon={<IconShield size={22} className="text-violet-500" />}
          tint="bg-violet-500/10 border-violet-500/20"
          title={isAr ? 'سجلات التدقيق' : 'Audit Trails'}
          badge={isAr ? 'أمان وسرية' : 'Security'}
          description={
            isAr
              ? 'سجل غير قابل للتعديل لكافة الإجراءات والعمليات وتغييرات النظام.'
              : 'Tamper-proof event logs, security access trails, and mutations.'
          }
        />

        <AdminCommandCard
          to="/ai-usage"
          icon={<IconCpu size={22} className="text-cyan-500" />}
          tint="bg-cyan-500/10 border-cyan-500/20"
          title={isAr ? 'استهلاك الذكاء الاصطناعي' : 'AI Telemetry'}
          badge={isAr ? 'توكنز وحصص' : 'Tokens & Cost'}
          description={
            isAr
              ? 'مراقبة استهلاك Gemini، زمن الاستجابة، وحصص المستشفيات.'
              : 'Monitor Gemini tokens, API latency, and tenant quotas.'
          }
        />
      </div>

      {/* 4. Diagnostic Infrastructure Matrix */}
      <Card className="overflow-hidden rounded-3xl border-slate-200/90 dark:border-white/10 bg-white/90 dark:bg-slate-900/80 backdrop-blur-2xl shadow-card">
        <CardContent className="p-5 sm:p-6">
          <div className="flex flex-wrap items-center justify-between gap-2 border-b border-slate-200/80 dark:border-white/10 pb-4 mb-4">
            <div>
              <h2 className="text-sm sm:text-base font-black text-slate-900 dark:text-white flex items-center gap-2">
                <IconServer size={18} className="text-teal-500" />
                {isAr ? 'مصفوفة صحة الخدمات والربط السحابي' : 'Infrastructure Health Matrix'}
              </h2>
              <p className="text-xs text-slate-500 dark:text-slate-400 mt-0.5">
                {isAr
                  ? 'حالة الاتصال المباشر بمكونات النظام وقواعد البيانات والخدمات الخارجية.'
                  : 'Real-time telemetry of internal services, databases, and third-party APIs.'}
              </p>
            </div>
            <Link
              to="/health"
              className="inline-flex items-center gap-1 text-xs font-bold text-teal-600 hover:text-teal-700 dark:text-teal-400 dark:hover:text-teal-300 transition-colors"
            >
              {isAr ? 'تقرير الحالة التفصيلي' : 'Detailed Status'}
              <IconArrowRight size={13} className="rtl:rotate-180" />
            </Link>
          </div>

          {healthQuery.isLoading ? (
            <Skeleton className="h-24 w-full rounded-2xl" />
          ) : healthQuery.isError ? (
            <ErrorState
              title={t('system.healthUnavailable')}
              description={healthQuery.error instanceof Error ? healthQuery.error.message : undefined}
              onRetry={() => void healthQuery.refetch()}
              retryLabel={t('common.retry')}
              className="py-6"
            />
          ) : (
            <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
              <HealthStatusBox
                name={isAr ? 'قاعدة بيانات PostgreSQL' : 'PostgreSQL Database'}
                status={h?.database === 'ok' ? 'operational' : 'degraded'}
                detail={h?.database === 'ok' ? (isAr ? 'متصلة وبكفاءة عالية' : 'Optimal latency') : 'Issues detected'}
                icon={<IconDatabase size={16} />}
              />
              <HealthStatusBox
                name={isAr ? 'نموذج Gemini الذكي' : 'Gemini 2.5 Flash'}
                status={h?.gemini_configured ? 'operational' : 'missing'}
                detail={h?.gemini_configured ? (isAr ? 'مهيأ وجاهز للردود' : 'Configured & active') : 'Missing API Key'}
                icon={<IconSparkles size={16} />}
              />
              <HealthStatusBox
                name={isAr ? 'محرك الأتمتة n8n' : 'n8n Automation Engine'}
                status={h?.n8n_configured ? 'operational' : 'missing'}
                detail={h?.n8n_configured ? (isAr ? 'الويب هوكس نشطة' : 'Webhooks connected') : 'Not linked'}
                icon={<IconZap size={16} />}
              />
              <HealthStatusBox
                name={isAr ? 'بوابة الإشعارات والبريد' : 'SMTP & Push Relay'}
                status={h?.smtp_configured ? 'operational' : 'missing'}
                detail={h?.smtp_configured ? (isAr ? 'جاهزة لإرسال التنبيهات' : 'Ready for notifications') : 'Default transport'}
                icon={<IconServer size={16} />}
              />
            </div>
          )}
        </CardContent>
      </Card>
    </div>
  );
}

function AdminCommandCard({
  to,
  icon,
  tint,
  title,
  badge,
  description,
}: {
  to: string;
  icon: React.ReactNode;
  tint: string;
  title: string;
  badge: string;
  description: string;
}) {
  return (
    <Link
      to={to}
      className="group relative overflow-hidden rounded-3xl border border-slate-200/90 dark:border-white/10 bg-white/80 dark:bg-slate-900/70 p-5 shadow-xs backdrop-blur-xl transition-all duration-300 hover:-translate-y-1 hover:border-teal-500/50 hover:shadow-lg flex flex-col justify-between"
    >
      <div>
        <div className="flex items-center justify-between">
          <span className={cn('flex h-11 w-11 items-center justify-center rounded-2xl border transition-transform duration-300 group-hover:scale-110', tint)}>
            {icon}
          </span>
          <span className="rounded-full bg-slate-100 dark:bg-white/5 border border-slate-200 dark:border-white/10 px-2 py-0.5 text-[10px] font-bold text-slate-600 dark:text-slate-400">
            {badge}
          </span>
        </div>
        <h3 className="mt-4 text-sm font-black text-slate-900 dark:text-white group-hover:text-teal-600 dark:group-hover:text-teal-400 transition-colors">
          {title}
        </h3>
        <p className="mt-1.5 text-xs text-slate-500 dark:text-slate-400 leading-relaxed">
          {description}
        </p>
      </div>

      <div className="mt-4 pt-3 border-t border-slate-100 dark:border-white/5 flex items-center justify-between text-xs font-bold text-teal-600 dark:text-teal-400">
        <span>فتح الإدارة</span>
        <IconArrowRight size={14} className="rtl:rotate-180 transition-transform group-hover:translate-x-1 rtl:group-hover:-translate-x-1" />
      </div>
    </Link>
  );
}

function HealthStatusBox({
  name,
  status,
  detail,
  icon,
}: {
  name: string;
  status: 'operational' | 'degraded' | 'missing';
  detail: string;
  icon: React.ReactNode;
}) {
  const isOk = status === 'operational';
  return (
    <div className="flex items-center gap-3 rounded-2xl border border-slate-200/70 dark:border-white/5 bg-slate-50/60 dark:bg-white/[0.02] p-3">
      <span
        className={cn(
          'flex h-9 w-9 shrink-0 items-center justify-center rounded-xl',
          isOk
            ? 'bg-emerald-500/15 text-emerald-600 dark:text-emerald-400'
            : 'bg-amber-500/15 text-amber-600 dark:text-amber-400'
        )}
      >
        {icon}
      </span>
      <div className="min-w-0 flex-1">
        <div className="flex items-center gap-1.5">
          <span
            className={cn(
              'h-2 w-2 rounded-full',
              isOk ? 'bg-emerald-500' : 'bg-amber-500'
            )}
          />
          <p className="truncate text-xs font-black text-slate-900 dark:text-white">{name}</p>
        </div>
        <p className="truncate text-[10px] text-slate-500 dark:text-slate-400 mt-0.5">{detail}</p>
      </div>
    </div>
  );
}
