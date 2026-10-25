import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'tts_interface.dart';
import 'tts_stub.dart' if (dart.library.js_interop) 'tts_web.dart';

class AccessibilityService {
  static final TtsHelper _tts = getTtsHelper();

  static String cleanSpokenText(String raw) {
    return raw
        .replaceAll(RegExp(r'[*_#`~]'), '')
        .replaceAll(RegExp(r'\[(.*?)\]\(.*?\)'), r'$1')
        .replaceAll(RegExp(r'https?://\S+'), '')
        .replaceAll(RegExp(r'[\u{1F300}-\u{1F9FF}]', unicode: true), '')
        .trim();
  }

  static Future<void> speakText(
    String text, {
    BuildContext? context,
    bool announce = true,
    bool speak = true,
    bool showVisual = true,
  }) async {
    if (text.trim().isEmpty) return;

    // 1. Native platform screen-reader announcement (TalkBack, NVDA, Narrator, VoiceOver)
    if (announce) {
      try {
        SemanticsService.announce(text, TextDirection.rtl);
      } catch (_) {}
    }

    // 2. Real audio output. Web uses the browser speechSynthesis bridge;
    // Android/Windows use flutter_tts through the conditional import.
    if (speak) {
      try {
        final clean = cleanSpokenText(text);
        if (clean.isNotEmpty) {
          _tts.speak(clean);
        }
      } catch (_) {}
    }

    // 3. Show accessible visual toast if context is provided
    if (showVisual && context != null && context.mounted) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.volume_up, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF0F172A),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    }
  }

  static void announceTicket({
    required BuildContext context,
    required String ticketNumber,
    required String doctorName,
    required String department,
    required String hospitalName,
    required String clinicRoom,
    required String timeFormatted,
    required String remainingFormatted,
    required String statusAr,
  }) {
    final announcement =
        'تذكرة رقم $ticketNumber. '
        'موعدك مع $doctorName في تخصص $department، $hospitalName، العيادة $clinicRoom. '
        'توقيت الكشف الساعة $timeFormatted. '
        'الوقت المتبقي: $remainingFormatted. '
        'حالة الدور الحالية: $statusAr.';
    speakText(announcement, context: context);
  }
}
