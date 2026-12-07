import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulseops_flutter/core/services/voice_service.dart';

/// The assistant speaks with the Gemini voice. When that voice cannot answer
/// (free quota used up, voice service down, phone offline) the reply must be
/// heard on the phone's own voice instead of going silent, and the Gemini voice
/// must be tried again after the cooldown.
///
/// These tests stand in for the phone: the device voice is a mocked platform
/// channel, and the voice service is driven through the test seam.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const ttsChannel = MethodChannel('flutter_tts');
  final spoken = <String>[];
  var fetchCalls = 0;

  setUp(() {
    VoiceService.resetVoiceStateForTest();
    spoken.clear();
    fetchCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ttsChannel, (call) async {
      if (call.method == 'speak') spoken.add(call.arguments.toString());
      if (call.method == 'isLanguageAvailable') return true;
      if (call.method == 'getLanguages') return <String>['ar-EG', 'en-US'];
      return 1;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ttsChannel, null);
    VoiceService.debugFetch = null;
  });

  test('a failed Gemini request is spoken on the device voice, not silence',
      () async {
    VoiceService.debugFetch = (text) async {
      fetchCalls++;
      return null; // a used-up quota answers with no audio
    };

    await VoiceService.speak('أهلاً بك، كيف أساعدك؟');

    expect(fetchCalls, 1, reason: 'one attempt at the Gemini voice');
    expect(spoken, isNotEmpty, reason: 'the reply is still spoken');
    expect(spoken.join(' '), contains('كيف أساعدك'));
    expect(VoiceService.geminiPausedForTest, isTrue);
  });

  test('during the cooldown the next reply skips Gemini and uses the device',
      () async {
    VoiceService.debugFetch = (text) async {
      fetchCalls++;
      return null;
    };
    await VoiceService.speak('رسالة أولى.');
    final afterFirst = fetchCalls;
    spoken.clear();

    await VoiceService.speak('رسالة تانية.');

    expect(fetchCalls, afterFirst,
        reason: 'no Gemini request while the cooldown runs');
    expect(spoken.join(' '), contains('رسالة تانية'));
  });

  test('the Gemini voice is tried again once the cooldown has passed',
      () async {
    VoiceService.geminiRetry = const Duration(milliseconds: 200);
    VoiceService.debugFetch = (text) async {
      fetchCalls++;
      return null;
    };
    await VoiceService.speak('رسالة أولى.');
    expect(VoiceService.geminiPausedForTest, isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(VoiceService.geminiPausedForTest, isFalse,
        reason: 'the cooldown expired');

    final before = fetchCalls;
    await VoiceService.speak('رسالة تالتة.');
    expect(fetchCalls, greaterThan(before),
        reason: 'the Gemini voice is attempted again');
  });

  test('a working Gemini reply does not start the cooldown', () async {
    VoiceService.debugFetch = (text) async {
      fetchCalls++;
      return Uint8List.fromList(<int>[82, 73, 70, 70, 0, 0, 0, 0]);
    };

    await VoiceService.speak('رسالة ناجحة.');

    expect(fetchCalls, greaterThan(0));
    expect(VoiceService.geminiPausedForTest, isFalse,
        reason: 'a successful reply must not skip the Gemini voice');
  });

  test('a real HTTP failure also falls back to the device voice', () async {
    // flutter_test answers every HTTP request with 400, the same failure the
    // app sees when the voice service is down or its quota is gone.
    await VoiceService.speak('اختبار الشبكة.');

    expect(VoiceService.geminiPausedForTest, isTrue);
    expect(spoken.join(' '), contains('اختبار الشبكة'));
  });
}
