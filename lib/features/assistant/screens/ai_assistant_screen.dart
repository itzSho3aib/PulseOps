import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/services/accessibility_service.dart';
import '../../../core/services/accessibility_settings_provider.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../../core/widgets/dock_inset.dart';
import '../models/chat_message_model.dart';
import '../providers/assistant_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../system_admin/screens/system_admin_ai_telemetry_screen.dart';

class AiAssistantScreen extends ConsumerStatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  ConsumerState<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends ConsumerState<AiAssistantScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  final _inputFocusNode = FocusNode();
  final stt.SpeechToText _speech = stt.SpeechToText();

  bool _speechInitialized = false;
  bool _isListening = false;

  @override
  void initState() {
    super.initState();
    _inputFocusNode.addListener(() {
      if (_inputFocusNode.hasFocus) _scrollToBottom();
    });
  }

  @override
  void dispose() {
    _inputFocusNode.dispose();
    try {
      _speech.cancel();
    } catch (_) {}
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        final reduceMotion =
            MediaQuery.maybeOf(context)?.disableAnimations ?? false;
        if (reduceMotion) {
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
        } else {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      }
    });
  }

  void _showSpeechUnavailable(bool isAr, [String? detail]) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'الإدخال الصوتي غير متاح على هذا الجهاز أو لم يُسمح باستخدام الميكروفون. يمكنك الكتابة بدلًا من ذلك.'
                : 'Voice input is unavailable on this device or microphone permission was denied. You can type instead.',
          ),
          action: detail == null
              ? null
              : SnackBarAction(label: isAr ? 'حسنًا' : 'OK', onPressed: () {}),
        ),
      );
  }

  Future<void> _toggleListening(bool isAr) async {
    if (_isListening) {
      try {
        await _speech.stop();
      } catch (_) {}
      if (mounted) setState(() => _isListening = false);
      return;
    }

    if (!_speechInitialized) {
      try {
        _speechInitialized = await _speech.initialize(
          onStatus: (status) {
            if (!mounted) return;
            setState(() => _isListening = status == 'listening');
          },
          onError: (error) {
            if (!mounted) return;
            setState(() => _isListening = false);
            _showSpeechUnavailable(isAr, error.errorMsg);
          },
        );
      } catch (_) {
        _speechInitialized = false;
      }
    }

    if (!_speechInitialized) {
      _showSpeechUnavailable(isAr);
      return;
    }

    String? localeId;
    try {
      final locales = await _speech.locales();
      if (locales.isNotEmpty) {
        final prefix = isAr ? 'ar' : 'en';
        final match = locales.firstWhere(
          (locale) => locale.localeId.toLowerCase().startsWith(prefix),
          orElse: () => locales.first,
        );
        localeId = match.localeId;
      }
    } catch (_) {}

    try {
      await _speech.listen(
        onResult: (result) {
          if (!mounted) return;
          final words = result.recognizedWords;
          setState(() {
            _textController.text = words;
            _textController.selection = TextSelection.collapsed(
              offset: _textController.text.length,
            );
          });
          if (result.finalResult) _scrollToBottom();
        },
        localeId: localeId,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 4),
        partialResults: true,
        cancelOnError: true,
        listenMode: stt.ListenMode.dictation,
      );
      if (mounted) {
        setState(() => _isListening = true);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _isListening = false);
      }
      _showSpeechUnavailable(isAr, error.toString());
    }
  }

  Future<void> _sendMessage([String? presetText]) async {
    final text = presetText ?? _textController.text.trim();
    if (text.isEmpty) return;

    if (_isListening) {
      try {
        await _speech.stop();
      } catch (_) {}
      if (mounted) setState(() => _isListening = false);
    }

    if (presetText == null) {
      _textController.clear();
    }

    if (!mounted) return;

    if (text == 'عرض الموعد في مواعيدي' ||
        text == 'مواعيدي في النظام' ||
        text == 'فتح سجل المواعيد') {
      context.go('/appointments');
      return;
    }
    if (text == 'متابعة الدور الحي' ||
        text == 'عرض شاشة الدور الحي' ||
        text == 'الرئيسية') {
      context.go('/dashboard');
      return;
    }

    await ref.read(assistantProvider.notifier).sendMessage(text);
    _scrollToBottom();
    if (!mounted) return;

    final settings = ref.read(accessibilitySettingsProvider);
    if (settings.voiceReplies) {
      final messages = ref.read(assistantProvider).messages;
      if (messages.isNotEmpty && !messages.last.isUser) {
        AccessibilityService.speakText(
          messages.last.text,
          announce: false,
          showVisual: false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final state = ref.watch(assistantProvider);
    final authState = ref.watch(authProvider);
    final currentRole = authState.user?.role ?? 'patient';
    if (currentRole == 'system_admin') {
      return const SystemAdminAiTelemetryScreen();
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDesktop = context.isDesktop;
    final accessibility = ref.watch(accessibilitySettingsProvider);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    // Keep assistant role and language synchronized
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref
            .read(assistantProvider.notifier)
            .syncRoleAndLocale(currentRole, isAr);
      }
    });

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          // Header matching patient_7 mockup with 3D robot mascot
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: context.isMobile ? 16 : 24,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF000000) : Colors.white,
              border: Border(
                bottom: BorderSide(
                  color: isDark ? const Color(0xFF222222) : const Color(0xFFE2E8F0),
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              isAr
                                  ? 'اسأل مساعد PulseOps'
                                  : 'Ask PulseOps AI',
                              style: TextStyle(
                                fontSize: context.isMobile ? 20 : 24,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0B2848),
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F2FE),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'AI',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0284C7),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isAr
                            ? 'إرشادات تنظيمية لزيارتك في المستشفى'
                            : 'Operational guidance for your hospital visit',
                        style: TextStyle(
                          fontSize: context.isMobile ? 11.5 : 12.5,
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? Colors.white60
                              : const Color(0xFF5A7B9A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {
                    ref
                        .read(accessibilitySettingsProvider.notifier)
                        .setVoiceReplies(!accessibility.voiceReplies);
                  },
                  icon: Icon(
                    accessibility.voiceReplies
                        ? LucideIcons.volume2
                        : LucideIcons.volumeX,
                    size: 18,
                    color: accessibility.voiceReplies
                        ? const Color(0xFF0A84FF)
                        : null,
                  ),
                  tooltip: accessibility.voiceReplies
                      ? (isAr ? 'إيقاف النطق' : 'Stop speaking')
                      : (isAr ? 'نطق الردود' : 'Speak replies'),
                  constraints: const BoxConstraints(),
                ),
                IconButton(
                  onPressed: () =>
                      ref.read(assistantProvider.notifier).clearChat(),
                  icon: const Icon(LucideIcons.rotateCcw, size: 18),
                  tooltip: isAr ? 'بدء محادثة جديدة' : 'Reset Conversation',
                  constraints: const BoxConstraints(),
                ),
                const SizedBox(width: 4),
                Image.asset(
                  isDark
                      ? 'assets/images/ai_robot_avatar_dark.png'
                      : 'assets/images/ai_robot_avatar_light.png',
                  height: 48,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF141414) : const Color(0xFFE0F2FE),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      LucideIcons.bot,
                      color: Color(0xFF0A84FF),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Message List & Quick Suggestions matching patient_7 mockup
          Expanded(
            child: ListView(
              controller: _scrollController,
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: isDesktop ? 16 : 12,
              ),
              children: [
                // "How can I help you today?" Suggestions Card matching patient_7 mockup
                if (state.messages.length <= 1)
                  _QuickSuggestionsCard(
                    isAr: isAr,
                    isDark: isDark,
                    onSelect: (text) => _sendMessage(text),
                  ),

                for (int i = 0; i < state.messages.length; i++) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _ChatBubble(
                      message: state.messages[i],
                      isAr: isAr,
                      isBusy: state.isTyping,
                      onActionTapped: (action) => _sendMessage(action),
                      onConfirmAction: (action) => ref
                          .read(assistantProvider.notifier)
                          .confirmPendingAction(action),
                      onCancelAction: (action) => ref
                          .read(assistantProvider.notifier)
                          .cancelPendingAction(action),
                    ),
                  ),
                ],

                if (state.isTyping)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _TypingIndicatorBubble(isAr: isAr),
                  ),
              ],
            ),
          ),

          // Message Input Field matching patient_7 mockup
          Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 6,
              bottom: keyboardOpen ? 8 : (isDesktop ? 16 : dockInset(context) + 74),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _textController,
                          focusNode: _inputFocusNode,
                          onTap: _scrollToBottom,
                          onSubmitted: (_) => _sendMessage(),
                          textInputAction: TextInputAction.send,
                          minLines: 1,
                          maxLines: 4,
                          decoration: InputDecoration(
                            hintText: _isListening
                                ? (isAr
                                    ? 'جارٍ الاستماع... تكلّم الآن'
                                    : 'Listening… speak now')
                                : (isAr
                                    ? 'اكتب سؤالك هنا...'
                                    : 'Type your question...'),
                            hintStyle: TextStyle(
                              fontSize: 13.5,
                              color: isDark
                                  ? Colors.white54
                                  : const Color(0xFF94A3B8),
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isListening
                              ? const Color(0xFFEF4444).withAlpha(30)
                              : Colors.transparent,
                          border: _isListening
                              ? Border.all(color: const Color(0xFFEF4444), width: 1.5)
                              : null,
                        ),
                        child: IconButton(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            _toggleListening(isAr);
                          },
                          icon: Icon(
                            _isListening ? LucideIcons.micOff : LucideIcons.mic,
                            size: 19,
                            color: _isListening
                                ? const Color(0xFFEF4444)
                                : AppColors.teal,
                          ),
                          tooltip: isAr ? 'الإدخال الصوتي' : 'Voice input',
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(7),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0A84FF), Color(0xFF0A84FF)],
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color:
                                  const Color(0xFF0A84FF).withOpacity(0.35),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: IconButton(
                          onPressed: () => _sendMessage(),
                          icon: const Icon(
                            LucideIcons.send,
                            color: Colors.white,
                            size: 16,
                          ),
                          tooltip: AppStrings.send(isAr),
                          padding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      LucideIcons.info,
                      size: 13,
                      color: Color(0xFF64748B),
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        isAr
                            ? 'يقدم مساعد PulseOps الذكي إرشادات تنظيمية وتشغيلية ولا يقدم تشخيصاً طبياً.'
                            : 'PulseOps AI provides operational guidance and does not provide medical diagnosis.',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final ChatMessageModel message;
  final bool isAr;
  final bool isBusy;
  final void Function(String) onActionTapped;
  final void Function(PendingAssistantAction) onConfirmAction;
  final void Function(PendingAssistantAction) onCancelAction;

  const _ChatBubble({
    required this.message,
    required this.isAr,
    required this.isBusy,
    required this.onActionTapped,
    required this.onConfirmAction,
    required this.onCancelAction,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final timeStr = DateFormat('hh:mm a').format(message.timestamp);

    if (message.isUser) {
      return Align(
        alignment: isAr ? Alignment.centerLeft : Alignment.centerRight,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: Column(
            crossAxisAlignment:
                isAr ? CrossAxisAlignment.start : CrossAxisAlignment.end,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0284C7)
                      : const Color(0xFF0B2848),
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(18),
                    topRight: const Radius.circular(18),
                    bottomLeft: Radius.circular(isAr ? 4 : 18),
                    bottomRight: Radius.circular(isAr ? 18 : 4),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  message.text,
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: Colors.white,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    timeStr,
                    style: TextStyle(
                      fontSize: 10.5,
                      color:
                          isDark ? Colors.white54 : const Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    LucideIcons.check,
                    size: 13,
                    color: Color(0xFF0A84FF),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    // AI Response Bubble matching patient_7 mockup
    return Align(
      alignment: isAr ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Robot avatar (transparent PNG according to mode)
            Image.asset(
              isDark
                  ? 'assets/images/ai_robot_avatar_dark.png'
                  : 'assets/images/ai_robot_avatar_light.png',
              width: 36,
              height: 36,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFE5F1FF), Color(0xFF9CCBFF)],
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    LucideIcons.sparkles,
                    color: Color(0xFF0A84FF),
                    size: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: message.isTriageWarning
                          ? (isDark ? const Color(0xFF1F0D0D) : const Color(0xFFFEF2F2))
                          : (isDark ? const Color(0xFF0D0D0D) : Colors.white),
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(isAr ? 18 : 4),
                        topRight: Radius.circular(isAr ? 4 : 18),
                        bottomLeft: const Radius.circular(18),
                        bottomRight: const Radius.circular(18),
                      ),
                      border: Border.all(
                        color: message.isTriageWarning
                            ? const Color(0xFFEF4444)
                            : (isDark
                                ? const Color(0xFF222222)
                                : const Color(0xFFE2E8F0)),
                        width: message.isTriageWarning ? 1.5 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              Colors.black.withOpacity(isDark ? 0.3 : 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          message.text,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.55,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF0B2848),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            InkWell(
                              onTap: () {
                                AccessibilityService.speakText(
                                  message.text,
                                  context: context,
                                  announce: false,
                                  showVisual: true,
                                );
                              },
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      LucideIcons.volume2,
                                      size: 13,
                                      color: Color(0xFF0A84FF),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      isAr ? 'استمع للرد' : 'Listen',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF0A84FF),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (message.isTriageWarning) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444).withOpacity(isDark ? 0.18 : 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0xFFEF4444).withOpacity(0.4),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              LucideIcons.alertTriangle,
                              size: 18,
                              color: Color(0xFFEF4444),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAr ? 'حالة طوارئ فورية' : 'Immediate Emergency',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFEF4444),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isAr
                                      ? 'في حال كانت الأعراض شديدة أو مفاجئة، انتقل فوراً لقسم الطوارئ'
                                      : 'If symptoms are severe or sudden, proceed directly to ER',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            onPressed: () {
                              HapticFeedback.heavyImpact();
                              context.push('/emergency');
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFFEF4444),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(LucideIcons.siren, size: 14),
                            label: Text(
                              isAr ? 'فتح الطوارئ' : 'Emergency',
                              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (message.recommendedDoctors.isNotEmpty) ...[
                    _buildDoctorRecommendationsSection(
                      context,
                      message.recommendedDoctors,
                      message.recommendedDepartment,
                      isDark,
                      isAr,
                    ),
                  ] else if (message.recommendedDoctor != null) ...[
                    _buildDoctorRecommendationCard(
                      context,
                      message.recommendedDoctor!,
                      isDark,
                      isAr,
                    ),
                  ] else if (message.recommendedDepartment != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF0D0D0D) : const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.teal.withAlpha(isDark ? 80 : 120),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: AppColors.teal.withAlpha(28),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              LucideIcons.stethoscope,
                              size: 18,
                              color: AppColors.teal,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAr ? "العيادة المقترحة لحالتك" : "Recommended Clinic",
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? Colors.white60 : const Color(0xFF64748B),
                                  ),
                                ),
                                Text(
                                  message.recommendedDepartment!,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.icon(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              FocusScope.of(context).unfocus();
                              final deptEncoded = Uri.encodeComponent(message.recommendedDepartment!);
                              context.push('/book?department=$deptEncoded', extra: {
                                'department': message.recommendedDepartment,
                              });
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.teal,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(LucideIcons.calendarPlus, size: 14),
                            label: Text(
                              isAr ? 'احجز الآن' : 'Book Now',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
              if (message.pendingAction != null) ...[
                const SizedBox(height: 16),
                _PendingActionCard(
                  action: message.pendingAction!,
                  isAr: isAr,
                  isBusy: isBusy,
                  onConfirm: () => onConfirmAction(message.pendingAction!),
                  onCancel: () => onCancelAction(message.pendingAction!),
                ),
              ],
              if (message.quickActions.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: message.quickActions.map((action) {
                    return Semantics(
                      button: true,
                      label: action,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: PulseLiquidGlass(
                          level: GlassLevel.subtle,
                          borderRadius: 22,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          enableHover: true,
                          onTap: () => onActionTapped(action),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                LucideIcons.sparkles,
                                size: 13,
                                color: AppColors.electricCyan,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  action,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? AppColors.textDarkPrimary
                                        : AppColors.textLightPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  ),
);
}

  Widget _buildDoctorRecommendationsSection(
    BuildContext context,
    List<RecommendedDoctorInfo> doctors,
    String? department,
    bool isDark,
    bool isAr,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.teal.withAlpha(isDark ? 30 : 20),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: AppColors.teal.withAlpha(80),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              const Icon(
                LucideIcons.sparkles,
                size: 15,
                color: AppColors.teal,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAr
                      ? 'الأطباء المقترحون لتخصصك في أكثر من مستشفى:'
                      : 'Recommended Specialists across Hospitals for your case:',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.teal,
                  ),
                ),
              ),
            ],
          ),
        ),
        ...doctors.map(
          (doc) => _buildDoctorRecommendationCard(
            context,
            doc,
            isDark,
            isAr,
          ),
        ),
      ],
    );
  }

  Widget _buildDoctorRecommendationCard(
    BuildContext context,
    RecommendedDoctorInfo doc,
    bool isDark,
    bool isAr,
  ) {
    final hospName = isAr
        ? (doc.hospitalNameAr.isNotEmpty ? doc.hospitalNameAr : 'مستشفى الشفاء الدولي')
        : (doc.hospitalNameEn.isNotEmpty ? doc.hospitalNameEn : 'Al-Shifa International Hospital');
    final deptName = isAr ? doc.departmentAr : doc.departmentEn;
    final docName = isAr ? doc.doctorNameAr : doc.doctorNameEn;
    final title = isAr ? doc.titleAr : doc.titleEn;

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.35 : 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.teal.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(LucideIcons.stethoscope, size: 12, color: AppColors.teal),
                    const SizedBox(width: 4),
                    Text(
                      deptName,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.teal,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  doc.nextAvailableSlot,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF10B981),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE0F7F6), Color(0xFF9CCBFF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.teal.withOpacity(0.3),
                    width: 1.2,
                  ),
                ),
                child: const Center(
                  child: Icon(
                    LucideIcons.userCheck,
                    size: 24,
                    color: AppColors.teal,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      docName,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark ? Colors.white70 : const Color(0xFF64748B),
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(
                          LucideIcons.building2,
                          size: 12,
                          color: Color(0xFF0284C7),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            hospName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0284C7),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(
            height: 1,
            thickness: 0.8,
            color: isDark ? const Color(0xFF222222) : const Color(0xFFE2E8F0),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'قيمة الكشف' : 'Consultation Fee',
                    style: TextStyle(
                      fontSize: 10,
                      color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
                    ),
                  ),
                  Text(
                    isAr ? '${doc.fee.toInt()} ج.م' : 'EGP ${doc.fee.toInt()}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.teal,
                    ),
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  FocusScope.of(context).unfocus();
                  final docQuery = Uri.encodeComponent(docName);
                  final deptQuery = Uri.encodeComponent(deptName);
                  final hospQuery = Uri.encodeComponent(doc.hospitalId);
                  context.push(
                    '/book?hospitalId=$hospQuery&department=$deptQuery&doctor=$docQuery&doctorId=${doc.doctorId}',
                    extra: {
                      'hospitalId': doc.hospitalId,
                      'doctor': docName,
                      'doctorId': doc.doctorId,
                      'department': deptName,
                    },
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(LucideIcons.calendarCheck, size: 14),
                label: Text(
                  isAr ? 'احجز الموعد' : 'Book Slot',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickSuggestionsCard extends StatelessWidget {
  final bool isAr;
  final bool isDark;
  final void Function(String) onSelect;

  const _QuickSuggestionsCard({
    required this.isAr,
    required this.isDark,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final questions = [
      (
        icon: LucideIcons.calendar,
        text: isAr
            ? 'متى يجب أن أحضر لموعدي؟'
            : 'What time should I arrive for my appointment?',
      ),
      (
        icon: LucideIcons.mapPin,
        text: isAr
            ? 'أين يقع قسم عيادات القلب؟'
            : 'Where is the Cardiology department?',
      ),
      (
        icon: LucideIcons.clock,
        text: isAr
            ? 'كم يبلغ وقت الانتظار الحالي؟'
            : 'How long is the current wait?',
      ),
      (
        icon: LucideIcons.users,
        text: isAr
            ? 'ما هي حالة موعدي الآن؟'
            : 'What is my appointment status?',
      ),
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFE5F1FF), Color(0xFF9CCBFF)],
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    LucideIcons.sparkles,
                    color: Color(0xFF0A84FF),
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isAr
                      ? 'كيف يمكنني مساعدتك اليوم؟'
                      : 'How can I help you today?',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: isDark ? Colors.white : const Color(0xFF0B2848),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final q in questions) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: isDark
                    ? Colors.white.withOpacity(0.04)
                    : const Color(0xFFF0F9FF),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: () => onSelect(q.text),
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F2FE),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            q.icon,
                            size: 16,
                            color: const Color(0xFF0284C7),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            q.text,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0B2848),
                            ),
                          ),
                        ),
                        Icon(
                          isAr
                              ? LucideIcons.chevronLeft
                              : LucideIcons.chevronRight,
                          size: 16,
                          color: const Color(0xFF0A84FF),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PendingActionCard extends StatelessWidget {
  final PendingAssistantAction action;
  final bool isAr;
  final bool isBusy;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  const _PendingActionCard({
    required this.action,
    required this.isAr,
    required this.isBusy,
    required this.onConfirm,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCancel = action.isCancellation;
    final accent = isCancel ? AppColors.rose : AppColors.teal;
    final title = switch (action.action) {
      'CANCEL' =>
        isAr ? 'تأكيد إلغاء الموعد' : 'Confirm appointment cancellation',
      'CANCEL_ALL' =>
        isAr
            ? 'تأكيد إلغاء جميع المواعيد'
            : 'Confirm cancelling all appointments',
      'RESCHEDULE' =>
        isAr ? 'تأكيد تغيير الموعد' : 'Confirm appointment change',
      'BOOK' => isAr ? 'تأكيد حجز الموعد' : 'Confirm appointment booking',
      _ => isAr ? 'تأكيد الطلب' : 'Confirm request',
    };
    var dateLabel = action.date?.trim() ?? '';
    final parsedDate = DateTime.tryParse(dateLabel);
    if (parsedDate != null) {
      dateLabel = DateFormat(
        'd MMM yyyy',
        isAr ? 'ar' : 'en',
      ).format(parsedDate);
    }
    final details = <String>[
      if (action.count != null && action.count! > 0)
        isAr
            ? '${action.count} ${action.count == 1 ? "موعد" : "مواعيد"}'
            : '${action.count} appointment${action.count == 1 ? "" : "s"}',
      if (action.doctorName != null && action.doctorName!.trim().isNotEmpty)
        action.doctorName!.trim(),
      if (action.departmentName != null &&
          action.departmentName!.trim().isNotEmpty)
        action.departmentName!.trim(),
      if (action.hospitalName != null && action.hospitalName!.trim().isNotEmpty)
        action.hospitalName!.trim(),
      if (dateLabel.isNotEmpty) dateLabel,
      if (action.startTime != null && action.startTime!.trim().isNotEmpty)
        action.startTime!.trim(),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? accent.withAlpha(18) : accent.withAlpha(8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withAlpha(90)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accent.withAlpha(24),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isCancel ? LucideIcons.calendarX : LucideIcons.calendarCheck,
                  size: 18,
                  color: accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              details.join(' • '),
              style: TextStyle(
                fontSize: 11.5,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : const Color(0xFF475569),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(LucideIcons.lock, size: 12, color: AppColors.amber),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  isAr
                      ? 'لن يتم التنفيذ إلا بعد تأكيدك.'
                      : 'Nothing is executed until you confirm.',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: isDark ? Colors.white54 : const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: isBusy ? null : onConfirm,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 42),
              ),
              icon: isBusy
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(LucideIcons.check, size: 16),
              label: Text(switch (action.action) {
                'CANCEL' ||
                'CANCEL_ALL' => isAr ? 'تأكيد الإلغاء' : 'Confirm cancellation',
                'RESCHEDULE' => isAr ? 'تأكيد التعديل' : 'Confirm change',
                _ => isAr ? 'تأكيد الحجز' : 'Confirm booking',
              }),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: isBusy ? null : onCancel,
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 42)),
              child: Text(
                isAr ? 'رفض الطلب' : 'Reject request',
                style: const TextStyle(fontSize: 11.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingIndicatorBubble extends StatelessWidget {
  final bool isAr;

  const _TypingIndicatorBubble({required this.isAr});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isAr ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.darkCard
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark
                ? AppColors.darkBorder
                : AppColors.lightBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.cyanLight,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              isAr
                  ? 'المساعد الطبي يقوم بالتحليل وفرز الأعراض...'
                  : 'Analyzing symptoms & preparing triage...',
              style: const TextStyle(fontSize: 12.5, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
