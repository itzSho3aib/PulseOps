import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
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

  /// The phone's own voice. Used when the Gemini voice cannot answer: its free
  /// quota is used up, the backend is down, or the phone is offline. Replies
  /// are still heard, in a plainer voice. The Gemini voice is tried again after
  /// [geminiRetry], so a new day (or a working connection) brings it back.
  static FlutterTts? _deviceVoice;
  static bool _deviceConfigured = false;
  static DateTime? _geminiPausedUntil;

  /// How long the Gemini voice is skipped after it fails. A test sets it short
  /// to exercise the retry; the app always uses ten minutes.
  @visibleForTesting
  static Duration geminiRetry = const Duration(minutes: 10);

  /// Test seam: when set, replaces the network call to the voice service so a
  /// test can simulate a quota or network failure without a phone. Never set
  /// in the app, where it stays null.
  @visibleForTesting
  static Future<Uint8List?> Function(String text)? debugFetch;

  /// First clip is kept short so playback starts fast; later clips are bigger
  /// (fewer round trips) since they are prefetched while audio is playing.
  static const int _firstChunk = 120;
  static const int _nextChunk = 700;

  static Future<void> speak(String text) async {
    final id = ++_request; // a newer request cancels an older one
    try {
      await _player.stop();
      await _deviceVoice?.stop();
    } catch (_) {}

    final chunks = _split(text);
    if (chunks.isEmpty) return;

    // The Gemini quota is known to be used up: speak on the device right away.
    if (_geminiPaused) {
      await _speakOnDevice(chunks.join(' '), id);
      return;
    }

    Future<Uint8List?> fetch(int i) async {
      if (i >= chunks.length) return null;
      final key = chunks[i];
      final cached = _cache[key];
      if (cached != null) return cached;
      try {
        final seam = debugFetch;
        final clip = seam != null ? await seam(key) : await _download(key);
        if (clip == null || clip.isEmpty) {
          // An empty answer is a failure too: fall back for a while.
          _pauseGemini();
          return null;
        }
        if (_cache.length >= 120) _cache.clear();
        _cache[key] = clip;
        return clip;
      } catch (_) {
        // Gemini could not answer: fall back to the device voice for a while.
        _pauseGemini();
        return null;
      }
    }

    var pending = fetch(0);
    for (var i = 0; i < chunks.length; i++) {
      final clip = await pending;
      if (id != _request) return; // a newer reply took over
      if (clip == null) {
        // No Gemini audio for this sentence: finish the reply on the device.
        await _speakOnDevice(chunks.sublist(i).join(' '), id);
        return;
      }
      pending = fetch(i + 1); // prefetch while this clip plays
      try {
        final done = _player.onPlayerComplete.first;
        await _player.play(BytesSource(clip, mimeType: 'audio/wav'));
        await done.timeout(const Duration(seconds: 90));
      } catch (_) {
        // Playback failed: keep the reply audible with the device voice.
        await _speakOnDevice(chunks.sublist(i).join(' '), id);
        return;
      }
      if (id != _request) return;
    }
  }

  /// One request to the voice service. Throws when it cannot answer.
  static Future<Uint8List?> _download(String text) async {
    final res = await _dio.post<List<int>>(
      _ttsUrl.isNotEmpty ? _ttsUrl : ApiEndpoints.aiTts,
      data: {'text': text},
      options: Options(
        responseType: ResponseType.bytes,
        receiveTimeout: const Duration(seconds: 30),
        headers: _ttsToken.isEmpty ? null : {'X-TTS-Token': _ttsToken},
      ),
    );
    final bytes = res.data;
    if (bytes == null || bytes.isEmpty) return null;
    return Uint8List.fromList(bytes);
  }

  static bool get _geminiPaused {
    final until = _geminiPausedUntil;
    return until != null && DateTime.now().isBefore(until);
  }

  static void _pauseGemini() {
    _geminiPausedUntil = DateTime.now().add(geminiRetry);
  }

  /// True while the Gemini voice is being skipped.
  @visibleForTesting
  static bool get geminiPausedForTest => _geminiPaused;

  /// Clears the cooldown and the clip cache between tests.
  @visibleForTesting
  static void resetVoiceStateForTest() {
    _geminiPausedUntil = null;
    _cache.clear();
    geminiRetry = const Duration(minutes: 10);
  }

  /// Speaks with the phone's own TTS engine, in the reply's language. Stays
  /// silent (never throws) when the phone has no usable voice installed.
  static Future<void> _speakOnDevice(String text, int id) async {
    final clean = text.trim();
    if (clean.isEmpty || id != _request) return;
    try {
      final tts = _deviceVoice ??= FlutterTts();
      await tts.stop();
      if (!_deviceConfigured) {
        _deviceConfigured = true;
        try {
          await tts.setSpeechRate(0.5);
        } catch (_) {}
        try {
          await tts.setPitch(1.0);
        } catch (_) {}
        try {
          await tts.setVolume(1.0);
        } catch (_) {}
      }
      final lang = _isArabic(clean) ? 'ar-EG' : 'en-US';
      try {
        if (await tts.isLanguageAvailable(lang) == true) {
          await tts.setLanguage(lang);
        }
      } catch (_) {}
      await tts.speak(clean);
    } catch (_) {
      // No device voice on this phone: the reply stays on screen.
    }
  }

  static bool _isArabic(String text) =>
      RegExp(r'[\u0600-\u06FF]').hasMatch(text);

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
