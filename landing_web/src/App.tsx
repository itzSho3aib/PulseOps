import { lazy, useEffect } from 'react';
import { Navigate, Route, Routes } from 'react-router-dom';
import { AppLayout } from '@/layouts/AppLayout';
import { RequireAuth } from '@/components/ProtectedRoute';
import { useAuth, primaryRole } from '@/auth/AuthContext';

// Landing page (public)
const LandingPage = lazy(() => import('@/pages/public/LandingPage'));

// Auth (standalone)
const Login = lazy(() => import('@/pages/auth/Login'));
const Register = lazy(() => import('@/pages/auth/Register'));
const ForgotPassword = lazy(() => import('@/pages/auth/ForgotPassword'));
const ResetPassword = lazy(() => import('@/pages/auth/ResetPassword'));

// Public site (standalone layout)
const PublicPlatform = lazy(() => import('@/pages/public/PlatformPage'));
const PublicSolutions = lazy(() => import('@/pages/public/SolutionsPage'));
const PublicAi = lazy(() => import('@/pages/public/AiPage'));
const PublicFeatures = lazy(() => import('@/pages/public/FeaturesPage'));
const PublicAbout = lazy(() => import('@/pages/public/AboutPage'));
const PublicContact = lazy(() => import('@/pages/public/ContactPage'));
const PublicFaq = lazy(() => import('@/pages/public/FaqPage'));
const PublicPrivacy = lazy(() => import('@/pages/public/PrivacyPage'));
const PublicTerms = lazy(() => import('@/pages/public/TermsPage'));
const PublicHelp = lazy(() => import('@/pages/public/HelpPage'));
const ServerErrorPage = lazy(() => import('@/pages/public/ServerErrorPage'));
const MaintenancePage = lazy(() => import('@/pages/public/MaintenancePage'));

// Role dashboards
const PatientDashboard = lazy(() => import('@/pages/patient/PatientDashboard'));
const DoctorDashboard = lazy(() => import('@/pages/doctor/DoctorDashboard'));
const ReceptionistToday = lazy(() => import('@/pages/receptionist/ReceptionistToday'));
const NurseArrivals = lazy(() => import('@/pages/nurse/NurseArrivals'));
const ManagerDashboard = lazy(() => import('@/pages/manager/ManagerDashboard'));
const AdminDashboard = lazy(() => import('@/pages/admin/AdminDashboard'));
const SystemDashboard = lazy(() => import('@/pages/system/SystemDashboard'));

// Patient
const BookAppointment = lazy(() => import('@/pages/patient/BookAppointment'));
const MyAppointments = lazy(() => import('@/pages/patient/MyAppointments'));
const AssistantPage = lazy(() => import('@/pages/patient/AssistantPage'));
const QueueStatus = lazy(() => import('@/pages/patient/QueueStatus'));
const HospitalSearch = lazy(() => import('@/pages/patient/HospitalSearch'));

// Shared
const QueueBoardPage = lazy(() => import('@/pages/shared/QueueBoardPage'));
const NotificationsPage = lazy(() => import('@/pages/shared/NotificationsPage'));
const ProfilePage = lazy(() => import('@/pages/shared/ProfilePage'));
const ForbiddenPage = lazy(() => import('@/pages/shared/ForbiddenPage'));
const NotFoundPage = lazy(() => import('@/pages/shared/NotFoundPage'));

// Doctor
const DoctorUpcoming = lazy(() => import('@/pages/doctor/DoctorUpcoming'));
const DoctorStats = lazy(() => import('@/pages/doctor/DoctorStats'));

// Receptionist
const WalkInsPage = lazy(() => import('@/pages/receptionist/WalkInsPage'));
const NewAppointmentPage = lazy(() => import('@/pages/receptionist/NewAppointmentPage'));

// Manager
const AnalyticsPage = lazy(() => import('@/pages/manager/AnalyticsPage'));
const ForecastPage = lazy(() => import('@/pages/manager/ForecastPage'));
const NoShowPage = lazy(() => import('@/pages/manager/NoShowPage'));
const BottlenecksPage = lazy(() => import('@/pages/manager/BottlenecksPage'));
const RecommendationsPage = lazy(() => import('@/pages/manager/RecommendationsPage'));


// Hospital admin
const DepartmentsPage = lazy(() => import('@/pages/admin/DepartmentsPage'));
const DoctorsPage = lazy(() => import('@/pages/admin/DoctorsPage'));
const ClinicsPage = lazy(() => import('@/pages/admin/ClinicsPage'));
const SchedulesPage = lazy(() => import('@/pages/admin/SchedulesPage'));
const UsersPage = lazy(() => import('@/pages/admin/UsersPage'));
const RagDocumentsPage = lazy(() => import('@/pages/admin/RagDocumentsPage'));
const AiAuditPage = lazy(() => import('@/pages/admin/AiAuditPage'));
const AutomationPage = lazy(() => import('@/pages/admin/AutomationPage'));
const HospitalSettingsPage = lazy(() => import('@/pages/admin/HospitalSettingsPage'));

// System admin
const HospitalsAdminPage = lazy(() => import('@/pages/system/HospitalsAdminPage'));
const HealthPage = lazy(() => import('@/pages/system/HealthPage'));
const AuditLogsPage = lazy(() => import('@/pages/system/AuditLogsPage'));
const AiUsagePage = lazy(() => import('@/pages/system/AiUsagePage'));

const STAFF_FRONTLINE: Array<'DOCTOR' | 'RECEPTIONIST' | 'NURSE'> = ['DOCTOR', 'RECEPTIONIST', 'NURSE'];
const MANAGERS: Array<'DEPARTMENT_MANAGER' | 'HOSPITAL_ADMIN'> = ['DEPARTMENT_MANAGER', 'HOSPITAL_ADMIN'];

/** Renders the right dashboard for the user's primary role. */
function RoleDashboard() {
  const { roles } = useAuth();
  const role = primaryRole(roles);
  if (role === 'SYSTEM_ADMIN') return <SystemDashboard />;
  if (role === 'HOSPITAL_ADMIN') return <AdminDashboard />;
  if (role === 'DEPARTMENT_MANAGER') return <ManagerDashboard />;
  if (role === 'DOCTOR') return <DoctorDashboard />;
  if (role === 'RECEPTIONIST') return <ReceptionistToday />;
  if (role === 'NURSE') return <NurseArrivals />;
  if (role === 'PATIENT') return <PatientDashboard />;
  return <Navigate to="/403" replace />;
}

import { WebSplashLoader } from '@/components/brand/WebSplashLoader';

/** Root route handler: if authenticated, renders AppLayout with RoleDashboard; if unauthenticated, renders LandingPage */
function RootRoute() {
  const { status } = useAuth();
  if (status === 'loading') {
    return <WebSplashLoader />;
  }
  if (status === 'authenticated') {
    return (
      <AppLayout>
        <RoleDashboard />
      </AppLayout>
    );
  }
  return <LandingPage />;
}

function FlutterAppRedirect({ to }: { to: string }) {
  useEffect(() => {
    window.location.href = to;
  }, [to]);
  return <WebSplashLoader message="جاري الانتقال لبوابة PulseOps..." />;
}

export default function App() {
  return (
    <Routes>
      <Route path="/" element={<RootRoute />} />
      <Route path="/landing" element={<LandingPage />} />
      <Route path="/home" element={<LandingPage />} />
      <Route path="/login" element={<FlutterAppRedirect to="/app/#/login" />} />
      <Route path="/register" element={<FlutterAppRedirect to="/app/#/register" />} />
      <Route path="/portal" element={<FlutterAppRedirect to="/app/#/dashboard" />} />
      <Route path="/app" element={<FlutterAppRedirect to="/app/" />} />
      <Route path="/auth/login" element={<Login />} />
      <Route path="/auth/register" element={<Register />} />
      <Route path="/forgot-password" element={<ForgotPassword />} />
      <Route path="/reset-password" element={<ResetPassword />} />

      {/* Public site */}
      <Route path="/platform" element={<PublicPlatform />} />
      <Route path="/solutions" element={<PublicSolutions />} />
      <Route path="/ai" element={<PublicAi />} />
      <Route path="/features" element={<PublicFeatures />} />
      <Route path="/about" element={<PublicAbout />} />
      <Route path="/contact" element={<PublicContact />} />
      <Route path="/faq" element={<PublicFaq />} />
      <Route path="/help" element={<PublicHelp />} />
      <Route path="/privacy" element={<PublicPrivacy />} />
      <Route path="/terms" element={<PublicTerms />} />
      <Route path="/500" element={<ServerErrorPage />} />
      <Route path="/maintenance" element={<MaintenancePage />} />

      <Route element={<RequireAuth />}>
        <Route element={<AppLayout />}>
          <Route path="dashboard" element={<Navigate to="/" replace />} />

          {/* Shared (any role) */}
          <Route path="notifications" element={<NotificationsPage />} />
          <Route path="profile" element={<ProfilePage />} />
          <Route path="queue" element={<RequireAuth roles={STAFF_FRONTLINE} />}>
            <Route index element={<QueueBoardPage />} />
          </Route>

          {/* Patient */}
          <Route element={<RequireAuth roles={['PATIENT']} />}>
            <Route path="book" element={<BookAppointment />} />
            <Route path="appointments" element={<MyAppointments />} />
            <Route path="queues/mine" element={<QueueStatus />} />
            <Route path="hospitals" element={<HospitalSearch />} />
          </Route>

          {/* AI assistant — every role; the assistant adapts to role & permissions */}
          <Route path="assistant" element={<AssistantPage />} />

          {/* Doctor */}
          <Route element={<RequireAuth roles={['DOCTOR']} />}>
            <Route path="upcoming" element={<DoctorUpcoming />} />
            <Route path="stats" element={<DoctorStats />} />
          </Route>

          {/* Receptionist */}
          <Route element={<RequireAuth roles={['RECEPTIONIST']} />}>
            <Route path="today" element={<Navigate to="/" replace />} />
            <Route path="reception" element={<Navigate to="/" replace />} />
            <Route path="walk-ins" element={<WalkInsPage />} />
            <Route path="appointments/new" element={<NewAppointmentPage />} />
          </Route>

          {/* Nurse */}
          <Route element={<RequireAuth roles={['NURSE']} />}>
            <Route path="arrivals" element={<Navigate to="/" replace />} />
          </Route>

          {/* Department manager */}
          <Route element={<RequireAuth roles={['DEPARTMENT_MANAGER']} />}>
            <Route path="analytics" element={<AnalyticsPage />} />
            <Route path="no-show" element={<NoShowPage />} />
          </Route>

          {/* Manager + admin */}
          <Route element={<RequireAuth roles={MANAGERS} />}>
            <Route path="forecast" element={<ForecastPage />} />
            <Route path="bottlenecks" element={<BottlenecksPage />} />
            <Route path="recommendations" element={<RecommendationsPage />} />
          </Route>

          {/* Hospital admin */}
          <Route element={<RequireAuth roles={['HOSPITAL_ADMIN']} />}>
            <Route path="departments" element={<DepartmentsPage />} />
            <Route path="doctors" element={<DoctorsPage />} />
            <Route path="clinics" element={<ClinicsPage />} />
            <Route path="schedules" element={<SchedulesPage />} />
            <Route path="rag" element={<RagDocumentsPage />} />
            <Route path="audit/ai" element={<AiAuditPage />} />
            <Route path="automation" element={<AutomationPage />} />
            <Route path="settings" element={<HospitalSettingsPage />} />
          </Route>

          {/* Hospital admin + system admin */}
          <Route element={<RequireAuth roles={['HOSPITAL_ADMIN', 'SYSTEM_ADMIN']} />}>
            <Route path="users" element={<UsersPage />} />
          </Route>

          {/* System admin */}
          <Route element={<RequireAuth roles={['SYSTEM_ADMIN']} />}>
            <Route path="hospitals-admin" element={<HospitalsAdminPage />} />
            <Route path="health" element={<HealthPage />} />
            <Route path="audit" element={<AuditLogsPage />} />
            <Route path="ai-usage" element={<AiUsagePage />} />
          </Route>

          <Route path="403" element={<ForbiddenPage />} />
          <Route path="*" element={<NotFoundPage />} />
        </Route>
      </Route>
    </Routes>
  );
}
