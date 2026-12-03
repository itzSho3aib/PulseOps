import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:dio/dio.dart';

import '../network/api_client.dart';
import '../network/api_endpoints.dart';

/// Speaks text with the natural Gemini voice.
///
/// The Flutter app never sees the Gemini key: it posts the text to the
/// backend (`POST /ai/tts`), gets a WAV back and plays it. If anything fails
/// (offline, backend down, voice not configured) it stays silent; the text
/// is still on screen and announced to the screen reader.
class VoiceService {
  VoiceService._();

  /// Small public voice service (tts_service/). When empty, the app falls back
  /// to the main backend's /ai/tts. The token is optional (see tts_service).
  static const String _ttsUrl = String.fromEnvironment(
    'PULSEOPS_TTS_URL',
    defaultValue: 'https://pulse-ops-eosin.vercel.app/tts',
  );
  static const String _ttsToken = String.fromEnvironment('PULSEOPS_TTS_TOKEN');
  static final AudioPlayer _player = AudioPlayer();
  static int _request = 0;

  static Future<void> speak(String text) async {
    final id = ++_request; // a newer request cancels an older one
    try {
      await _player.stop();
      final body = {'text': text.length > 1500 ? text.substring(0, 1500) : text};
      final options = Options(
        responseType: ResponseType.bytes,
        receiveTimeout: const Duration(seconds: 60),
        headers: _ttsToken.isEmpty ? null : {'X-TTS-Token': _ttsToken},
      );
      final res = _ttsUrl.isNotEmpty
          ? await Dio().post<List<int>>(_ttsUrl, data: body, options: options)
          : await ApiClient().dio.post<List<int>>(ApiEndpoints.aiTts, data: body, options: options);
      final bytes = res.data;
      if (id != _request || bytes == null || bytes.isEmpty) return;
      await _player.play(BytesSource(Uint8List.fromList(bytes), mimeType: 'audio/wav'));
    } catch (_) {
      // Offline or voice unavailable: fall back to silence (text + screen reader).
    }
  }
}
