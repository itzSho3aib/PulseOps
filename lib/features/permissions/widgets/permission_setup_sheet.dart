import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/microphone_permission_service.dart';
import '../../../core/services/notification_service.dart';
import '../../notifications/providers/notification_permission_provider.dart';
import '../../notifications/widgets/notification_permission_dialog.dart';
import '../providers/microphone_permission_provider.dart';

const _promptKey = 'pulseops_permission_setup_prompt_v1';
const _promptCooldown = Duration(days: 3);
bool _permissionSheetIsOpen = false;

bool _isReady(AppNotificationPermission status) =>
    status == AppNotificationPermission.granted ||
    status == AppNotificationPermission.unsupported;

bool _isReadyMicrophone(AppMicrophonePermission status) =>
    status == AppMicrophonePermission.granted ||
    status == AppMicrophonePermission.unsupported;

/// Shows the guided permission setup after login when at least one permission
/// has not been answered yet. It never opens the browser/OS prompt by itself:
/// the real request only happens from the explicit button in step 2.
Future<void> maybeShowPermissionSetupPrompt(
  BuildContext context,
  WidgetRef ref,
) async {
  if (_permissionSheetIsOpen) return;

  final prefs = await SharedPreferences.getInstance();
  final lastPrompt = prefs.getInt(_promptKey) ?? 0;
  final elapsed = DateTime.now().millisecondsSinceEpoch - lastPrompt;
  if (elapsed < _promptCooldown.inMilliseconds) return;

  final notificationStatus = await ref
      .read(notificationPermissionProvider.notifier)
      .refresh();
  final microphoneStatus = await ref
      .read(microphonePermissionProvider.notifier)
      .refresh();

  final needsNotification =
      notificationStatus == AppNotificationPermission.notDetermined;
  final needsMicrophone =
      microphoneStatus == AppMicrophonePermission.notDetermined;
  if (!needsNotification && !needsMicrophone) return;
  if (!context.mounted) return;

  await prefs.setInt(_promptKey, DateTime.now().millisecondsSinceEpoch);
  if (!context.mounted) return;
  await showPermissionSetupSheet(context, ref, isOnboarding: true);
}

/// Opens the two-step permission explanation/grant flow. Safe to call from a
/// settings button as well as from the first-login prompt.
Future<void> showPermissionSetupSheet(
  BuildContext context,
  WidgetRef ref, {
  bool isOnboarding = false,
}) async {
  if (_permissionSheetIsOpen) return;
  _permissionSheetIsOpen = true;

  try {
    await showDialog<void>(
      context: context,
      barrierDismissible: !isOnboarding,
      builder: (dialogContext) {
        final size = MediaQuery.sizeOf(dialogContext);
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 24,
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 600,
              maxHeight: size.height * 0.9,
            ),
            child: _PermissionSetupSheet(isOnboarding: isOnboarding),
          ),
        );
      },
    );
  } finally {
    _permissionSheetIsOpen = false;
  }
}

class PermissionSetupEntryCard extends ConsumerWidget {
  const PermissionSetupEntryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final notification = ref.watch(notificationPermissionProvider);
    final microphone = ref.watch(microphonePermissionProvider);

    final notificationsLabel = switch (notification.status) {
      AppNotificationPermission.granted => isAr ? 'مفعّلة' : 'Enabled',
      AppNotificationPermission.unsupported =>
        isAr ? 'غير مطلوبة' : 'Not required',
      AppNotificationPermission.denied => isAr ? 'محظورة' : 'Blocked',
      AppNotificationPermission.notDetermined =>
        isAr ? 'غير مفعّلة' : 'Not enabled',
    };
    final microphoneLabel = switch (microphone.status) {
      AppMicrophonePermission.granted => isAr ? 'مفعّل' : 'Enabled',
      AppMicrophonePermission.unsupported => isAr ? 'غير مدعوم' : 'Unsupported',
      AppMicrophonePermission.denied => isAr ? 'محظور' : 'Blocked',
      AppMicrophonePermission.notDetermined =>
        isAr ? 'غير مفعّل' : 'Not enabled',
    };

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withAlpha(8) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.teal.withAlpha(70)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.teal.withAlpha(25),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  LucideIcons.shieldCheck,
                  color: AppColors.teal,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'أذونات التطبيق' : 'App permissions',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAr
                          ? 'نوضح لك سبب كل إذن أولًا، ثم تمنحه بنفسك في خطوة منفصلة.'
                          : 'We explain every permission first, then you grant it yourself in a separate step.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: isDark
                            ? Colors.white60
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StatusPill(
                icon: LucideIcons.bell,
                label: isAr
                    ? 'الإشعارات: $notificationsLabel'
                    : 'Notifications: $notificationsLabel',
                isReady: _isReady(notification.status),
              ),
              _StatusPill(
                icon: LucideIcons.mic,
                label: isAr
                    ? 'الميكروفون: $microphoneLabel'
                    : 'Microphone: $microphoneLabel',
                isReady: _isReadyMicrophone(microphone.status),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => showPermissionSetupSheet(context, ref),
              icon: const Icon(LucideIcons.listChecks, size: 17),
              label: Text(
                isAr
                    ? 'إعداد الأذونات خطوة بخطوة'
                    : 'Set up permissions step by step',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isReady;

  const _StatusPill({
    required this.icon,
    required this.label,
    required this.isReady,
  });

  @override
  Widget build(BuildContext context) {
    final color = isReady ? AppColors.emerald : AppColors.amber;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withAlpha(18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionSetupSheet extends ConsumerStatefulWidget {
  final bool isOnboarding;

  const _PermissionSetupSheet({required this.isOnboarding});

  @override
  ConsumerState<_PermissionSetupSheet> createState() =>
      _PermissionSetupSheetState();
}

class _PermissionSetupSheetState extends ConsumerState<_PermissionSetupSheet> {
  int _step = 0;

  @override
  Widget build(BuildContext context) {
    final isAr = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final notification = ref.watch(notificationPermissionProvider);
    final microphone = ref.watch(microphonePermissionProvider);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0C182C) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? Colors.white.withAlpha(24) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 80 : 30),
            blurRadius: 36,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.teal, AppColors.cyanLight],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      LucideIcons.shieldCheck,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'أذونات PulseOps' : 'PulseOps permissions',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          isAr
                              ? 'الخطوة ${_step + 1} من 2'
                              : 'Step ${_step + 1} of 2',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? Colors.white54
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: isAr ? 'إغلاق' : 'Close',
                    icon: const Icon(LucideIcons.x, size: 19),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_step == 0)
                _WhyStep(isAr: isAr)
              else
                _GrantStep(isAr: isAr, microphone: microphone),
              const SizedBox(height: 20),
              if (_step == 0)
                FilledButton.icon(
                  onPressed: () => setState(() => _step = 1),
                  icon: const Icon(LucideIcons.arrowLeft, size: 18),
                  label: Text(
                    isAr
                        ? 'التالي: منح الأذونات الآن'
                        : 'Next: grant permissions now',
                  ),
                )
              else
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(LucideIcons.check, size: 18),
                  label: Text(
                    _isReady(notification.status) &&
                            _isReadyMicrophone(microphone.status)
                        ? (isAr ? 'تم' : 'Done')
                        : (isAr ? 'لاحقًا' : 'Later'),
                  ),
                ),
              if (widget.isOnboarding && _step == 0) ...[
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(isAr ? 'لاحقًا' : 'Later'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WhyStep extends StatelessWidget {
  final bool isAr;

  const _WhyStep({required this.isAr});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isAr
              ? 'قبل أن نطلب أي إذن، هذا سبب احتياجنا إليه:'
              : 'Before we ask for anything, here is why we need it:',
          style: TextStyle(
            fontSize: 13,
            height: 1.5,
            color: isDark ? Colors.white70 : const Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 14),
        _ReasonTile(
          icon: LucideIcons.bellRing,
          title: isAr ? 'الإشعارات' : 'Notifications',
          body: isAr
              ? 'لتنبيهك عند تأكيد الحجز، اقتراب الموعد، أو حين يقترب دورك في الطابور. لن نستخدمها للإعلانات.'
              : 'To alert you when a booking is confirmed, an appointment is near, or your queue turn approaches. Never for ads.',
        ),
        const SizedBox(height: 10),
        _ReasonTile(
          icon: LucideIcons.mic,
          title: isAr ? 'الميكروفون' : 'Microphone',
          body: isAr
              ? 'فقط عندما تضغط زر الإدخال الصوتي، لتحويل كلامك إلى نص داخل المساعد الطبي. لا يعمل في الخلفية.'
              : 'Only when you tap the voice-input button, to turn your speech into text in the medical assistant. It never runs in the background.',
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.teal.withAlpha(isDark ? 20 : 12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(LucideIcons.lock, size: 16, color: AppColors.teal),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _platformNote(isAr),
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _platformNote(bool isAr) {
    if (kIsWeb) {
      return isAr
          ? 'على المتصفح، سيظهر طلب الإذن فقط بعد ضغطك على زر "السماح" في الخطوة التالية. المتصفح لا يسمح بطلبه تلقائيًا.'
          : 'In the browser, the permission prompt appears only after you press "Allow" in the next step. Browsers do not allow asking automatically.';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return isAr
          ? 'سيظهر طلب نظام أندرويد مرة واحدة. يمكنك تغيير الاختيار لاحقًا من إعدادات التطبيق.'
          : 'Android will show its system prompt once. You can change the choice later in the app settings.';
    }
    if (defaultTargetPlatform == TargetPlatform.windows) {
      return isAr
          ? 'على ويندوز، قد يفتح زر الميكروفون إعدادات الخصوصية. اسمح للتطبيق من هناك ثم أعد الفحص.'
          : 'On Windows, the microphone button may open Privacy settings. Allow the app there, then check again.';
    }
    return isAr
        ? 'سيطلب نظام التشغيل الإذن منك مرة واحدة، ويمكنك تغييره من إعدادات الجهاز.'
        : 'The operating system will ask once, and you can change it later in device settings.';
  }
}

class _ReasonTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _ReasonTile({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withAlpha(8) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white.withAlpha(20) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.teal.withAlpha(24),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.teal),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.45,
                    color: isDark ? Colors.white60 : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GrantStep extends StatelessWidget {
  final bool isAr;
  final MicrophonePermissionState microphone;

  const _GrantStep({required this.isAr, required this.microphone});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isAr
              ? 'الآن امنح الأذونات التي تحتاجها. كل زر يفتح طلب الإذن الحقيقي من المتصفح أو نظام التشغيل.'
              : 'Now grant the permissions you need. Each button opens the real browser or OS permission prompt.',
          style: TextStyle(
            fontSize: 13,
            height: 1.5,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white70
                : const Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 14),
        const NotificationPermissionCard(),
        const SizedBox(height: 12),
        _MicrophonePermissionCard(isAr: isAr, state: microphone),
      ],
    );
  }
}

class _MicrophonePermissionCard extends ConsumerWidget {
  final bool isAr;
  final MicrophonePermissionState state;

  const _MicrophonePermissionCard({required this.isAr, required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final status = state.status;
    final (color, icon, title, description) = switch (status) {
      AppMicrophonePermission.granted => (
        AppColors.emerald,
        LucideIcons.mic,
        isAr ? 'الميكروفون مفعّل' : 'Microphone enabled',
        isAr
            ? 'يمكنك الآن استخدام الإدخال الصوتي داخل المساعد الطبي.'
            : 'You can now use voice input inside the medical assistant.',
      ),
      AppMicrophonePermission.denied => (
        AppColors.rose,
        LucideIcons.micOff,
        isAr ? 'الميكروفون محظور' : 'Microphone blocked',
        isAr
            ? 'اسمح بالميكروفون من إعدادات النظام أو المتصفح، ثم أعد المحاولة.'
            : 'Allow the microphone from your system or browser settings, then try again.',
      ),
      AppMicrophonePermission.unsupported => (
        AppColors.amber,
        LucideIcons.micOff,
        isAr ? 'الإدخال الصوتي غير مدعوم' : 'Voice input unsupported',
        isAr
            ? 'هذا النظام لا يوفر إدخالًا صوتيًا. يمكنك الكتابة في المساعد بدلًا من ذلك.'
            : 'This platform does not provide voice input. You can type in the assistant instead.',
      ),
      AppMicrophonePermission.notDetermined => (
        AppColors.teal,
        LucideIcons.mic,
        isAr ? 'تفعيل الميكروفون' : 'Enable the microphone',
        isAr
            ? 'نستخدمه فقط عند الضغط على زر الإدخال الصوتي لتحويل كلامك إلى نص.'
            : 'Used only when you press voice input to turn your speech into text.',
      ),
    };

    final isWindows = defaultTargetPlatform == TargetPlatform.windows;
    final showSettingsButton =
        status == AppMicrophonePermission.denied && isWindows;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withAlpha(8) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(70)),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withAlpha(22),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.45,
                        color: isDark
                            ? Colors.white60
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (status != AppMicrophonePermission.granted &&
              status != AppMicrophonePermission.unsupported)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: state.isRequesting
                    ? null
                    : () => ref
                          .read(microphonePermissionProvider.notifier)
                          .request(),
                icon: state.isRequesting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        status == AppMicrophonePermission.denied
                            ? Icons.refresh_rounded
                            : LucideIcons.mic,
                        size: 17,
                      ),
                label: Text(
                  status == AppMicrophonePermission.denied
                      ? (isAr ? 'إعادة المحاولة' : 'Try again')
                      : (isAr ? 'السماح بالميكروفون' : 'Allow microphone'),
                ),
              ),
            ),
          if (status == AppMicrophonePermission.granted)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(
                          isAr
                              ? 'الميكروفون مفعّل. جرّبه من زر الإدخال الصوتي في المساعد.'
                              : 'The microphone is enabled. Try it from the voice button in the assistant.',
                        ),
                      ),
                    );
                },
                icon: const Icon(Icons.check_circle_outline, size: 17),
                label: Text(isAr ? 'الميكروفون جاهز' : 'Microphone is ready'),
              ),
            ),
          if (showSettingsButton) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () =>
                    MicrophonePermissionService.instance.openSystemSettings(),
                icon: const Icon(LucideIcons.settings, size: 17),
                label: Text(
                  isAr
                      ? 'فتح إعدادات ميكروفون ويندوز'
                      : 'Open Windows mic settings',
                ),
              ),
            ),
          ],
          if (status == AppMicrophonePermission.notDetermined &&
              defaultTargetPlatform == TargetPlatform.windows)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                isAr
                    ? 'قد يفتح ويندوز إعدادات الخصوصية لتفعيل الميكروفون.'
                    : 'Windows may open Privacy settings to enable the microphone.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5,
                  color: isDark ? Colors.white54 : Colors.black54,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
