import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/services/notification_service.dart';
import '../localization/notification_localizer.dart';
import '../models/notification_model.dart';
import '../providers/notification_permission_provider.dart';
import '../providers/notifications_provider.dart';

void showNotificationsModal(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const NotificationsSheet(),
  );
}

class NotificationsSheet extends ConsumerWidget {
  const NotificationsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final notifsState = ref.watch(notificationsProvider);
    final permission = ref.watch(notificationPermissionProvider);

    final notifs = notifsState.notifications;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF071224) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.12)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withOpacity(0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.teal.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.bell,
                    size: 20,
                    color: AppColors.teal,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr
                            ? 'مركز الإشعارات الحية'
                            : 'Live Notification Center',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        isAr
                            ? '${notifsState.unreadCount} إشعارات غير مقروءة'
                            : '${notifsState.unreadCount} unread alerts',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isDark
                              ? Colors.white60
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                if (notifs.isNotEmpty) ...[
                  TextButton(
                    onPressed: () => ref
                        .read(notificationsProvider.notifier)
                        .markAllAsRead(),
                    child: Text(
                      isAr ? 'قراءة الكل' : 'Mark Read',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const Divider(height: 1),

          // Real OS permission state. The action is only shown when there is
          // still something the user can do about it.
          if (permission.status == AppNotificationPermission.notDetermined ||
              permission.status == AppNotificationPermission.denied)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
              color: isDark ? const Color(0xFF0B1A30) : const Color(0xFFF8FAFC),
              child: Row(
                children: [
                  Icon(
                    permission.status == AppNotificationPermission.denied
                        ? LucideIcons.bellOff
                        : LucideIcons.bellRing,
                    size: 17,
                    color: permission.status == AppNotificationPermission.denied
                        ? AppColors.rose
                        : AppColors.teal,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      permission.status == AppNotificationPermission.denied
                          ? (isAr
                                ? 'الإشعارات محظورة من إعدادات المتصفح أو الجهاز.'
                                : 'Notifications are blocked in browser/device settings.')
                          : (isAr
                                ? 'فعّل إشعارات النظام لتصلك التنبيهات على جهازك.'
                                : 'Enable OS notifications to receive real device alerts.'),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: isDark ? Colors.white70 : AppColors.slate600,
                      ),
                    ),
                  ),
                  if (permission.status ==
                      AppNotificationPermission.notDetermined)
                    TextButton(
                      onPressed: permission.isRequesting
                          ? null
                          : () => ref
                                .read(notificationPermissionProvider.notifier)
                                .request(),
                      child: Text(
                        isAr ? 'تفعيل' : 'Enable',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                ],
              ),
            ),

          const Divider(height: 1),

          // Notifications List
          Expanded(
            child: notifs.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.bellOff,
                          size: 42,
                          color: Colors.grey.withOpacity(0.5),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          isAr
                              ? 'لا توجد إشعارات حالياً'
                              : 'No notifications yet',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white60 : Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isAr
                              ? 'ستصلك التنبيهات تلقائياً عند اقتراب دورك'
                              : 'You will be alerted when your turn nears',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.grey.withOpacity(0.8),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    itemCount: notifs.length,
                    separatorBuilder: (_, index) => const SizedBox(height: 8),
                    itemBuilder: (context, idx) {
                      final notif = notifs[idx];
                      return _NotificationTile(
                        notif: notif,
                        isAr: isAr,
                        isDark: isDark,
                        onTap: () {
                          ref
                              .read(notificationsProvider.notifier)
                              .markAsRead(notif.id);
                          if (notif.actionRoute != null) {
                            Navigator.of(context).pop();
                            context.go(notif.actionRoute!);
                          }
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final InAppNotification notif;
  final bool isAr;
  final bool isDark;
  final VoidCallback onTap;

  const _NotificationTile({
    required this.notif,
    required this.isAr,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color accentColor;
    IconData icon;
    switch (notif.type) {
      case NotificationType.turn:
        accentColor = const Color(0xFF10B981);
        icon = LucideIcons.userCheck;
        break;
      case NotificationType.approaching:
        accentColor = AppColors.amber;
        icon = LucideIcons.clock;
        break;
      case NotificationType.bookingConfirmed:
        accentColor = AppColors.teal;
        icon = LucideIcons.checkCircle;
        break;
      case NotificationType.delay:
        accentColor = AppColors.error;
        icon = LucideIcons.alertTriangle;
        break;
      case NotificationType.info:
        accentColor = const Color(0xFF0284C7);
        icon = LucideIcons.info;
        break;
    }

    final timeStr = DateFormat(
      'hh:mm a',
      isAr ? 'ar' : 'en',
    ).format(notif.timestamp);
    final localized = NotificationLocalizer.localize(notif, isArabic: isAr);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: notif.isRead
              ? (isDark ? const Color(0xFF0F1B2E) : const Color(0xFFF8FAFC))
              : (isDark
                    ? accentColor.withOpacity(0.12)
                    : const Color(0xFFF0FDFA)),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: notif.isRead
                ? (isDark
                      ? Colors.white.withOpacity(0.08)
                      : const Color(0xFFE2E8F0))
                : accentColor.withOpacity(0.50),
            width: notif.isRead ? 1 : 1.5,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accentColor.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: accentColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          localized.title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: notif.isRead
                                ? FontWeight.bold
                                : FontWeight.w700,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      Text(
                        timeStr,
                        style: TextStyle(
                          fontSize: 10,
                          color: isDark
                              ? Colors.white54
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    localized.body,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark ? Colors.white70 : const Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
