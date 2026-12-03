import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/utils/currency.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/engagement_models.dart';
import '../providers/engagement_providers.dart';

/// Paid doctor consultation chat.
///
/// The route is intentionally outside the app shell so the message composer is
/// never covered by the floating mobile dock. On wide screens the conversation
/// is centred at a readable width instead of stretching across the window.
class ConsultationChatScreen extends ConsumerStatefulWidget {
  final String sessionId;

  const ConsultationChatScreen({super.key, required this.sessionId});

  @override
  ConsumerState<ConsultationChatScreen> createState() =>
      _ConsultationChatScreenState();
}

class _ConsultationChatScreenState extends ConsumerState<ConsultationChatScreen>
    with WidgetsBindingObserver {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<ConsultationMessage> _extras = [];
  Timer? _timer;
  bool _sending = false;
  bool _ending = false;
  int _lastMessageCount = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // The socket carries notifications, not chat payloads, so poll the session
    // while this screen is open. Five seconds keeps replies feeling live
    // without hammering the API.
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      final current = ref
          .read(consultationProvider(widget.sessionId))
          .valueOrNull;
      if (current != null && !current.isActive) return;
      ref.invalidate(consultationProvider(widget.sessionId));
    });
    _scrollToBottom(animate: false);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back from the background should immediately show any doctor reply
    // that arrived while the app was suspended.
    if (state == AppLifecycleState.resumed && mounted) {
      ref.invalidate(consultationProvider(widget.sessionId));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _controller.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final message = await ref
          .read(engagementApiProvider)
          .sendMessage(widget.sessionId, body);
      if (!mounted) return;
      setState(() {
        _extras.add(message);
        _controller.clear();
        _sending = false;
      });
      ref.invalidate(consultationProvider(widget.sessionId));
      ref.invalidate(consultationsProvider);
      _scrollToBottom();
    } on EngagementException catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ref.read(isArabicProvider)
                ? 'تعذر إرسال الرسالة.'
                : 'Unable to send the message.',
          ),
        ),
      );
    }
  }

  void _scrollToBottom({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final target = _scroll.position.maxScrollExtent;
      if (!animate) {
        _scroll.jumpTo(target);
        return;
      }
      _scroll.animateTo(
        target + 120,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _end() async {
    if (_ending) return;
    final isAr = ref.read(isArabicProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'إنهاء الاستشارة' : 'End consultation'),
        content: Text(
          isAr
              ? 'هل تريد إنهاء الكشف؟ ستبقى الرسائل محفوظة، لكن لن تتمكن من إرسال رسائل جديدة بعد ذلك.'
              : 'End this consultation? The messages stay saved, but no new messages can be sent.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isAr ? 'إنهاء الكشف' : 'End consultation'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _ending = true);
    try {
      await ref.read(engagementApiProvider).endConsultation(widget.sessionId);
      ref.invalidate(consultationProvider(widget.sessionId));
      ref.invalidate(consultationsProvider);
      if (!mounted) return;
      setState(() => _ending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAr ? 'تم إنهاء الكشف بنجاح.' : 'Consultation ended.'),
          backgroundColor: AppColors.emerald,
        ),
      );
    } on EngagementException catch (error) {
      if (!mounted) return;
      setState(() => _ending = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _ending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تعذر إنهاء الاستشارة. حاول مرة أخرى.'
                : 'Unable to end the consultation. Please try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary;
    final muted = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;
    final auth = ref.watch(authProvider);
    final currentUserId = auth.user?.id;
    final sessionAsync = ref.watch(consultationProvider(widget.sessionId));
    final isDoctor = sessionAsync.maybeWhen(
      data: (session) {
        if (session.doctorUserId != null && currentUserId != null) {
          return session.doctorUserId == currentUserId;
        }
        if (session.patientUserId != null && currentUserId != null) {
          return session.patientUserId != currentUserId;
        }
        return auth.user?.role == 'doctor';
      },
      orElse: () => auth.user?.role == 'doctor',
    );

    return Scaffold(
      backgroundColor: isDark ? AppColors.midnight : const Color(0xFFF4F8FB),
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 4,
        title: sessionAsync.maybeWhen(
          data: (session) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isDoctor ? session.patientName : session.doctorName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: text,
                  ),
                ),
                Text(
                  session.isActive
                      ? (isDoctor
                            ? (isAr ? 'استشارة مدفوعة • جارية' : 'Paid chat • Live')
                            : (isAr ? 'استشارة جارية' : 'Live consultation'))
                      : (isAr ? 'استشارة منتهية' : 'Consultation ended'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10, color: muted),
                ),
              ],
            );
          },
          orElse: () => Text(isAr ? 'الاستشارة' : 'Consultation'),
        ),
        actions: [
          sessionAsync.maybeWhen(
            data: (session) => session.isActive
                ? Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: TextButton.icon(
                      onPressed: _ending ? null : _end,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.error,
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: _ending
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.error,
                              ),
                            )
                          : const Icon(LucideIcons.logOut, size: 15),
                      label: Text(
                        isDoctor
                            ? (isAr ? 'إنهاء' : 'End')
                            : (isAr ? 'إنهاء الكشف' : 'End visit'),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: sessionAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  error is EngagementException
                      ? error.message
                      : (isAr
                            ? 'تعذر تحميل المحادثة.'
                            : 'Unable to load the conversation.'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.error),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () =>
                      ref.invalidate(consultationProvider(widget.sessionId)),
                  child: Text(isAr ? 'إعادة المحاولة' : 'Try again'),
                ),
              ],
            ),
          ),
        ),
        data: (session) {
          final remote = session.messages;
          final extras = _extras.where(
            (extra) => !remote.any((item) => item.id == extra.id),
          );
          final messages = [...remote, ...extras]
            ..sort(
              (a, b) => (a.createdAt ?? DateTime.now()).compareTo(
                b.createdAt ?? DateTime.now(),
              ),
            );

          if (messages.length != _lastMessageCount) {
            _lastMessageCount = messages.length;
            _scrollToBottom(animate: _lastMessageCount > 1);
          }

          final isNarrow = MediaQuery.sizeOf(context).width < 600;

          return SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 940),
                child: Column(
                  children: [
                    _PaymentStrip(
                      session: session,
                      isAr: isAr,
                      muted: muted,
                    ),
                    Expanded(
                      child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (Rect rect) => LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: const [Colors.transparent, Colors.white, Colors.white],
                        stops: const [0.0, 0.05, 1.0],
                      ).createShader(rect),
                      child: messages.isEmpty
                          ? _EmptyConversation(isAr: isAr, text: text, muted: muted)
                          : ListView.builder(
                              controller: _scroll,
                              padding: EdgeInsets.fromLTRB(
                                isNarrow ? 12 : 22,
                                16,
                                isNarrow ? 12 : 22,
                                20,
                              ),
                              itemCount: messages.length,
                              itemBuilder: (context, index) {
                                final message = messages[index];
                                final mine = message.senderId == auth.user?.id;
                                return _MessageBubble(
                                  message: message,
                                  mine: mine,
                                  isAr: isAr,
                                  isDark: isDark,
                                );
                              },
                            ),
                      ),
                    ),
                    if (session.isActive)
                      _Composer(
                        controller: _controller,
                        isAr: isAr,
                        isDark: isDark,
                        sending: _sending,
                        onSend: _send,
                      )
                    else
                      _EndedStrip(isAr: isAr, muted: muted),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PaymentStrip extends StatelessWidget {
  final ConsultationSession session;
  final bool isAr;
  final Color muted;

  const _PaymentStrip({
    required this.session,
    required this.isAr,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkSurface
            : Colors.white,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white12
                : const Color(0xFFE2E8F0),
          ),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            LucideIcons.shieldCheck,
            size: 14,
            color: AppColors.aqua,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              isAr
                  ? 'تم دفع ${session.fee.toStringAsFixed(0)} ${currencyLabel(session.currency, isAr)} قبل بدء الاستشارة'
                  : '${session.fee.toStringAsFixed(0)} ${currencyLabel(session.currency, isAr)} paid before the consultation',
              style: TextStyle(
                fontSize: 10.5,
                color: muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            session.isActive
                ? (isAr ? 'متاحة للرد' : 'Open')
                : (isAr ? 'منتهية' : 'Ended'),
            style: TextStyle(
              fontSize: 10,
              color: session.isActive ? AppColors.emerald : AppColors.error,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyConversation extends StatelessWidget {
  final bool isAr;
  final Color text;
  final Color muted;

  const _EmptyConversation({
    required this.isAr,
    required this.text,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              LucideIcons.messageCircle,
              size: 42,
              color: AppColors.aqua,
            ),
            const SizedBox(height: 10),
            Text(
              isAr ? 'ابدأ المحادثة مع الطبيب' : 'Start the conversation',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isAr
                  ? 'اشرح أعراضك أو اسأل عن نتائجك. الطبيب سيرد هنا، ويمكنك الرجوع لهذه المحادثة في أي وقت.'
                  : 'Describe your symptoms or ask about results. The doctor replies here, and you can resume this conversation any time.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, height: 1.5, color: muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final bool isAr;
  final bool isDark;
  final bool sending;
  final VoidCallback onSend;

  const _Composer({
    required this.controller,
    required this.isAr,
    required this.isDark,
    required this.sending,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? Colors.white12 : const Color(0xFFE4EDF4),
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: isAr ? 'اكتب رسالتك…' : 'Write a message…',
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: isDark
                    ? Colors.white.withOpacity(0.06)
                    : const Color(0xFFF4F8FB),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 46,
            height: 46,
            child: FilledButton(
              onPressed: sending ? null : onSend,
              style: FilledButton.styleFrom(
                padding: EdgeInsets.zero,
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: sending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(LucideIcons.send, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}

class _EndedStrip extends StatelessWidget {
  final bool isAr;
  final Color muted;

  const _EndedStrip({required this.isAr, required this.muted});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 13, 18, 13),
      color: AppColors.error.withOpacity(0.06),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(LucideIcons.lock, size: 14, color: AppColors.error),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              isAr
                  ? 'انتهت هذه الاستشارة. سجل المحادثة محفوظ للرجوع إليه.'
                  : 'This consultation ended. The conversation history stays available.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ConsultationMessage message;
  final bool mine;
  final bool isAr;
  final bool isDark;

  const _MessageBubble({
    required this.message,
    required this.mine,
    required this.isAr,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final time = message.createdAt == null
        ? ''
        : DateFormat('hh:mm a', isAr ? 'ar' : 'en').format(message.createdAt!);
    final maxWidth = MediaQuery.sizeOf(context).width < 600
        ? MediaQuery.sizeOf(context).width * 0.78
        : 420.0;
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        constraints: BoxConstraints(maxWidth: maxWidth),
        decoration: BoxDecoration(
          color: mine
              ? AppColors.navy
              : (isDark ? Colors.white.withOpacity(0.07) : Colors.white),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(15),
            topRight: const Radius.circular(15),
            bottomLeft: Radius.circular(mine ? 4 : 15),
            bottomRight: Radius.circular(mine ? 15 : 4),
          ),
          border: mine
              ? null
              : Border.all(
                  color: isDark
                      ? Colors.white.withOpacity(0.08)
                      : const Color(0xFFE4EDF4),
                ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.body,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: mine
                    ? Colors.white
                    : (isDark
                          ? AppColors.textDarkPrimary
                          : AppColors.textLightPrimary),
              ),
            ),
            if (time.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  time,
                  style: TextStyle(
                    fontSize: 8.5,
                    color: mine
                        ? Colors.white.withOpacity(0.6)
                        : (isDark
                              ? AppColors.textDarkSecondary
                              : AppColors.textLightSecondary),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
