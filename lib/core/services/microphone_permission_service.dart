import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:url_launcher/url_launcher.dart';

import 'web_microphone_permission_stub.dart'
    if (dart.library.js_interop) 'web_microphone_permission_web.dart'
    as web_mic;

/// The microphone permission state shown in the permission onboarding flow.
/// Browsers do not expose a reliable "not requested yet" API, so the last
/// real request result is cached locally and revalidated where the OS allows.
enum AppMicrophonePermission { granted, denied, notDetermined, unsupported }

class MicrophonePermissionService {
  MicrophonePermissionService._();

  static final MicrophonePermissionService instance =
      MicrophonePermissionService._();

  static const _statusKey = 'pulseops_microphone_permission_v1';
  static const _requestedKey = 'pulseops_microphone_permission_requested_v1';

  final stt.SpeechToText _speech = stt.SpeechToText();

  bool get _supported {
    if (kIsWeb) return true;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows;
  }

  Future<AppMicrophonePermission> status() async {
    if (!_supported) return AppMicrophonePermission.unsupported;

    final prefs = await SharedPreferences.getInstance();
    if (!kIsWeb) {
      try {
        // On Android/iOS/macOS/Windows this is a silent check and never
        // displays a permission prompt.
        if (await _speech.hasPermission) {
          await _save(AppMicrophonePermission.granted);
          return AppMicrophonePermission.granted;
        }
      } catch (_) {
        // Fall back to the cached result below.
      }
    }

    final cached = _fromString(prefs.getString(_statusKey));
    if (cached != AppMicrophonePermission.notDetermined) return cached;

    final requested = prefs.getBool(_requestedKey) ?? false;
    return requested ? AppMicrophonePermission.denied : cached;
  }

  Future<AppMicrophonePermission> request() async {
    if (!_supported) return AppMicrophonePermission.unsupported;

    // Web: call getUserMedia synchronously inside the click gesture before any
    // other await. This is what makes Chrome/Edge/Firefox show the permission
    // prompt and list the microphone under the site's permissions.
    if (kIsWeb) {
      try {
        final granted = await web_mic.requestWebMicrophonePermission();
        final result = granted
            ? AppMicrophonePermission.granted
            : AppMicrophonePermission.denied;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_requestedKey, true);
        await _save(result);
        return result;
      } catch (_) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_requestedKey, true);
        await _save(AppMicrophonePermission.denied);
        return AppMicrophonePermission.denied;
      }
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_requestedKey, true);

    try {
      // A granted OS permission is already the real result.
      if (await _speech.hasPermission) {
        await _save(AppMicrophonePermission.granted);
        return AppMicrophonePermission.granted;
      }

      final granted = await _requestNativeMicrophone();
      final result = granted
          ? AppMicrophonePermission.granted
          : AppMicrophonePermission.denied;
      await _save(result);
      return result;
    } catch (_) {
      await _save(AppMicrophonePermission.denied);
      return AppMicrophonePermission.denied;
    }
  }

  Future<bool> _requestNativeMicrophone() async {
    await _speech.initialize(
      onError: (_) {},
      onStatus: (_) {},
      debugLogging: false,
    );
    // Check the permission independently of whether a speech recognizer is
    // installed on this device. Some desktop/emulator images can have the mic
    // allowed but no recognition engine.
    if (await _speech.hasPermission) return true;

    // Windows has no per-app runtime dialog; when the OS privacy switch is
    // off, the honest action is to send the user to the real system setting.
    if (defaultTargetPlatform == TargetPlatform.windows) {
      await openSystemSettings();
    }
    return false;
  }

  /// Opens the Windows microphone privacy page. No-op on other platforms.
  Future<bool> openSystemSettings() async {
    if (defaultTargetPlatform != TargetPlatform.windows || kIsWeb) return false;
    try {
      return await launchUrl(
        Uri.parse('ms-settings:privacy-microphone'),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }

  Future<void> _save(AppMicrophonePermission value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_statusKey, value.name);
  }

  AppMicrophonePermission _fromString(String? value) {
    return switch (value) {
      'granted' => AppMicrophonePermission.granted,
      'denied' => AppMicrophonePermission.denied,
      'unsupported' => AppMicrophonePermission.unsupported,
      _ => AppMicrophonePermission.notDetermined,
    };
  }
}
