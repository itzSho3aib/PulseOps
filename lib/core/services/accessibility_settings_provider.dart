import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User-controlled accessibility preferences.
///
/// These are intentionally independent from the OS settings: the app always
/// combines them with the platform text scale, reduced-motion flag and screen
/// reader so a patient can make the UI easier to use without changing the whole
/// device.
class AccessibilitySettings {
  final double textScale;
  final bool reduceMotion;
  final bool screenReaderAnnouncements;
  final bool voiceReplies;

  const AccessibilitySettings({
    this.textScale = 1.0,
    this.reduceMotion = false,
    this.screenReaderAnnouncements = true,
    this.voiceReplies = false,
  });

  AccessibilitySettings copyWith({
    double? textScale,
    bool? reduceMotion,
    bool? screenReaderAnnouncements,
    bool? voiceReplies,
  }) {
    return AccessibilitySettings(
      textScale: textScale ?? this.textScale,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      screenReaderAnnouncements:
          screenReaderAnnouncements ?? this.screenReaderAnnouncements,
      voiceReplies: voiceReplies ?? this.voiceReplies,
    );
  }
}

class AccessibilitySettingsNotifier
    extends StateNotifier<AccessibilitySettings> {
  AccessibilitySettingsNotifier() : super(const AccessibilitySettings()) {
    _load();
  }

  static const _kTextScale = 'pulseops_a11y_text_scale';
  static const _kReduceMotion = 'pulseops_a11y_reduce_motion';
  static const _kAnnouncements = 'pulseops_a11y_announcements';
  static const _kVoiceReplies = 'pulseops_a11y_voice_replies';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final scale = prefs.getDouble(_kTextScale);
      final reduceMotion = prefs.getBool(_kReduceMotion);
      final announcements = prefs.getBool(_kAnnouncements);
      final voiceReplies = prefs.getBool(_kVoiceReplies);
      if (scale == null &&
          reduceMotion == null &&
          announcements == null &&
          voiceReplies == null) {
        return;
      }
      state = state.copyWith(
        textScale: (scale ?? state.textScale).clamp(1.0, 1.3),
        reduceMotion: reduceMotion ?? state.reduceMotion,
        screenReaderAnnouncements:
            announcements ?? state.screenReaderAnnouncements,
        voiceReplies: voiceReplies ?? state.voiceReplies,
      );
    } catch (_) {}
  }

  Future<void> setTextScale(double value) async {
    final next = value.clamp(1.0, 1.3);
    state = state.copyWith(textScale: next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kTextScale, next);
    } catch (_) {}
  }

  Future<void> setReduceMotion(bool value) async {
    state = state.copyWith(reduceMotion: value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kReduceMotion, value);
    } catch (_) {}
  }

  Future<void> setScreenReaderAnnouncements(bool value) async {
    state = state.copyWith(screenReaderAnnouncements: value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kAnnouncements, value);
    } catch (_) {}
  }

  Future<void> setVoiceReplies(bool value) async {
    state = state.copyWith(voiceReplies: value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kVoiceReplies, value);
    } catch (_) {}
  }
}

final accessibilitySettingsProvider =
    StateNotifierProvider<AccessibilitySettingsNotifier, AccessibilitySettings>(
      (ref) => AccessibilitySettingsNotifier(),
    );
