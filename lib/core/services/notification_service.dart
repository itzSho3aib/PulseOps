import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// The permission state exposed to the UI. `unsupported` is used on platforms
/// where the operating system does not require an explicit permission.
enum AppNotificationPermission { granted, denied, notDetermined, unsupported }

/// One service for real operating-system notifications on every supported
/// platform: Android, iOS, macOS, Windows, Linux and the web.
///
/// The service never throws into business flows. A failed notification must
/// never stop a booking, a queue call or an appointment update.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<bool>? _initializing;
  bool _initialized = false;
  int _nextId = 1000;

  bool get isInitialized => _initialized;

  Future<bool> initialize() {
    if (_initialized) return Future.value(true);
    return _initializing ??= _doInitialize();
  }

  Future<bool> _doInitialize() async {
    try {
      const initializationSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        linux: LinuxInitializationSettings(defaultActionName: 'Open PulseOps'),
        windows: WindowsInitializationSettings(
          appName: 'PulseOps',
          appUserModelId: 'PulseOps.Healthcare.ClinicalAlerts',
          guid: '1f9d9c42-4c25-4d0d-9e4b-7a1b2c3d4e5f',
        ),
        web: WebInitializationSettings(),
      );

      final initialized = await _plugin.initialize(
        settings: initializationSettings,
        onDidReceiveNotificationResponse: (response) {
          // The OS brings the app to the front. The in-app notification centre
          // remains the navigation surface, so no routing work is required here.
        },
      );
      _initialized = initialized ?? true;
    } catch (error, stackTrace) {
      _initialized = false;
      _initializing = null;
      debugPrint('PulseOps notification initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
    return _initialized;
  }

  Future<AppNotificationPermission> permissionStatus() async {
    if (kIsWeb) {
      try {
        final web = _plugin
            .resolvePlatformSpecificImplementation<
              WebFlutterLocalNotificationsPlugin
            >();
        if (web == null) return AppNotificationPermission.unsupported;
        switch (web.permissionStatus) {
          case WebNotificationPermission.granted:
            return AppNotificationPermission.granted;
          case WebNotificationPermission.denied:
            return AppNotificationPermission.denied;
          case WebNotificationPermission.defaultPermissions:
            return AppNotificationPermission.notDetermined;
        }
      } catch (_) {
        return AppNotificationPermission.unsupported;
      }
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final enabled = await android?.areNotificationsEnabled();
        if (enabled == false) {
          // Android cannot distinguish "not asked yet" from "blocked" through
          // this API. The request call will return the real result.
          return AppNotificationPermission.notDetermined;
        }
        return AppNotificationPermission.granted;
      } catch (_) {
        return AppNotificationPermission.unsupported;
      }
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      try {
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final options = await ios?.checkPermissions();
        if (options == null) return AppNotificationPermission.notDetermined;
        return options.isEnabled
            ? AppNotificationPermission.granted
            : AppNotificationPermission.denied;
      } catch (_) {
        return AppNotificationPermission.unsupported;
      }
    }

    if (defaultTargetPlatform == TargetPlatform.macOS) {
      try {
        final macos = _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >();
        final options = await macos?.checkPermissions();
        if (options == null) return AppNotificationPermission.notDetermined;
        return options.isEnabled
            ? AppNotificationPermission.granted
            : AppNotificationPermission.denied;
      } catch (_) {
        return AppNotificationPermission.unsupported;
      }
    }

    // Windows and Linux do not require a per-app notification permission.
    return AppNotificationPermission.granted;
  }

  Future<AppNotificationPermission> requestPermission() async {
    await initialize();

    if (kIsWeb) {
      try {
        final web = _plugin
            .resolvePlatformSpecificImplementation<
              WebFlutterLocalNotificationsPlugin
            >();
        if (web == null) return AppNotificationPermission.unsupported;
        if (web.permissionStatus != WebNotificationPermission.granted) {
          await web.requestNotificationsPermission();
        }
        return permissionStatus();
      } catch (_) {
        return AppNotificationPermission.unsupported;
      }
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final granted = await android?.requestNotificationsPermission();
        return granted == false
            ? AppNotificationPermission.denied
            : AppNotificationPermission.granted;
      } catch (_) {
        return AppNotificationPermission.unsupported;
      }
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      try {
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final granted = await ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted == false
            ? AppNotificationPermission.denied
            : AppNotificationPermission.granted;
      } catch (_) {
        return AppNotificationPermission.unsupported;
      }
    }

    if (defaultTargetPlatform == TargetPlatform.macOS) {
      try {
        final macos = _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >();
        final granted = await macos?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted == false
            ? AppNotificationPermission.denied
            : AppNotificationPermission.granted;
      } catch (_) {
        return AppNotificationPermission.unsupported;
      }
    }

    return AppNotificationPermission.granted;
  }

  /// Shows a real OS notification. This is intentionally best-effort: if the
  /// permission is missing or the platform rejects the notification, the
  /// in-app notification centre still keeps the event.
  Future<void> show({
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      await initialize();
      if (!_initialized) return;
      if (await permissionStatus() != AppNotificationPermission.granted) {
        return;
      }

      const androidDetails = AndroidNotificationDetails(
        'pulseops_clinical_alerts',
        'PulseOps Clinical Alerts',
        channelDescription:
            'Appointment, queue and clinical alerts from PulseOps.',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        icon: '@mipmap/ic_launcher',
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        interruptionLevel: InterruptionLevel.timeSensitive,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: darwinDetails,
        macOS: darwinDetails,
        linux: LinuxNotificationDetails(
          urgency: LinuxNotificationUrgency.critical,
        ),
        windows: WindowsNotificationDetails(),
        web: WebNotificationDetails(requireInteraction: false),
      );

      await _plugin.show(
        id: _nextId++,
        title: title,
        body: body,
        notificationDetails: notificationDetails,
        payload: payload,
      );
    } catch (error) {
      debugPrint('PulseOps OS notification was not shown: $error');
    }
  }
}
