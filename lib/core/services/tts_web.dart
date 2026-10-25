import 'dart:js_interop';
import 'tts_interface.dart';

@JS('pulseopsSpeak')
external void _pulseopsSpeak(JSString text);

class TtsPlatform implements TtsHelper {
  @override
  void speak(String text) {
    try {
      _pulseopsSpeak(text.toJS);
    } catch (_) {}
  }
}

TtsHelper getTtsHelper() => TtsPlatform();
