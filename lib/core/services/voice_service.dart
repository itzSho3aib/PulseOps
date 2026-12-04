import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:dio/dio.dart';

import '../network/api_endpoints.dart';

/// Speaks text with the natural Gemini voice.
///
/// The Flutter app never sees the Gemini key: it posts the text to the
/// backend (`POST /tts`) and gets a WAV back. If anything fails (offline,
/// backend down, voice not configured) it stays silent; the text is still on
/// screen and announced to the screen reader.
///
/// Speed: the reply is spoken sentence by sentence. The first (short) sentence
/// is synthesised and played immediately, and the next sentence is fetched
/// while the current one is still playing. So the voice starts after one short
/// clip instead of after the whole reply has been generated and downloaded.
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
  static final Dio _dio = Dio();
  static int _request = 0;

  /// Synthesised clips, so a repeated sentence never costs a round trip.
  static final Map<String, Uint8List> _cache = {};

  /// First clip is kept short so playback starts fast; later clips are bigger
  /// (fewer round trips) since they are prefetched while audio is playing.
  static const int _firstChunk = 120;
  static const int _nextChunk = 700;

  static Future<void> speak(String text) async {
    final id = ++_request; // a newer request cancels an older one
    try {
      await _player.stop();
    } catch (_) {}

    final chunks = _split(text);
    if (chunks.isEmpty) return;

    Future<Uint8List?> fetch(int i) async {
      if (i >= chunks.length) return null;
      final key = chunks[i];
      final cached = _cache[key];
      if (cached != null) return cached;
      try {
        final res = await _dio.post<List<int>>(
          _ttsUrl.isNotEmpty ? _ttsUrl : ApiEndpoints.aiTts,
          data: {'text': key},
          options: Options(
            responseType: ResponseType.bytes,
            receiveTimeout: const Duration(seconds: 30),
            headers: _ttsToken.isEmpty ? null : {'X-TTS-Token': _ttsToken},
          ),
        );
        final bytes = res.data;
        if (bytes == null || bytes.isEmpty) return null;
        final clip = Uint8List.fromList(bytes);
        if (_cache.length >= 120) _cache.clear();
        _cache[key] = clip;
        return clip;
      } catch (_) {
        return null; // one failed sentence must not kill the whole reply
      }
    }

    var pending = fetch(0);
    for (var i = 0; i < chunks.length; i++) {
      final clip = await pending;
      if (id != _request) return; // a newer reply took over
      if (clip == null) {
        pending = fetch(i + 1);
        continue;
      }
      pending = fetch(i + 1); // prefetch while this clip plays
      try {
        final done = _player.onPlayerComplete.first;
        await _player.play(BytesSource(clip, mimeType: 'audio/wav'));
        await done.timeout(const Duration(seconds: 90));
      } catch (_) {
        return;
      }
      if (id != _request) return;
    }
  }

  /// Splits a reply into speakable clips: sentences first, then short
  /// sentences are merged up to the chunk budget so each request stays small.
  static List<String> _split(String raw) {
    final text = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) return const [];

    // Sentence enders: . ! ? ؟ and newlines (Arabic question mark included).
    final sentences = <String>[];
    final buf = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      buf.write(ch);
      final isEnd = ch == '.' || ch == '!' || ch == '?' || ch == '؟';
      if (isEnd) {
        final s = buf.toString().trim();
        if (s.isNotEmpty) sentences.add(s);
        buf.clear();
      }
    }
    final tail = buf.toString().trim();
    if (tail.isNotEmpty) sentences.add(tail);

    final chunks = <String>[];
    final current = StringBuffer();
    for (final s in sentences) {
      var sentence = s;
      // A very long sentence is cut at a comma so it is still spoken soon.
      while (sentence.length > _nextChunk) {
        var cut = sentence.lastIndexOf(RegExp(r'[،,؛;:]'),
            sentence.length > 600 ? 600 : sentence.length - 1);
        if (cut < 40) cut = _nextChunk - 1;
        chunks.add(sentence.substring(0, cut + 1).trim());
        sentence = sentence.substring(cut + 1).trim();
        if (sentence.isEmpty) break;
      }
      if (sentence.isEmpty) continue;
      final budget = chunks.isEmpty ? _firstChunk : _nextChunk;
      if (current.isEmpty) {
        current.write(sentence);
      } else if (current.length + 1 + sentence.length <= budget) {
        current.write(' ');
        current.write(sentence);
      } else {
        chunks.add(current.toString());
        current.clear();
        current.write(sentence);
      }
      if (chunks.isEmpty && current.length >= budget) {
        chunks.add(current.toString());
        current.clear();
      }
    }
    if (current.isNotEmpty) chunks.add(current.toString());
    return chunks;
  }
}
