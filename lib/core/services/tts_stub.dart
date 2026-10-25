import 'package:flutter_tts/flutter_tts.dart';

import 'tts_interface.dart';

class TtsPlatform implements TtsHelper {
  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  Map<String, String>? _arabicVoice;
  Map<String, String>? _englishVoice;

  Future<void> _initVoices() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final voices = await _tts.getVoices;
      if (voices is List) {
        for (final v in voices) {
          if (v is Map) {
            final name = (v['name'] ?? '').toString();
            final locale = (v['locale'] ?? '').toString();
            final combined = '$name $locale'.toLowerCase();
            if (_arabicVoice == null &&
                (combined.contains('ar') ||
                 combined.contains('hoda') ||
                 combined.contains('naayf') ||
                 combined.contains('salma') ||
                 combined.contains('arabic') ||
                 combined.contains('tarik') ||
                 combined.contains('maged'))) {
              _arabicVoice = {'name': name, 'locale': locale};
            }
            if (_englishVoice == null &&
                (combined.contains('en') ||
                 combined.contains('david') ||
                 combined.contains('zira') ||
                 combined.contains('mark'))) {
              _englishVoice = {'name': name, 'locale': locale};
            }
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _speak(String text) async {
    try {
      await _initVoices();
      final isArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(text);
      await _tts.stop();

      if (isArabic) {
        if (_arabicVoice != null) {
          try {
            await _tts.setVoice(_arabicVoice!);
          } catch (_) {}
        }
        await _tts.setLanguage('ar-EG');
      } else {
        if (_englishVoice != null) {
          try {
            await _tts.setVoice(_englishVoice!);
          } catch (_) {}
        }
        await _tts.setLanguage('en-US');
      }

      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(false);
      await _tts.speak(text);
    } catch (_) {}
  }

  @override
  void speak(String text) {
    _speak(text);
  }
}

TtsHelper getTtsHelper() => TtsPlatform();
