import { useMutation, useQueryClient } from '@tanstack/react-query';
import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { Link, NavLink, Outlet, useLocation, useNavigate } from 'react-router-dom';
import { useAuth, primaryRole } from '@/auth/AuthContext';
import { useQueueLive } from '@/hooks/useQueueLive';
import { useT } from '@/i18n';
import { localizeHospital, localizeNotification } from '@/i18n/helpers';
import { useLang } from '@/i18n';
import { NotificationsDropdown } from '@/components/NotificationsDropdown';
import { CommandPalette } from '@/components/CommandPalette';
import { LanguageSwitcher } from '@/components/LanguageSwitcher';
import { ThemeToggle } from '@/components/ThemeToggle';
import { PulseOpsLogo } from '@/components/brand/PulseOpsLogo';
import { Badge } from '@/components/ui/Badge';
import { Button } from '@/components/ui/Button';
import { Select } from '@/components/ui/Input';
import { Dialog } from '@/components/ui/Dialog';
import { AssistantChat } from '@/features/ai/AssistantChat';
import { OfflineBanner } from '@/components/ui/OfflineBanner';
import { useToast } from '@/components/ui/Toast';
import { NotificationPermissionBanner } from '@/components/NotificationPermissionBanner';
import { useAppointmentDepartureAlarm } from '@/hooks/useAppointmentDepartureAlarm';
import { registerServiceWorker, showBrowserNotification } from '@/lib/webNotifications';
import {
  IconActivity,
  IconBarChart,
  IconBell,
  IconBuilding,
  IconCalendar,
  IconCalendarPlus,
  IconChat,
  IconChevronDown,
  IconClipboard,
  IconCpu,
  IconDatabase,
  IconDashboard,
  IconFileText,
  IconGlobe,
  IconList,
  IconLogout,
  IconMoreHorizontal,
  IconPulse,
  IconSearch,
  IconSettings,
  IconShield,
  IconTrendingUp,
  IconUser,
  IconUserCheck,
  IconUserPlus,
  IconUsers,
  IconX,
  IconZap,
} from '@/components/ui/icons';
import { cn } from '@/lib/utils';
import type { Role } from '@/types/api';

interface NavItem {
  to: string;
  labelKey: string;
  icon: React.ReactNode;
  roles: Role[];
  end?: boolean;
  section?: 'primary' | 'advanced';
}

const ALL_ROLES: Role[] = ['PATIENT', 'DOCTOR', 'RECEPTIONIST', 'NURSE', 'DEPARTMENT_MANAGER', 'HOSPITAL_ADMIN', 'SYSTEM_ADMIN'];

const NAV_ITEMS: NavItem[] = [
  // PATIENT (Matches reference image: الرئيسية، حجوزاتي، الأطباء، العيادات، التقارير والنتائج، المحادثة المساعدة، الإشعارات)
  { to: '/', labelKey: 'nav.dashboard', icon: <IconDashboard size={18} />, roles: ['PATIENT'], end: true, section: 'primary' },
  { to: '/appointments', labelKey: 'nav.myAppointments', icon: <IconCalendar size={18} />, roles: ['PATIENT'], section: 'primary' },
  { to: '/book', labelKey: 'nav.doctors', icon: <IconUsers size={18} />, roles: ['PATIENT'], section: 'primary' },
  { to: '/hospitals', labelKey: 'nav.clinics', icon: <IconBuilding size={18} />, roles: ['PATIENT'], section: 'primary' },
  { to: '/appointments', labelKey: 'nav.reportsAndResults', icon: <IconClipboard size={18} />, roles: ['PATIENT'], section: 'primary' },
  { to: '/assistant', labelKey: 'nav.aiAssistantChat', icon: <IconChat size={18} />, roles: ['PATIENT'], section: 'primary' },
  { to: '/notifications', labelKey: 'nav.notifications', icon: <IconBell size={18} />, roles: ['PATIENT'], section: 'primary' },
  // DOCTOR
  { to: '/', labelKey: 'nav.todaySchedule', icon: <IconCalendar size={17} />, roles: ['DOCTOR'], end: true, section: 'primary' },
  { to: '/upcoming', labelKey: 'nav.upcoming', icon: <IconList size={17} />, roles: ['DOCTOR'], section: 'primary' },
  { to: '/queue', labelKey: 'nav.queueBoard', icon: <IconActivity size={17} />, roles: ['DOCTOR'], section: 'primary' },
  { to: '/stats', labelKey: 'nav.myStats', icon: <IconBarChart size={17} />, roles: ['DOCTOR'], section: 'primary' },
  // RECEPTIONIST
  { to: '/', labelKey: 'nav.receptionDesk', icon: <IconDashboard size={17} />, roles: ['RECEPTIONIST'], end: true, section: 'primary' },
  { to: '/walk-ins', labelKey: 'nav.walkIns', icon: <IconUserPlus size={17} />, roles: ['RECEPTIONIST'], section: 'primary' },
  { to: '/appointments/new', labelKey: 'nav.newAppointment', icon: <IconCalendarPlus size={17} />, roles: ['RECEPTIONIST'], section: 'primary' },
  { to: '/queue', labelKey: 'nav.queueBoard', icon: <IconActivity size={17} />, roles: ['RECEPTIONIST'], section: 'primary' },
  // NURSE
  { to: '/', labelKey: 'nav.arrivals', icon: <IconUserCheck size={17} />, roles: ['NURSE'], end: true, section: 'primary' },
  { to: '/queue', labelKey: 'nav.queueBoard', icon: <IconActivity size={17} />, roles: ['NURSE'], section: 'primary' },
  // DEPARTMENT_MANAGER (Primary daily operations)
  { to: '/', labelKey: 'nav.overview', icon: <IconDashboard size={17} />, roles: ['DEPARTMENT_MANAGER'], end: true, section: 'primary' },
  { to: '/analytics', labelKey: 'nav.analytics', icon: <IconBarChart size={17} />, roles: ['DEPARTMENT_MANAGER'], section: 'primary' },
  { to: '/bottlenecks', labelKey: 'nav.bottlenecks', icon: <IconActivity size={17} />, roles: ['DEPARTMENT_MANAGER'], section: 'primary' },
  { to: '/forecast', labelKey: 'nav.forecast', icon: <IconTrendingUp size={17} />, roles: ['DEPARTMENT_MANAGER'], section: 'primary' },
  { to: '/no-show', labelKey: 'nav.noShow', icon: <IconAlertIcon />, roles: ['DEPARTMENT_MANAGER'], section: 'advanced' },
  { to: '/recommendations', labelKey: 'nav.recommendations', icon: <IconSparkleIcon />, roles: ['DEPARTMENT_MANAGER'], section: 'advanced' },
  // HOSPITAL_ADMIN (Primary command vs. Advanced operations & settings)
  { to: '/', labelKey: 'nav.overview', icon: <IconDashboard size={17} />, roles: ['HOSPITAL_ADMIN'], end: true, section: 'primary' },
  { to: '/departments', labelKey: 'nav.departments', icon: <IconClipboard size={17} />, roles: ['HOSPITAL_ADMIN'], section: 'primary' },
  { to: '/doctors', labelKey: 'nav.doctors', icon: <IconUserCheck size={17} />, roles: ['HOSPITAL_ADMIN'], section: 'primary' },
  { to: '/bottlenecks', labelKey: 'nav.bottlenecks', icon: <IconActivity size={17} />, roles: ['HOSPITAL_ADMIN'], section: 'primary' },
  { to: '/clinics', labelKey: 'nav.clinics', icon: <IconBuilding size={17} />, roles: ['HOSPITAL_ADMIN'], section: 'advanced' },
  { to: '/schedules', labelKey: 'nav.schedules', icon: <IconCalendar size={17} />, roles: ['HOSPITAL_ADMIN'], section: 'advanced' },
  { to: '/users', labelKey: 'nav.users', icon: <IconUsers size={17} />, roles: ['HOSPITAL_ADMIN'], section: 'advanced' },
  { to: '/forecast', labelKey: 'nav.forecast', icon: <IconTrendingUp size={17} />, roles: ['HOSPITAL_ADMIN'], section: 'advanced' },
  { to: '/recommendations', labelKey: 'nav.recommendations', icon: <IconSparkleIcon />, roles: ['HOSPITAL_ADMIN'], section: 'advanced' },
  { to: '/rag', labelKey: 'nav.ragDocuments', icon: <IconFileText size={17} />, roles: ['HOSPITAL_ADMIN'], section: 'advanced' },
  { to: '/audit/ai', labelKey: 'nav.aiAuditLogs', icon: <IconCpu size={17} />, roles: ['HOSPITAL_ADMIN'], section: 'advanced' },
  { to: '/automation', labelKey: 'nav.automation', icon: <IconZap size={17} />, roles: ['HOSPITAL_ADMIN'], section: 'advanced' },
  { to: '/settings', labelKey: 'nav.hospitalSettings', icon: <IconSettings size={17} />, roles: ['HOSPITAL_ADMIN'], section: 'advanced' },
  // SYSTEM_ADMIN (Primary platform vs. Governance)
  { to: '/', labelKey: 'nav.platform', icon: <IconDashboard size={17} />, roles: ['SYSTEM_ADMIN'], end: true, section: 'primary' },
  { to: '/hospitals-admin', labelKey: 'nav.hospitals', icon: <IconGlobe size={17} />, roles: ['SYSTEM_ADMIN'], section: 'primary' },
  { to: '/users', labelKey: 'nav.allUsers', icon: <IconUsers size={17} />, roles: ['SYSTEM_ADMIN'], section: 'primary' },
  { to: '/health', labelKey: 'nav.systemHealth', icon: <IconShield size={17} />, roles: ['SYSTEM_ADMIN'], section: 'primary' },
  { to: '/audit', labelKey: 'nav.auditLogs', icon: <IconDatabase size={17} />, roles: ['SYSTEM_ADMIN'], section: 'advanced' },
  { to: '/ai-usage', labelKey: 'nav.aiUsage', icon: <IconCpu size={17} />, roles: ['SYSTEM_ADMIN'], section: 'advanced' },
];

/**
 * AI Assistant — available to every role (the assistant adapts its answers to
 * the user's role and permissions). One nav entry, role-aware inside.
 */
const AI_NAV: NavItem = { to: '/assistant', labelKey: 'nav.aiAssistant', icon: <IconChat size={17} />, roles: ALL_ROLES };

/**
 * Mobile bottom dock per role — 4 primary destinations + a "More" sheet,
 * ordered by what matters most on a phone (brief §7, §40).
 */
const MOBILE_DOCK: Record<Role, string[]> = {
  PATIENT: ['/', '/book', '/appointments', '/queues/mine'],
  DOCTOR: ['/', '/upcoming', '/queue', '/stats'],
  RECEPTIONIST: ['/', '/appointments/new', '/queue', '/walk-ins'],
  NURSE: ['/', '/queue'],
  DEPARTMENT_MANAGER: ['/', '/bottlenecks', '/recommendations', '/analytics'],
  HOSPITAL_ADMIN: ['/', '/departments', '/doctors', '/bottlenecks'],
  SYSTEM_ADMIN: ['/', '/hospitals-admin', '/health', '/audit'],
};

const SHORT_DOCK_LABELS: Record<string, { ar: string; en: string }> = {
  'nav.dashboard': { ar: 'الرئيسية', en: 'Home' },
  'nav.bookAppointment': { ar: 'حجز', en: 'Book' },
  'nav.myAppointments': { ar: 'مواعيدي', en: 'Appts' },
  'nav.queueStatus': { ar: 'الطابور', en: 'Queue' },
  'nav.aiAssistant': { ar: 'المساعد', en: 'AI' },
  'nav.todaySchedule': { ar: 'اليوم', en: 'Today' },
  'nav.upcoming': { ar: 'القادم', en: 'Upcoming' },
  'nav.queueBoard': { ar: 'الطابور', en: 'Queue' },
  'nav.myStats': { ar: 'إحصائيات', en: 'Stats' },
  'nav.walkIns': { ar: 'فوري', en: 'Walk-ins' },
  'nav.newAppointment': { ar: 'حجز جديد', en: 'New' },
  'nav.arrivals': { ar: 'الوصول', en: 'Arrivals' },
  'nav.receptionDesk': { ar: 'الاستقبال', en: 'Desk' },
  'nav.overview': { ar: 'نظرة عامة', en: 'Overview' },
  'nav.analytics': { ar: 'تحليلات', en: 'Analytics' },
  'nav.forecast': { ar: 'توقعات', en: 'Forecast' },
  'nav.bottlenecks': { ar: 'عنق الزجاجة', en: 'Flow' },
  'nav.recommendations': { ar: 'توصيات', en: 'Insights' },
  'nav.departments': { ar: 'أقسام', en: 'Depts' },
  'nav.doctors': { ar: 'أطباء', en: 'Doctors' },
  'nav.clinics': { ar: 'عيادات', en: 'Clinics' },
  'nav.schedules': { ar: 'جداول', en: 'Schedules' },
  'nav.users': { ar: 'مستخدمين', en: 'Users' },
  'nav.hospitals': { ar: 'مستشفيات', en: 'Hospitals' },
  'nav.systemHealth': { ar: 'الصحة', en: 'Health' },
  'nav.auditLogs': { ar: 'التدقيق', en: 'Audit' },
};

function IconAlertIcon() {
  return (
    <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth={2} strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z" />
      <line x1="12" y1="9" x2="12" y2="13" />
      <line x1="12" y1="17" x2="12.01" y2="17" />
    </svg>
  );
}

function IconSparkleIcon() {
  return (
    <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth={2} strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <path d="M12 3l1.9 5.1L19 10l-5.1 1.9L12 17l-1.9-5.1L5 10l5.1-1.9z" />
    </svg>
  );
}

export function AppLayout({ children }: { children?: React.ReactNode } = {}) {
  const { user, roles, activeHospital, hospitals, logout, switchHospital, hasRole } = useAuth();
  const t = useT();
  const { lang } = useLang();
  const toast = useToast();
  const navigate = useNavigate();
  const location = useLocation();
  const queryClient = useQueryClient();
  const [userMenuOpen, setUserMenuOpen] = useState(false);
  const [commandOpen, setCommandOpen] = useState(false);
  const [moreOpen, setMoreOpen] = useState(false);
  const [aiModalOpen, setAiModalOpen] = useState(false);
  const userMenuRef = useRef<HTMLDivElement>(null);

  // Background departure alarm for patient's scheduled appointments today
  useAppointmentDepartureAlarm();

  // Register service worker for reliable background & closed-tab notifications
  useEffect(() => {
    registerServiceWorker().catch(() => {});
  }, []);

  // Real-time personal notifications: show toast + trigger native OS notification & audio chime
  const handleLiveEvent = useCallback(
    (event: { type: string; data?: unknown }) => {
      if (event.type !== 'notification.created') return;
      const n = event.data as { title?: string; body?: string } | undefined;
      if (!n) return;
      const loc = localizeNotification(n.title, n.body, lang);
      toast.info(loc.title, loc.body);

      // Trigger native browser notification and sound alert
      const titleLower = (n.title || '').toLowerCase();
      const bodyLower = (n.body || '').toLowerCase();
      if (
        titleLower.includes('called') ||
        titleLower.includes('turn now') ||
        titleLower.includes('جاهز للدخول') ||
        titleLower.includes('حان دورك') ||
        titleLower.includes('ادخل') ||
        bodyLower.includes('حان دورك') ||
        bodyLower.includes('تفضل بالدخول') ||
        bodyLower.includes('waiting for you')
      ) {
        void showBrowserNotification({
          title: loc.title,
          body: loc.body,
          sound: 'urgent',
          url: '/queues/mine',
        });
      } else if (
        titleLower.includes('ready') ||
        titleLower.includes('turn is soon') ||
        titleLower.includes('approaching') ||
        titleLower.includes('اقترب') ||
        bodyLower.includes('دورك اقترب') ||
        bodyLower.includes('استعد') ||
        bodyLower.includes('next in line')
      ) {
        void showBrowserNotification({
          title: loc.title,
          body: loc.body,
          sound: 'chime',
          url: '/queues/mine',
        });
      } else if (
        titleLower.includes('depart') ||
        titleLower.includes('reminder') ||
        titleLower.includes('التحرك') ||
        titleLower.includes('تذكير') ||
        bodyLower.includes('التحرك للمستشفى')
      ) {
        void showBrowserNotification({
          title: loc.title,
          body: loc.body,
          sound: 'chime',
          url: '/appointments',
        });
      } else {
        void showBrowserNotification({
          title: loc.title,
          body: loc.body,
          sound: 'chime',
        });
      }
    },
    // useQueueLive keeps the latest handler in a ref, so identity churn is safe
    [lang, toast],
  );

  useQueueLive({ enabled: true, onEvent: handleLiveEvent });

  const isStaff = hasRole('DOCTOR', 'RECEPTIONIST', 'NURSE', 'DEPARTMENT_MANAGER', 'HOSPITAL_ADMIN', 'SYSTEM_ADMIN');

  const { primaryItems, advancedItems } = useMemo(() => {
    const pRole = primaryRole(roles) ?? 'PATIENT';
    const isStaffUser = pRole !== 'PATIENT';
    const seen = new Set<string>();
    const base = [...NAV_ITEMS.filter((i) => i.to !== '/assistant'), AI_NAV, ...NAV_ITEMS.filter((i) => i.to === '/assistant')];
    const filtered = base.filter((item) => {
      // If staff user, don't show patient-only routes
      if (isStaffUser && item.roles.length === 1 && item.roles[0] === 'PATIENT') return false;
      // If home route ('/'), only show the one matching the user's primary role
      if (item.to === '/' && !item.roles.includes(pRole)) return false;
      if (!item.roles.some((r) => roles.includes(r))) return false;
      const key = `${item.to}|${item.labelKey}`;
      if (seen.has(key)) return false;
      seen.add(key);
      return true;
    });

    const primary: NavItem[] = [];
    const advanced: NavItem[] = [];

    for (const item of filtered) {
      if (item.section === 'advanced') {
        advanced.push(item);
      } else {
        primary.push(item);
      }
    }

    return { primaryItems: primary, advancedItems: advanced };
  }, [roles]);

  const items = useMemo(() => [...primaryItems, ...advancedItems], [primaryItems, advancedItems]);

  const isCurrentInAdvanced = useMemo(() => {
    return advancedItems.some((item) =>
      item.end
        ? location.pathname === item.to
        : location.pathname === item.to || (item.to !== '/' && location.pathname.startsWith(item.to))
    );
  }, [advancedItems, location.pathname]);

  const [advancedOpen, setAdvancedOpen] = useState(isCurrentInAdvanced);

  useEffect(() => {
    if (isCurrentInAdvanced) {
      setAdvancedOpen(true);
    }
  }, [isCurrentInAdvanced]);

  // Mobile dock: role-specific primary destinations + a trailing "More" entry.
  const dockItems = useMemo(() => {
    const role = primaryRole(roles) ?? 'PATIENT';
    const paths = MOBILE_DOCK[role] ?? [];
    const seen = new Set<string>();
    const resolved: NavItem[] = [];
    for (const p of paths) {
      const found = items.find((i) => i.to === p && !seen.has(`${i.to}|${i.labelKey}`));
      if (found) {
        seen.add(`${found.to}|${found.labelKey}`);
        resolved.push(found);
      }
    }
    return resolved;
  }, [roles, items]);

  // Everything not in the dock lives in the "More" sheet on mobile.
  // The user explicitly instructed: remove "reports and results" and the 2 "assistant" links from More.
  const moreItems = useMemo(() => {
    const dockKeys = new Set(dockItems.map((i) => `${i.to}|${i.labelKey}`));
    return items.filter((i) => {
      if (dockKeys.has(`${i.to}|${i.labelKey}`)) return false;
      // Filter out Reports & Results from More
      if (i.labelKey === 'nav.reportsAndResults') return false;
      // Filter out AI Assistant from More (opened as sleek popup)
      if (i.to === '/assistant' || i.labelKey.includes('Assistant') || i.labelKey.includes('assistant')) return false;
      return true;
    });
  }, [items, dockItems]);

  useEffect(() => {
    setMoreOpen(false);
  }, [location.pathname]);

  useEffect(() => {
    if (!userMenuOpen) return;
    const handler = (e: MouseEvent | TouchEvent) => {
      if (userMenuRef.current && !userMenuRef.current.contains(e.target as Node)) setUserMenuOpen(false);
    };
    const handleKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        setUserMenuOpen(false);
      }
    };
    document.addEventListener('mousedown', handler);
    document.addEventListener('touchstart', handler, { passive: true });
    document.addEventListener('keydown', handleKeyDown);
    return () => {
      document.removeEventListener('mousedown', handler);
      document.removeEventListener('touchstart', handler);
      document.removeEventListener('keydown', handleKeyDown);
    };
  }, [userMenuOpen]);

  useEffect(() => {
    const handleCommandShortcut = (event: KeyboardEvent) => {
      if ((event.ctrlKey || event.metaKey) && event.key.toLowerCase() === 'k') {
        event.preventDefault();
        setCommandOpen(true);
      }
    };
    document.addEventListener('keydown', handleCommandShortcut);
    return () => document.removeEventListener('keydown', handleCommandShortcut);
  }, []);

  const switchMutation = useMutation({
    mutationFn: (hospitalId: string) => switchHospital(hospitalId),
    onSuccess: () => {
      queryClient.clear();
      toast.success(t('common.hospitalSwitched'));
    },
    onError: (e) => toast.error(t('common.switchFailed'), e instanceof Error ? e.message : undefined),
  });

  const handleLogout = async () => {
    await logout();
    navigate('/login', { replace: true });
  };

  const renderNavLink = (item: NavItem) => (
    <NavLink
      key={`${item.to}-${item.labelKey}`}
      to={item.to}
      end={item.end}
      className={({ isActive }) =>
        cn(
          'group relative flex items-center gap-3 rounded-2xl px-3.5 py-2.5 text-xs font-bold transition-all duration-200',
          isActive
            ? 'bg-emerald-500/15 dark:bg-emerald-500/20 text-emerald-800 dark:text-emerald-300 font-extrabold shadow-xs border border-emerald-500/30'
            : 'text-slate-600 dark:text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-800/60 hover:text-slate-900 dark:hover:text-slate-200',
        )
      }
    >
      {({ isActive }) => (
        <>
          <span className={cn('shrink-0 transition-colors', isActive ? 'text-teal-600 dark:text-teal-400' : 'text-slate-400 group-hover:text-slate-600 dark:group-hover:text-slate-300')}>
            {item.icon}
          </span>
          <span className="truncate">{t(item.labelKey)}</span>
          {item.to === '/notifications' && (
            <span className="ms-auto flex h-4 w-4 items-center justify-center rounded-full bg-rose-500 text-[9px] font-bold text-white">
              3
            </span>
          )}
        </>
      )}
    </NavLink>
  );

  const sidebar = (
    <div className="flex h-full flex-col bg-white dark:bg-[#0a1222] text-slate-800 dark:text-slate-100">
      {/* Role Portal Indicator in Sidebar */}
      <div className="px-5 py-4 border-b border-slate-100 dark:border-slate-800/80 flex items-center justify-between">
        <span className="text-xs font-bold text-slate-400 dark:text-slate-500 uppercase tracking-wider">
          {t(`role.${primaryRole(roles) ?? 'PATIENT'}`)}
        </span>
        <span className="rounded-full bg-teal-500/10 dark:bg-teal-500/20 px-2 py-0.5 text-[10px] font-mono font-bold text-teal-700 dark:text-teal-300 ring-1 ring-teal-500/30">
          2026
        </span>
      </div>

      <nav aria-label={t('nav.mainNavigation')} className="flex-1 space-y-1.5 overflow-y-auto p-3.5">
        {primaryItems.map(renderNavLink)}

        {advancedItems.length > 0 && (
          <div className="pt-3 mt-3 border-t border-slate-100 dark:border-slate-800/60">
            <button
              type="button"
              onClick={() => setAdvancedOpen((prev) => !prev)}
              className="flex w-full items-center justify-between px-3.5 py-2 text-xs font-bold uppercase tracking-wider text-slate-500 dark:text-slate-400 hover:text-slate-800 dark:hover:text-slate-200 transition-colors rounded-xl hover:bg-slate-50 dark:hover:bg-slate-800/40"
            >
              <span className="flex items-center gap-2">
                <IconSettings size={14} className="text-teal-600 dark:text-teal-400/80" />
                <span>{lang === 'ar' ? 'إدارة متقدمة وتهيئة' : 'Advanced Operations'}</span>
              </span>
              <span className="text-[10px] text-slate-400">{advancedOpen ? '▲' : '▼'}</span>
            </button>
            {advancedOpen && (
              <div className="mt-1 space-y-1 ps-1 animate-fade-in">
                {advancedItems.map(renderNavLink)}
              </div>
            )}
          </div>
        )}
      </nav>

      {activeHospital && (
        <div className="border-t border-slate-100 dark:border-slate-800/80 p-3 mx-3 mb-2 rounded-2xl bg-slate-50 dark:bg-slate-900/60 border border-slate-200/80 dark:border-slate-800/80">
          <div className="flex items-center gap-2">
            <span className="beacon-dot text-emerald-400" />
            <p className="text-[10px] font-bold uppercase tracking-wider text-teal-600 dark:text-teal-400/80">{t('common.facility')}</p>
          </div>
          <p className="mt-1 truncate text-xs font-semibold text-slate-700 dark:text-slate-200">
            {localizeHospital(activeHospital.name, t)}
          </p>
        </div>
      )}

      {/* User profile and logout footer in sidebar */}
      <div className="border-t border-slate-100 dark:border-slate-800/80 p-3.5 bg-slate-50/70 dark:bg-slate-950/80 flex items-center justify-between gap-2.5">
        <Link
          to="/profile"
          className="flex items-center gap-3 min-w-0 flex-1 rounded-2xl p-2 hover:bg-slate-200/60 dark:hover:bg-slate-800/60 transition-colors"
        >
          <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-full bg-teal-600 text-xs font-bold text-white shadow-sm ring-2 ring-teal-500/20">
            {(user?.full_name ?? 'U')
              .split(' ')
              .map((p) => p[0])
              .slice(0, 2)
              .join('')
              .toUpperCase()}
          </span>
          <div className="min-w-0 truncate">
            <p className="truncate text-xs font-bold text-slate-900 dark:text-slate-100">{user?.full_name || (lang === 'ar' ? 'محمد سيد' : 'Mohamed Sayed')}</p>
            <p className="truncate text-[10px] text-teal-600 dark:text-teal-400 font-semibold">
              {primaryRole(roles) === 'PATIENT'
                ? (lang === 'ar' ? `رقم المريض: ${user?.id ? user.id.slice(0, 6) : '102458'}` : `Patient ID: ${user?.id ? user.id.slice(0, 6) : '102458'}`)
                : t(`role.${primaryRole(roles) ?? 'PATIENT'}`)}
            </p>
          </div>
        </Link>
        <button
          type="button"
          onClick={() => {
            void handleLogout();
          }}
          title={t('common.signOut')}
          aria-label={t('common.signOut')}
          className="rounded-xl p-2 text-rose-500 hover:bg-rose-50 dark:hover:bg-rose-500/15 transition-colors shrink-0 cursor-pointer"
        >
          <IconLogout size={17} />
        </button>
      </div>
    </div>
  );

  const dockIsActive = (item: NavItem) =>
    item.end
      ? location.pathname === item.to
      : location.pathname === item.to || (item.to !== '/' && location.pathname.startsWith(item.to));

  return (
    <div className="min-h-screen flex flex-col bg-[#f4f7fb] dark:bg-[#070e1b]">
      {/* Top Full-Width Header */}
      <header className="sticky top-0 z-50 flex h-16 sm:h-18 w-full items-center justify-between border-b border-slate-200/80 dark:border-slate-800/80 bg-white/95 dark:bg-[#0a1222]/95 px-4 sm:px-6 lg:px-8 backdrop-blur-md shadow-xs transition-colors">
        <div className="flex items-center gap-3 sm:gap-4 shrink-0">
          <PulseOpsLogo size="md" showSubtitle={false} className="origin-start shrink-0" />

          {/* Live system radar indicator on desktop */}
          <div className="hidden items-center gap-2 rounded-full border border-teal-500/20 bg-teal-500/5 px-3 py-1 text-xs font-medium text-teal-700 dark:border-teal-500/30 dark:bg-teal-500/10 dark:text-teal-300 md:flex shrink-0">
            <span className="beacon-dot text-emerald-500" />
            <span className="text-[11px] font-bold tracking-wide">PulseOps Live</span>
          </div>
        </div>

        {/* Expansive Search bar matching reference design */}
        <button
          type="button"
          onClick={() => setCommandOpen(true)}
          className="hidden md:flex h-11 max-w-md lg:max-w-lg xl:max-w-xl flex-1 items-center gap-3 rounded-full border border-slate-200/90 dark:border-slate-800 bg-slate-50/80 dark:bg-slate-900/60 px-5 text-start text-xs font-medium text-slate-400 transition-all hover:border-teal-500/40 hover:bg-white hover:text-slate-700 hover:shadow-xs dark:hover:border-teal-400/30 dark:hover:bg-slate-900 dark:hover:text-slate-200 mx-4"
        >
          <IconSearch size={17} className="shrink-0 text-slate-400" />
          <span className="min-w-0 flex-1 truncate">{lang === 'ar' ? 'ابحث عن طبيب أو تخصص أو خدمة ...' : 'Search for doctor, specialty, or service...'}</span>
          <kbd className="rounded-full border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800 px-2.5 py-0.5 font-mono text-[10px] font-semibold text-slate-400 dark:text-slate-500">Ctrl K</kbd>
        </button>

        <div className="flex items-center gap-1.5 sm:gap-2 lg:gap-3 shrink-0">
          {/* AI assistant shortcut — opens luxury popup modal */}
          <button
            type="button"
            onClick={() => setAiModalOpen(true)}
            aria-label={t('nav.aiAssistant')}
            className="flex items-center justify-center rounded-xl p-2 text-slate-500 transition-colors hover:bg-slate-100 hover:text-teal-700 dark:text-slate-400 dark:hover:bg-slate-800 dark:hover:text-teal-300 shrink-0 cursor-pointer"
          >
            <IconChat size={20} />
          </button>

          {/* Language switcher (on desktop in header; on mobile placed conveniently in More sheet) */}
          <div className="hidden md:flex">
            <LanguageSwitcher />
          </div>

          {/* Theme toggle */}
          <ThemeToggle />

          {/* Hospital switcher (staff only) */}
          {isStaff && hospitals.length > 1 && (
            <div className="hidden sm:block w-32 sm:w-40 xl:w-52 shrink-0">
              <Select
                aria-label={t('common.activeHospital')}
                value={activeHospital?.id ?? ''}
                onChange={(e) => switchMutation.mutate(e.target.value)}
                className="h-9 text-xs truncate"
                disabled={switchMutation.isPending}
              >
                {hospitals.map((h) => (
                  <option key={h.id} value={h.id}>
                    {localizeHospital(h.name, t)}
                  </option>
                ))}
              </Select>
            </div>
          )}

          <NotificationsDropdown />

          {/* User Profile Avatar Button */}
          <div className="relative shrink-0" ref={userMenuRef}>
            <button
              type="button"
              onClick={() => setUserMenuOpen((o) => !o)}
              aria-expanded={userMenuOpen}
              aria-haspopup="menu"
              aria-label={t('nav.profile')}
              className="flex items-center gap-2 rounded-xl p-1 sm:p-1.5 transition-colors hover:bg-slate-100 dark:hover:bg-slate-800 focus-visible:outline focus-visible:outline-2 focus-visible:outline-teal-600 cursor-pointer"
            >
              <span className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-teal-600 text-xs font-bold text-white shadow-xs ring-2 ring-teal-500/20">
                {(user?.full_name ?? 'U')
                  .split(' ')
                  .map((p) => p[0])
                  .slice(0, 2)
                  .join('')
                  .toUpperCase()}
              </span>
              <span className="hidden xl:block max-w-[130px] text-start">
                <span className="block truncate text-xs font-bold text-slate-800 dark:text-slate-200">{user?.full_name}</span>
                <span className="block truncate text-[10px] text-slate-500 dark:text-slate-400">
                  {t(`role.${primaryRole(roles) ?? 'PATIENT'}`)}
                </span>
              </span>
              <span className="hidden xl:block shrink-0 text-slate-400 dark:text-slate-500">
                <IconChevronDown size={14} />
              </span>
            </button>

            {userMenuOpen && (
              <div
                role="menu"
                className="absolute end-0 top-full z-50 mt-2.5 w-72 max-w-[calc(100vw-1.5rem)] rtl:left-0 rtl:right-auto ltr:right-0 ltr:left-auto overflow-hidden rounded-2xl border border-slate-200/90 dark:border-slate-800 bg-white dark:bg-[#0c182c] shadow-2xl animate-scale-in origin-top motion-reduce:animate-none ring-1 ring-slate-900/10 dark:ring-white/10"
              >
                <div className="border-b border-slate-100 dark:border-slate-800/80 px-4 py-3 bg-slate-50/70 dark:bg-slate-900/60">
                  <p className="truncate text-sm font-bold text-slate-800 dark:text-slate-100">{user?.full_name}</p>
                  <p className="truncate text-xs text-slate-500 dark:text-slate-400">{user?.email}</p>
                  <div className="mt-1.5 flex flex-wrap gap-1">
                    {roles.map((r) => (
                      <Badge key={r} variant="teal">
                        {t(`role.${r}`)}
                      </Badge>
                    ))}
                  </div>
                </div>
                <div className="p-1.5 space-y-0.5 bg-white dark:bg-[#0c182c]">
                  <Link
                    to="/profile"
                    role="menuitem"
                    onClick={() => setUserMenuOpen(false)}
                    className="flex min-h-10 items-center gap-2.5 rounded-xl px-3 py-2 text-sm font-medium text-slate-700 dark:text-slate-300 transition-colors hover:bg-slate-100 dark:hover:bg-slate-800"
                  >
                    <IconUser size={16} /> {t('nav.profile')}
                  </Link>
                  <Link
                    to="/notifications"
                    role="menuitem"
                    onClick={() => setUserMenuOpen(false)}
                    className="flex min-h-10 items-center gap-2.5 rounded-xl px-3 py-2 text-sm font-medium text-slate-700 dark:text-slate-300 transition-colors hover:bg-slate-100 dark:hover:bg-slate-800"
                  >
                    <IconList size={16} /> {t('nav.notifications')}
                  </Link>
                  <div className="pt-1 mt-1 border-t border-slate-100 dark:border-slate-800/60">
                    <button
                      type="button"
                      role="menuitem"
                      onClick={handleLogout}
                      className="flex min-h-11 w-full items-center gap-2.5 rounded-xl px-3 py-2 text-sm font-bold text-red-600 dark:text-red-400 transition-colors hover:bg-red-50 dark:hover:bg-red-500/10 cursor-pointer"
                    >
                      <IconLogout size={16} /> {t('common.signOut')}
                    </button>
                  </div>
                </div>
              </div>
            )}
          </div>
        </div>
      </header>

      {/* Main Body Layout: Sticky Sidebar + Scrollable Content */}
      <div className="flex flex-1 min-h-[calc(100vh-4.5rem)]">
        {/* Desktop Sidebar */}
        <aside className="hidden lg:block w-64 shrink-0 border-e border-slate-200/80 dark:border-slate-800/80 bg-white dark:bg-[#0a1222] sticky top-16 sm:top-18 h-[calc(100vh-4.5rem)]">
          {sidebar}
        </aside>

        {/* Content Area */}
        <div className="flex-1 min-w-0 flex flex-col">
          <NotificationPermissionBanner />
          <OfflineBanner />

          <main className="flex-1 px-4 sm:px-6 lg:px-8 py-6 pb-above-dock lg:pb-12">
            <div className="mx-auto w-full max-w-7xl" key={location.pathname}>
              <div className="animate-fade-in-up motion-reduce:animate-none">
                {children ?? <Outlet />}
              </div>
            </div>
          </main>

          <footer className="hidden lg:block border-t border-slate-200/80 dark:border-slate-800/80 px-6 py-4 text-center text-xs text-slate-400 dark:text-slate-500 bg-white/40 dark:bg-[#0a1222]/40">
            {t('common.footer')}
          </footer>
        </div>
      </div>

      {/* Mobile Floating Bottom Navigation Dock (phones only < md) */}
      {dockItems.length > 0 && (
        <div className="fixed bottom-0 inset-x-0 z-30 flex justify-center px-2 sm:px-4 md:hidden pointer-events-none">
          <nav
            aria-label={t('nav.mainNavigation')}
            className="pointer-events-auto w-full max-w-md sm:max-w-lg flex items-stretch justify-around liquid-glass safe-bottom-dock rounded-t-2xl border-x border-t border-slate-200/80 dark:border-teal-500/25 bg-white/96 dark:bg-[#070e1b]/96 backdrop-blur-2xl shadow-2xl"
          >
            {dockItems.map((item) => {
              const isActive = dockIsActive(item);
              const shortConfig = SHORT_DOCK_LABELS[item.labelKey];
              const labelText = shortConfig
                ? (lang === 'ar' ? shortConfig.ar : shortConfig.en)
                : t(item.labelKey);

              return (
                <Link
                  key={item.to}
                  to={item.to}
                  className={cn(
                    'relative flex flex-1 min-w-0 flex-col items-center justify-center gap-0.5 sm:gap-1 rounded-xl sm:rounded-2xl py-1.5 text-center transition-all duration-200 active:scale-90',
                    isActive
                      ? 'text-teal-600 dark:text-teal-400 font-bold'
                      : 'text-slate-500 hover:text-slate-700 dark:text-slate-400 dark:hover:text-slate-200',
                  )}
                >
                  {/* Frosted Pill Capsule around active icon */}
                  <span
                    className={cn(
                      'flex items-center justify-center w-10 sm:w-12 h-6 sm:h-7 rounded-full transition-all duration-300',
                      isActive
                        ? 'bg-teal-500/20 dark:bg-teal-400/20 border border-teal-500/40 dark:border-teal-400/40 shadow-[inset_0_1px_1px_rgba(255,255,255,0.3)] text-teal-600 dark:text-teal-300'
                        : 'text-slate-400 dark:text-slate-400'
                    )}
                  >
                    {item.icon}
                  </span>
                  <span className="truncate w-full text-[9px] sm:text-[10px] font-bold tracking-tight leading-tight px-0.5">
                    {labelText}
                  </span>
                </Link>
              );
            })}

            {/* More — opens the bottom sheet with the remaining destinations */}
            <button
              type="button"
              onClick={() => setMoreOpen(true)}
              aria-label={t('nav.more')}
              aria-expanded={moreOpen}
              className={cn(
                'relative flex flex-1 min-w-0 flex-col items-center justify-center gap-0.5 sm:gap-1 rounded-xl sm:rounded-2xl py-1.5 text-center transition-all duration-200 active:scale-90',
                moreOpen ? 'text-teal-600 dark:text-teal-400' : 'text-slate-500 hover:text-slate-700 dark:text-slate-400 dark:hover:text-slate-200',
              )}
            >
              <span className="flex items-center justify-center w-10 sm:w-12 h-6 sm:h-7 rounded-full text-slate-400 dark:text-slate-400">
                <IconMoreHorizontal size={18} />
              </span>
              <span className="truncate w-full text-[9px] sm:text-[10px] font-bold tracking-tight leading-tight px-0.5">
                {t('nav.more')}
              </span>
            </button>
          </nav>
        </div>
      )}

      {/* Mobile "More" bottom sheet — everything outside the dock + User Account & Sign Out */}
      <Dialog
        open={moreOpen}
        onClose={() => setMoreOpen(false)}
        title={t('nav.moreMenu')}
        alwaysSheet
      >
        <div className="space-y-4">
          {/* User Account Summary Card on Mobile */}
          <div className="flex items-center gap-3 p-3 rounded-2xl bg-slate-50 dark:bg-slate-900/80 border border-slate-200/80 dark:border-slate-800">
            <span className="flex h-11 w-11 shrink-0 items-center justify-center rounded-2xl bg-primary-600 text-sm font-bold text-white shadow-sm ring-2 ring-primary-500/20">
              {(user?.full_name ?? 'U')
                .split(' ')
                .map((p) => p[0])
                .slice(0, 2)
                .join('')
                .toUpperCase()}
            </span>
            <div className="min-w-0 flex-1">
              <p className="truncate text-sm font-bold text-slate-800 dark:text-slate-100">{user?.full_name}</p>
              <p className="truncate text-xs text-slate-500 dark:text-slate-400">{user?.email}</p>
              <div className="mt-1 flex flex-wrap gap-1">
                {roles.map((r) => (
                  <Badge key={r} variant="teal">
                    {t(`role.${r}`)}
                  </Badge>
                ))}
              </div>
            </div>
          </div>

          {/* Hospital Switcher inside Mobile More menu for staff with multiple hospitals */}
          {isStaff && hospitals.length > 1 && (
            <div className="p-3 rounded-2xl bg-teal-500/5 border border-teal-500/15 space-y-1.5">
              <label className="text-[11px] font-bold text-teal-700 dark:text-teal-300">
                {t('common.activeHospital')}
              </label>
              <Select
                aria-label={t('common.activeHospital')}
                value={activeHospital?.id ?? ''}
                onChange={(e) => switchMutation.mutate(e.target.value)}
                className="h-10 text-xs w-full"
                disabled={switchMutation.isPending}
              >
                {hospitals.map((h) => (
                  <option key={h.id} value={h.id}>
                    {localizeHospital(h.name, t)}
                  </option>
                ))}
              </Select>
            </div>
          )}

          {/* Language Switcher inside More Menu */}
          <div className="flex items-center justify-between p-3 rounded-2xl bg-slate-50 dark:bg-slate-900/80 border border-slate-200/80 dark:border-slate-800">
            <span className="flex items-center gap-2.5 text-xs font-bold text-slate-700 dark:text-slate-300">
              <IconGlobe size={18} className="text-teal-600 dark:text-teal-400" />
              <span>{lang === 'ar' ? 'لغة الواجهة (Language)' : 'Interface Language'}</span>
            </span>
            <LanguageSwitcher />
          </div>

          {/* AI Assistant Quick Trigger inside More sheet */}
          <button
            type="button"
            onClick={() => {
              setMoreOpen(false);
              setAiModalOpen(true);
            }}
            className="w-full flex items-center justify-between p-3 rounded-2xl bg-gradient-to-r from-teal-500/10 via-cyan-500/10 to-transparent border border-teal-500/30 text-start cursor-pointer hover:border-teal-500/50 transition-all active:scale-[0.99]"
          >
            <div className="flex items-center gap-3">
              <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-teal-500 text-slate-950 font-bold text-xs shadow-glow">
                AI
              </span>
              <div>
                <p className="text-xs font-black text-slate-900 dark:text-white">
                  {lang === 'ar' ? 'المساعد الطبي الذكي' : 'AI Medical Assistant'}
                </p>
                <p className="text-[11px] text-slate-500 dark:text-slate-400">
                  {lang === 'ar' ? 'استشارة فورية ومساعدة في الحجز والخطوات' : 'Instant AI triage & visit guidance'}
                </p>
              </div>
            </div>
            <span className="text-teal-600 dark:text-teal-400 font-bold text-xs">
              {lang === 'ar' ? 'فتح المحادثة ↗' : 'Open Chat ↗'}
            </span>
          </button>

          {/* Navigation links */}
          <nav aria-label={t('nav.moreMenu')} className="grid grid-cols-1 gap-1">
            <Link
              to="/profile"
              onClick={() => setMoreOpen(false)}
              className="flex min-h-11 items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-semibold text-slate-700 hover:bg-slate-100 dark:text-slate-300 dark:hover:bg-slate-800 transition-colors"
            >
              <span className="shrink-0 text-slate-400 dark:text-slate-500">
                <IconUser size={18} />
              </span>
              <span className="truncate">{t('nav.profile')}</span>
            </Link>

            <Link
              to="/notifications"
              onClick={() => setMoreOpen(false)}
              className="flex min-h-11 items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-semibold text-slate-700 hover:bg-slate-100 dark:text-slate-300 dark:hover:bg-slate-800 transition-colors"
            >
              <span className="shrink-0 text-slate-400 dark:text-slate-500">
                <IconList size={18} />
              </span>
              <span className="truncate">{t('nav.notifications')}</span>
            </Link>

            {moreItems.map((item) => {
              const isActive = dockIsActive(item);
              return (
                <Link
                  key={`${item.to}-${item.labelKey}`}
                  to={item.to}
                  onClick={() => setMoreOpen(false)}
                  className={cn(
                    'flex min-h-11 items-center gap-3 rounded-xl px-3 py-2.5 text-sm font-semibold transition-colors',
                    isActive
                      ? 'bg-teal-500/10 text-teal-700 dark:bg-teal-400/15 dark:text-teal-300'
                      : 'text-slate-700 hover:bg-slate-100 dark:text-slate-300 dark:hover:bg-slate-800',
                  )}
                >
                  <span className={cn('shrink-0', isActive ? 'text-teal-600 dark:text-teal-400' : 'text-slate-400 dark:text-slate-500')}>
                    {item.icon}
                  </span>
                  <span className="truncate">{t(item.labelKey)}</span>
                </Link>
              );
            })}
          </nav>

          {/* Explicit, high-visibility Sign Out Button on Mobile */}
          <div className="pt-2 border-t border-slate-200/80 dark:border-slate-800">
            <button
              type="button"
              onClick={() => {
                setMoreOpen(false);
                void handleLogout();
              }}
              className="flex min-h-12 w-full items-center justify-center gap-2.5 rounded-2xl bg-red-500/10 hover:bg-red-500/20 text-red-600 dark:text-red-400 font-bold text-sm border border-red-500/20 active:scale-95 transition-all cursor-pointer shadow-sm"
            >
              <IconLogout size={18} />
              <span>{t('common.signOut')}</span>
            </button>
          </div>
        </div>
      </Dialog>

      {/* Patient AI FAB is rendered on tablet and desktop */}
      {hasRole('PATIENT') && <AiFab onOpen={() => setAiModalOpen(true)} />}

      {/* AI Assistant Floating Modal Popup */}
      <Dialog
        open={aiModalOpen}
        onClose={() => setAiModalOpen(false)}
        title={lang === 'ar' ? 'المساعد الطبي الذكي · PulseOps AI' : 'PulseOps AI Medical Assistant'}
        size="xl"
      >
        <div className="h-[75vh] max-h-[700px] flex flex-col -m-4 sm:-m-6">
          <AssistantChat />
        </div>
      </Dialog>

      <CommandPalette open={commandOpen} onClose={() => setCommandOpen(false)} items={items} />
    </div>
  );
}

function AiFab({ onOpen }: { onOpen: () => void }) {
  const location = useLocation();
  const t = useT();
  if (location.pathname.startsWith('/assistant')) return null;
  return (
    <button
      type="button"
      onClick={onOpen}
      aria-label={t('nav.aiAssistant')}
      className="fixed bottom-6 end-6 z-30 hidden md:flex items-center gap-2.5 rounded-full bg-gradient-to-r from-teal-500 via-primary-600 to-cyan-500 px-4 py-2.5 text-white shadow-xl shadow-teal-500/25 transition-all duration-300 hover:scale-105 hover:shadow-glow-lg active:scale-95 group focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary-500 cursor-pointer"
    >
      <span className="flex h-7 w-7 items-center justify-center rounded-full bg-white/20">
        <IconChat size={16} />
      </span>
      <span className="text-xs font-bold tracking-tight">{t('nav.aiAssistant')}</span>
      <span className="h-2 w-2 rounded-full bg-emerald-300 animate-pulse" />
    </button>
  );
}
