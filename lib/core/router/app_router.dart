import '../../features/appointments/screens/checkin_pass_screen.dart';
import '../../features/emergency/screens/emergency_sos_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/appointments/screens/appointments_list_screen.dart';
import '../../features/appointments/screens/book_appointment_screen.dart';
import '../../features/appointments/screens/doctors_directory_screen.dart';
import '../../features/appointments/screens/payment_result_screen.dart';
import '../../features/assistant/screens/ai_assistant_screen.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/verify_email_screen.dart';
import '../../features/auth/screens/verify_sms_screen.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/doctor/screens/doctor_console_screen.dart';
import '../../features/doctor/screens/doctor_appointments_screen.dart';
import '../../features/doctor/screens/doctor_patient_details_screen.dart';
import '../../features/doctor/screens/doctor_queue_screen.dart';
import '../../features/engagement/screens/consultation_chat_screen.dart';
import '../../features/engagement/screens/consultations_screen.dart';
import '../../features/engagement/screens/journey_screen.dart';
import '../../features/engagement/screens/operations_report_screen.dart';
import '../../features/engagement/screens/profile_screen.dart';
import '../../features/engagement/screens/team_roles_screen.dart';
import '../../features/appointments/models/appointment_model.dart';
import '../../features/engagement/screens/wallet_screen.dart';
import '../../features/landing/screens/landing_screen.dart';
import '../../features/queue/screens/queue_board_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/shell/screens/main_shell_screen.dart';
import '../../features/splash/screens/splash_screen.dart';
import '../../features/system_admin/screens/hospital_mesh_screen.dart';
import '../../features/system_admin/screens/system_admin_ai_telemetry_screen.dart';
import '../widgets/not_found_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _shellNavigatorKey =
    GlobalKey<NavigatorState>();

/// Nuvio-grade luxury fluid page transition for standalone/auth routes
CustomTransitionPage<void> _buildFluidTransitionPage({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 240),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curvedAnimation = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      return FadeTransition(
        opacity: curvedAnimation,
        child: child,
      );
    },
  );
}

final routerProvider = Provider<GoRouter>((ref) {
  final authListenable = ValueNotifier<AuthState>(ref.read(authProvider));
  final authSubscription = ref.listen<AuthState>(authProvider, (_, next) {
    authListenable.value = next;
  });
  ref.onDispose(() {
    authSubscription.close();
    authListenable.dispose();
  });

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: authListenable,
    errorBuilder: (context, state) => NotFoundScreen(
      location: state.uri.toString(),
      error: state.error?.toString(),
    ),
    redirect: (context, state) {
      final auth = authListenable.value;
      final path = state.matchedLocation;

      // Splash owns the startup decision; it waits for auth initialization.
      if (path == '/splash') return null;
      if (!auth.isInitialized) return '/splash';

      final isPublic =
          path == '/landing' ||
          path == '/login' ||
          path == '/register' ||
          path == '/verify-email' ||
          path == '/verify-sms' ||
          path == '/forgot-password' ||
          path == '/emergency';

      if (!auth.isAuthenticated) {
        if (isPublic) return null;
        return kIsWeb ? '/landing' : '/login';
      }

      if (path == '/login' ||
          path == '/register' ||
          path == '/verify-email' ||
          path == '/verify-sms' ||
          path == '/forgot-password') {
        return '/dashboard';
      }

      // A patient never reaches staff-only screens, not even by a direct link.
      final userRole = (auth.user?.role ?? 'patient').toLowerCase();
      if (userRole == 'patient' &&
          (path.startsWith('/doctor') ||
              path.startsWith('/team') ||
              path.startsWith('/reports'))) {
        return '/dashboard';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/landing',
        pageBuilder: (context, state) => _buildFluidTransitionPage(
          context: context,
          state: state,
          child: const LandingScreen(),
        ),
      ),
      GoRoute(
        path: '/emergency',
        pageBuilder: (context, state) => _buildFluidTransitionPage(
          context: context,
          state: state,
          child: const EmergencySosScreen(),
        ),
      ),
      GoRoute(
        path: '/',
        redirect: (context, state) {
          final auth = ref.read(authProvider);
          if (auth.isAuthenticated) {
            return '/dashboard';
          }
          if (!kIsWeb) {
            return '/login';
          }
          return '/landing';
        },
      ),
      GoRoute(
        path: '/splash',
        pageBuilder: (context, state) => _buildFluidTransitionPage(
          context: context,
          state: state,
          child: const SplashScreen(),
        ),
      ),
      // Auth routes (outside the main shell)
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => _buildFluidTransitionPage(
          context: context,
          state: state,
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        path: '/register',
        pageBuilder: (context, state) => _buildFluidTransitionPage(
          context: context,
          state: state,
          child: const RegisterScreen(),
        ),
      ),
      GoRoute(
        path: '/verify-email',
        pageBuilder: (context, state) => _buildFluidTransitionPage(
          context: context,
          state: state,
          child: const VerifyEmailScreen(),
        ),
      ),
      GoRoute(
        path: '/verify-sms',
        pageBuilder: (context, state) => _buildFluidTransitionPage(
          context: context,
          state: state,
          child: const VerifySmsScreen(),
        ),
      ),
      GoRoute(
        path: '/forgot-password',
        pageBuilder: (context, state) => _buildFluidTransitionPage(
          context: context,
          state: state,
          child: const ForgotPasswordScreen(),
        ),
      ),

      // Chat lives outside the shell. On phones this keeps the composer above
      // the keyboard without the floating dock covering it, and on wide
      // screens the conversation centres itself instead of stretching.
      GoRoute(
        path: '/consultations/:id',
        pageBuilder: (context, state) => _buildFluidTransitionPage(
          context: context,
          state: state,
          child: ConsultationChatScreen(
            sessionId: state.pathParameters['id'] ?? '',
          ),
        ),
      ),

      // Stripe redirects the browser here after Checkout. It lives outside the
      // shell so the result page is clean and the dock never covers it.
      GoRoute(
        path: '/payment-result',
        pageBuilder: (context, state) => _buildFluidTransitionPage(
          context: context,
          state: state,
          child: PaymentResultScreen(
            sessionId: state.uri.queryParameters['session_id'] ?? '',
            appointmentId: state.uri.queryParameters['appointment_id'] ?? '',
            status: state.uri.queryParameters['status'] ?? '',
          ),
        ),
      ),

      GoRoute(
        path: '/checkin-pass',
        pageBuilder: (context, state) => _buildFluidTransitionPage(
          context: context,
          state: state,
          child: const CheckInPassScreen(),
        ),
      ),
      // Application Shell Routes (Using NoTransitionPage for crisp, zero-ghosting tab switching)
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) {
          return MainShellScreen(child: child);
        },
        routes: [
          GoRoute(
            path: '/dashboard',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const DashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/queue-board',
            redirect: (context, state) {
              final auth = ref.read(authProvider);
              final role = auth.user?.role ?? 'patient';
              if (role == 'patient') {
                return '/dashboard';
              }
              return null;
            },
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const QueueBoardScreen(),
            ),
          ),
          GoRoute(
            path: '/appointments',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const AppointmentsListScreen(),
            ),
          ),
          GoRoute(
            path: '/doctors',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const DoctorsDirectoryScreen(),
            ),
          ),
          GoRoute(
            path: '/book',
            pageBuilder: (context, state) {
              final extra = state.extra is Map ? (state.extra as Map) : const {};
              final dept =
                  extra['department']?.toString() ??
                  extra['dept']?.toString() ??
                  extra['specialty']?.toString() ??
                  state.uri.queryParameters['department'] ??
                  state.uri.queryParameters['dept'] ??
                  state.uri.queryParameters['specialty'];
              final docId =
                  extra['doctorId']?.toString() ??
                  extra['doctor_id']?.toString() ??
                  state.uri.queryParameters['doctorId'] ??
                  state.uri.queryParameters['doctor_id'];
              final docName =
                  extra['doctor']?.toString() ??
                  extra['doctorName']?.toString() ??
                  extra['doctor_name']?.toString() ??
                  state.uri.queryParameters['doctor'] ??
                  state.uri.queryParameters['doctorName'];
              final hospId =
                  extra['hospitalId']?.toString() ??
                  extra['hospital_id']?.toString() ??
                  state.uri.queryParameters['hospitalId'] ??
                  state.uri.queryParameters['hospital_id'];
              final selfBooking =
                  extra['self'] == true ||
                  extra['self']?.toString() == '1' ||
                  state.uri.queryParameters['self'] == '1' ||
                  state.uri.queryParameters['self']?.toLowerCase() == 'true';
              return NoTransitionPage(
                key: state.pageKey,
                child: BookAppointmentScreen(
                  initialDepartment: dept,
                  initialDoctorId: docId,
                  initialDoctorName: docName,
                  initialHospitalId: hospId,
                  staffSelfBooking: selfBooking,
                ),
              );
            },
          ),
          GoRoute(
            path: '/ai-assistant',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const AiAssistantScreen(),
            ),
          ),
          GoRoute(
            path: '/assistant',
            redirect: (context, state) => '/ai-assistant',
          ),
          GoRoute(
            path: '/ask-pulseops',
            redirect: (context, state) => '/ai-assistant',
          ),
          GoRoute(
            path: '/ai-telemetry',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const SystemAdminAiTelemetryScreen(),
            ),
          ),
          GoRoute(
            path: '/hospitals',
            redirect: (context, state) {
              final role = ref.read(authProvider).user?.role ?? 'patient';
              if (role == 'system_admin' || role == 'SYSTEM_ADMIN') return null;
              return '/dashboard';
            },
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const HospitalMeshScreen(),
            ),
          ),
          GoRoute(
            path: '/doctor',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const DoctorConsoleScreen(),
            ),
          ),
          GoRoute(
            path: '/doctor/queue',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const DoctorQueueScreen(),
            ),
          ),
          GoRoute(
            path: '/doctor/appointments',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const DoctorAppointmentsScreen(),
            ),
          ),
          GoRoute(
            path: '/doctor/patient-details/:id',
            pageBuilder: (context, state) {
              final id = state.pathParameters['id'] ?? 'P-45872';
              final name = state.uri.queryParameters['name'] ?? 'Ahmed Hassan';
              return NoTransitionPage(
                key: state.pageKey,
                child: DoctorPatientDetailsScreen(
                  patientId: id,
                  patientName: name,
                ),
              );
            },
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const SettingsScreen(),
            ),
          ),
          GoRoute(
            path: '/journey',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const JourneyScreen(),
            ),
          ),
          GoRoute(
            path: '/profile',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const ProfileScreen(),
            ),
          ),
          GoRoute(
            path: '/wallet',
            pageBuilder: (context, state) {
              final extra = state.extra;
              AppointmentModel? appt;
              double? amount;
              if (extra is AppointmentModel) {
                appt = extra;
              } else if (extra is Map<String, dynamic>) {
                appt = extra['appointment'] as AppointmentModel?;
                amount = (extra['amount'] as num?)?.toDouble();
              }
              return NoTransitionPage(
                key: state.pageKey,
                child: WalletScreen(
                  appointment: appt,
                  initialAmount: amount,
                ),
              );
            },
          ),
          GoRoute(
            path: '/payment',
            pageBuilder: (context, state) {
              final extra = state.extra;
              AppointmentModel? appt;
              double? amount;
              int? method;
              String? consultationDoctorId;
              String? consultationDoctorName;
              String? consultationDepartment;
              bool isConsultation = false;
              if (extra is AppointmentModel) {
                appt = extra;
              } else if (extra is Map<String, dynamic>) {
                appt = extra['appointment'] as AppointmentModel?;
                amount = (extra['amount'] as num?)?.toDouble();
                method = extra['method'] as int?;
                consultationDoctorId = extra['consultationDoctorId'] as String?;
                consultationDoctorName = extra['consultationDoctorName'] as String?;
                consultationDepartment = extra['consultationDepartment'] as String?;
                isConsultation = (extra['isConsultation'] as bool?) ?? (consultationDoctorId != null);
              }
              return NoTransitionPage(
                key: state.pageKey,
                child: WalletScreen(
                  appointment: appt,
                  initialAmount: amount,
                  initialMethodKey: method,
                  consultationDoctorId: consultationDoctorId,
                  consultationDoctorName: consultationDoctorName,
                  consultationDepartment: consultationDepartment,
                  isConsultation: isConsultation,
                ),
              );
            },
          ),
          GoRoute(
            path: '/consultations',
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const ConsultationsScreen(),
            ),
          ),
          GoRoute(
            path: '/team',
            redirect: (context, state) {
              final role = ref.read(authProvider).user?.role ?? 'patient';
              if (role == 'admin' || role == 'system_admin') return null;
              return '/dashboard';
            },
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const TeamRolesScreen(),
            ),
          ),
          GoRoute(
            path: '/reports',
            redirect: (context, state) {
              final role = ref.read(authProvider).user?.role ?? 'patient';
              if (role == 'admin' ||
                  role == 'manager' ||
                  role == 'system_admin') {
                return null;
              }
              return '/dashboard';
            },
            pageBuilder: (context, state) => NoTransitionPage(
              key: state.pageKey,
              child: const OperationsReportScreen(),
            ),
          ),
        ],
      ),
    ],
  );
});
