import 'package:flutter/foundation.dart';

class ApiEndpoints {
  /// Saved backend address for native builds. Web always prefers the origin
  /// that served the app so a public deployment works without configuration.
  static const String serverUrlPreferenceKey = 'pulseops_server_url';

  static const String _configuredBaseUrl = String.fromEnvironment(
    'PULSEOPS_API_BASE_URL',
  );
  static String? _serverOverride;

  static String? get serverOverride => _serverOverride;

  /// Resolves the correct base URL automatically based on the running platform:
  /// - Web: the origin that served the app (or localhost:8001 in development)
  /// - Android Emulator without a release override: http://10.0.2.2:8001/api/v1
  /// - Windows / macOS / Linux without a release override: localhost:8001
  /// - A saved server address from Settings always wins
  /// - Build-time override via --dart-define=PULSEOPS_API_BASE_URL=...
  static String get baseUrl {
    if (kIsWeb) {
      final base = Uri.base;
      if (base.host.isNotEmpty && base.scheme.startsWith('http')) {
        final isLocalHost =
            base.host == 'localhost' || base.host == '127.0.0.1';
        // When hosted on Firebase Hosting without a co-located backend, route to the live API
        if (base.host.contains('web.app') || base.host.contains('firebaseapp.com')) {
          final configured = _configuredBaseUrl.trim();
          if (configured.isNotEmpty) return normalizeServerUrl(configured);
          final saved = _serverOverride?.trim();
          if (saved != null && saved.isNotEmpty) return normalizeServerUrl(saved);
          return 'https://cylinder-pants-plugins-burton.trycloudflare.com/api/v1';
        }
        if (!isLocalHost || (base.hasPort && base.port == 8001)) {
          return '${base.origin}/api/v1';
        }
      }
    }

    final saved = _serverOverride?.trim();
    if (saved != null && saved.isNotEmpty) {
      final normalized = normalizeServerUrl(saved);
      if (normalized.isNotEmpty) return normalized;
    }

    final configured = _configuredBaseUrl.trim();
    if (configured.isNotEmpty) {
      final normalized = normalizeServerUrl(configured);
      if (normalized.isNotEmpty) return normalized;
    }

    if (kIsWeb) {
      return 'http://localhost:8001/api/v1';
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      if (kDebugMode) {
        return 'http://10.0.2.2:8001/api/v1';
      }
      return 'https://cylinder-pants-plugins-burton.trycloudflare.com/api/v1';
    }
    return 'http://127.0.0.1:8001/api/v1';
  }

  /// Accepts `https://host`, `https://host/api/v1` or a bare host and returns
  /// a canonical API base URL. Returns an empty string for invalid input.
  static String normalizeServerUrl(String raw) {
    var value = raw.trim();
    if (value.isEmpty) return '';

    if (!value.startsWith('http://') && !value.startsWith('https://')) {
      final firstSegment = value.split('/').first;
      final isLocal =
          firstSegment == 'localhost' ||
          firstSegment.startsWith('localhost:') ||
          RegExp(r'^\d{1,3}(\.\d{1,3}){3}(:\d+)?$').hasMatch(firstSegment);
      value = '${isLocal ? 'http' : 'https'}://$value';
    }

    value = value.replaceFirst(RegExp(r'/+$'), '');
    final parsed = Uri.tryParse(value);
    if (parsed == null || parsed.host.isEmpty) return '';

    var path = parsed.path.replaceFirst(RegExp(r'/+$'), '');
    if (path.endsWith('/api/v1')) {
      // Already canonical.
    } else if (path.endsWith('/api')) {
      path = '$path/v1';
    } else {
      path = '$path/api/v1';
    }

    return parsed.replace(path: path, query: null, fragment: null).toString();
  }

  /// Persists an in-memory override. Pass null/empty to fall back to the
  /// build-time default for this platform.
  static String? setServerOverride(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      _serverOverride = null;
      return null;
    }
    final normalized = normalizeServerUrl(raw);
    _serverOverride = normalized.isEmpty ? null : normalized;
    return _serverOverride;
  }

  // Auth Endpoints
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String verifyEmail = '/auth/email/verify';
  static const String resendEmail = '/auth/email/resend';
  static const String verifyPhone = '/auth/phone/verify';
  static const String resendPhone = '/auth/phone/resend';
  static const String forgotPassword = '/auth/password/forgot';
  static const String resetPassword = '/auth/password/reset';
  static const String me = '/auth/me';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String switchHospital = '/auth/switch-hospital';

  // Wallet & engagement
  static const String wallet = '/wallet';
  static const String walletTopUp = '/wallet/topup';
  static const String consultations = '/consultations';
  static const String vitals = '/vitals';
  static const String ratings = '/ratings';
  static const String myRatings = '/ratings/mine';
  static String appointmentPayment(String id) => '/appointments/$id/payment';
  static String appointmentOnlinePayment(String id) =>
      '/appointments/$id/payment/online';
  static String appointmentCollectPayment(String id) =>
      '/appointments/$id/payment/collect';
  static String appointmentRefund(String id) => '/appointments/$id/refund';
  static const String paymentConfig = '/payments/config';
  static const String stripeVerify = '/payments/stripe/verify';
  static String appointmentVitals(String id) => '/appointments/$id/vitals';
  static String appointmentJourney(String id) => '/appointments/$id/journey';
  static String consultation(String id) => '/consultations/$id';
  static String consultationMessages(String id) => '/consultations/$id/messages';
  static String consultationEnd(String id) => '/consultations/$id/end';
  static const String doctorProfile = '/doctors/me/profile';
  static const String doctorAffiliations = '/doctors/me/affiliations';

  // Team roles & reports (admin)
  static const String team = '/team';
  static const String teamCandidates = '/team/candidates';
  static const String teamRoles = '/team/roles';
  static const String teamSystemAdmins = '/team/system-admins';
  static const String teamReceptionists = '/team/receptionists';
  static const String operationsReport = '/reports/operations';
  static const String operationsReportCsv = '/reports/operations.csv';

  // Appointments
  static const String appointments = '/appointments';
  static const String myAppointments = '/appointments?mine=true&page_size=100';
  static const String hospitals = '/hospitals';
  static const String departments = '/departments';
  static const String doctors = '/doctors';
  static const String patients = '/patients';

  // Queue
  static const String queues = '/queues';
  static const String queueEntries = '/queue-entries';
  static const String myQueue = '/queues/mine';
  static const String callNext = '/queues/call-next';
  static const String walkIn = '/queues/walk-in';

  // Real operational analytics
  static const String analyticsOverview = '/analytics/overview';
  static const String analyticsWaitingTime = '/analytics/waiting-time';
  static const String analyticsBottlenecks = '/analytics/bottlenecks';
  static const String analyticsUtilization = '/analytics/utilization';
  static const String analyticsHospitalLoad = '/analytics/hospital-load';

  // Patient identity / QR arrival pass (the backend value is QR-encoded)
  static const String myBarcode = '/patients/me/barcode';
  static const String barcodeLookup = '/patients/barcode/lookup';
  static const String barcodeCheckIn = '/patients/barcode/check-in';

  // AI Assistant
  static const String aiConversations = '/ai/conversations';
  static const String aiChat = '/ai/chat';
  static String aiActionConfirm(String actionId) =>
      '/ai/actions/$actionId/confirm';
  static String aiActionCancel(String actionId) =>
      '/ai/actions/$actionId/cancel';

  // System & Updates
  static const String version = '/version';
  static const String health = '/health';
  static const String systemHealth = '/admin/health';
  static const String auditLogs = '/audit/logs';
  static const String aiAuditLogs = '/audit/ai';

  // Notifications
  static const String notifications = '/notifications';
  static const String notificationsReadAll = '/notifications/read-all';
  static String notificationRead(String id) => '/notifications/$id/read';

  /// Authenticated realtime channel. The backend expects a JWT in `token`.
  static String websocketUrl(String token) {
    final base = Uri.parse(baseUrl);
    final scheme = base.scheme == 'https' ? 'wss' : 'ws';
    return base
        .replace(
          scheme: scheme,
          path: '${base.path}/ws',
          queryParameters: {'token': token},
        )
        .toString();
  }
}
