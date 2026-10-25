import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/notification_service.dart';
import '../providers/notification_permission_provider.dart';

const _promptKey = 'pulseops_notification_permission_prompt_v1';
const _promptCooldown = Duration(days: 7);

/// Shows a contextual permission request once the user is signed in. The
/// actual browser permission is requested from the button handler, which is
/// required by Chrome, Edge, Firefox and Safari.
Future<void> maybeShowNotificationPermissionPrompt(
  BuildContext context,
  WidgetRef ref,
) async {
  final prefs = await SharedPreferences.getInstance();
  final lastPrompt = prefs.getInt(_promptKey) ?? 0;
  final elapsed = DateTime.now().millisecondsSinceEpoch - lastPrompt;
  if (elapsed < _promptCooldown.inMilliseconds) return;

  final status = await ref
      .read(notificationPermissionProvider.notifier)
      .refresh();
  if (status != AppNotificationPermission.notDetermined) return;
  if (!context.mounted) return;

  await prefs.setInt(_promptKey, DateTime.now().millisecondsSinceEpoch);
  if (!context.mounted) return;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final isAr = Directionality.of(dialogContext) == TextDirection.rtl;
      return AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.notifications_active_rounded, color: Colors.teal),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isAr ? 'فعّل الإشعارات الفورية' : 'Enable real notifications',
              ),
            ),
          ],
        ),
        content: Text(
          isAr
              ? 'لكي يصلك تنبيه حقيقي على جهازك عند تحديث موعدك أو حين يحين دورك، اسمح لـ PulseOps بإرسال الإشعارات. لن نرسل إشعارات دعائية.'
              : 'Allow PulseOps to send real device notifications when your appointment is near or your turn arrives. We never send promotional notifications.',
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(isAr ? 'لاحقاً' : 'Later'),
          ),
          FilledButton.icon(
            onPressed: () async {
              await ref.read(notificationPermissionProvider.notifier).request();
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
            },
            icon: const Icon(Icons.notifications_active_rounded, size: 18),
            label: Text(isAr ? 'تفعيل الآن' : 'Enable now'),
          ),
        ],
      );
    },
  );
}

class NotificationPermissionCard extends ConsumerWidget {
  const NotificationPermissionCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final permission = ref.watch(notificationPermissionProvider);

    final (icon, color, title, description) = switch (permission.status) {
      AppNotificationPermission.granted => (
        Icons.notifications_active_rounded,
        Colors.green,
        isAr ? 'الإشعارات الفورية مفعلة' : 'Real notifications enabled',
        isAr
            ? 'ستصلك تنبيهات نظام حقيقية عند اقتراب الموعد، تأكيد الحجز، أو حان دورك.'
            : 'You will receive real OS alerts for upcoming appointments, booking confirmations and your turn.',
      ),
      AppNotificationPermission.denied => (
        Icons.notifications_off_rounded,
        Colors.redAccent,
        isAr ? 'الإشعارات محظورة' : 'Notifications blocked',
        isAr
            ? 'اسمح بالإشعارات من إعدادات المتصفح أو إعدادات التطبيق في الجهاز، ثم أعد المحاولة.'
            : 'Allow notifications from your browser or device settings, then try again.',
      ),
      AppNotificationPermission.unsupported => (
        Icons.notifications_paused_rounded,
        Colors.orange,
        isAr ? 'إشعارات النظام غير مدعومة' : 'OS notifications unavailable',
        isAr
            ? 'هذا المتصفح أو النظام لا يدعم إشعارات النظام. سيبقى مركز الإشعارات داخل التطبيق يعمل.'
            : 'This browser or platform does not support OS notifications. The in-app notification centre still works.',
      ),
      AppNotificationPermission.notDetermined => (
        Icons.notifications_none_rounded,
        Colors.teal,
        isAr ? 'تفعيل الإشعارات الفورية' : 'Enable real notifications',
        isAr
            ? 'اسمح لـ PulseOps بإرسال تنبيهات حقيقية على جهازك. لن نطلب منك ذلك إلا مرة واحدة.'
            : 'Allow PulseOps to send real device alerts. We will only ask once.',
      ),
    };

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withAlpha(8) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withAlpha(70)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withAlpha(25),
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
          const SizedBox(height: 14),
          Row(
            children: [
              if (permission.status != AppNotificationPermission.granted &&
                  permission.status != AppNotificationPermission.unsupported)
                Expanded(
                  child: FilledButton.icon(
                    onPressed: permission.isRequesting
                        ? null
                        : () {
                            if (permission.status ==
                                AppNotificationPermission.denied) {
                              // The browser or OS will not show its permission
                              // dialog again after a block. Re-check the current
                              // setting after the user changes it manually.
                              ref
                                  .read(notificationPermissionProvider.notifier)
                                  .refresh();
                              return;
                            }
                            ref
                                .read(notificationPermissionProvider.notifier)
                                .request();
                          },
                    icon: permission.isRequesting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            permission.status ==
                                    AppNotificationPermission.denied
                                ? Icons.refresh_rounded
                                : Icons.notifications_active_rounded,
                            size: 17,
                          ),
                    label: Text(
                      permission.status == AppNotificationPermission.denied
                          ? (isAr ? 'إعادة المحاولة' : 'Try again')
                          : (isAr
                                ? 'السماح بالإشعارات'
                                : 'Allow notifications'),
                    ),
                  ),
                ),
              if (permission.status == AppNotificationPermission.granted)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => NotificationService.instance.show(
                      title: isAr
                          ? 'PulseOps — اختبار الإشعارات'
                          : 'PulseOps — Notification test',
                      body: isAr
                          ? 'هذا إشعار حقيقي من نظام التشغيل. الإشعارات تعمل بنجاح.'
                          : 'This is a real operating-system notification. Notifications are working.',
                    ),
                    icon: const Icon(Icons.notification_add_outlined, size: 17),
                    label: Text(
                      isAr ? 'إرسال إشعار اختباري' : 'Send a test notification',
                    ),
                  ),
                ),
              if (permission.status == AppNotificationPermission.unsupported)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => ref
                        .read(notificationPermissionProvider.notifier)
                        .refresh(),
                    icon: const Icon(Icons.refresh_rounded, size: 17),
                    label: Text(isAr ? 'إعادة الفحص' : 'Check again'),
                  ),
                ),
            ],
          ),
          if (kIsWeb &&
              permission.status == AppNotificationPermission.notDetermined)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                isAr
                    ? 'سيسألك المتصفح عن السماح بالإشعارات بعد الضغط على الزر.'
                    : 'Your browser will ask for permission after you press the button.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white54 : Colors.black54,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
