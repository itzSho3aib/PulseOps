import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/locale_provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/services/notification_service.dart';
import '../localization/notification_localizer.dart';
import '../models/notification_model.dart';

class NotificationsState {
  final List<InAppNotification> notifications;
  final InAppNotification? latestAlert;

  /// The server counts every unread notification, not only the latest page.
  final int? totalUnread;

  const NotificationsState({
    this.notifications = const [],
    this.latestAlert,
    this.totalUnread,
  });

  int get unreadCount =>
      totalUnread ?? notifications.where((n) => !n.isRead).length;

  NotificationsState copyWith({
    List<InAppNotification>? notifications,
    InAppNotification? latestAlert,
    bool clearLatestAlert = false,
    int? totalUnread,
    bool clearTotalUnread = false,
  }) {
    return NotificationsState(
      notifications: notifications ?? this.notifications,
      latestAlert: clearLatestAlert ? null : (latestAlert ?? this.latestAlert),
      totalUnread: clearTotalUnread ? null : (totalUnread ?? this.totalUnread),
    );
  }
}

class NotificationsNotifier extends StateNotifier<NotificationsState> {
  NotificationsNotifier(this._ref) : super(const NotificationsState());

  final Ref _ref;
  final ApiClient _api = ApiClient();
  final Set<String> _shownOnDevice = <String>{};

  /// Adds a notification coming from the backend (REST sync or WebSocket).
  /// Existing items are not duplicated.
  void addFromBackend(
    Map<String, dynamic> json, {
    bool showSystemNotification = true,
  }) {
    final notif = _fromBackend(json);
    if (notif == null) return;
    if (state.notifications.any((n) => n.id == notif.id)) return;

    final previousUnread = state.unreadCount;
    state = state.copyWith(
      notifications: [notif, ...state.notifications],
      latestAlert: showSystemNotification ? notif : state.latestAlert,
      totalUnread: notif.isRead ? previousUnread : previousUnread + 1,
    );

    if (showSystemNotification) {
      unawaited(_showOnDevice(notif));
    }
  }

  /// Pulls the real notification history for the signed-in user.
  ///
  /// [notifyNew] is used by the periodic fallback sync. It shows an OS
  /// notification for items that arrived while the realtime socket was down,
  /// without replaying the existing history on first load.
  Future<void> loadFromBackend({bool notifyNew = false}) async {
    try {
      final token = await _api.getToken();
      if (token == null || token.isEmpty) return;

      final knownIds = state.notifications.map((n) => n.id).toSet();
      final response = await _api.dio.get(
        ApiEndpoints.notifications,
        queryParameters: {'page_size': 50},
      );
      final data = response.data?['data'];
      if (data is! Map || data['items'] is! List) return;

      final serverItems = (data['items'] as List)
          .whereType<Map>()
          .map((item) => _fromBackend(Map<String, dynamic>.from(item)))
          .whereType<InAppNotification>()
          .toList();

      final rawUnread = data['unread'];
      final serverUnread = rawUnread is int
          ? rawUnread
          : serverItems.where((n) => !n.isRead).length;

      state = state.copyWith(
        notifications: serverItems,
        totalUnread: serverUnread,
      );

      if (notifyNew) {
        for (final item in serverItems) {
          if (!item.isRead && !knownIds.contains(item.id)) {
            unawaited(_showOnDevice(item));
          }
        }
      }
    } catch (_) {
      // Keep the last successfully loaded history when the server is unreachable.
    }
  }

  InAppNotification? _fromBackend(Map<String, dynamic> json) {
    final id = json['id']?.toString();
    final title = json['title']?.toString();
    final body = json['body']?.toString();
    if (id == null || title == null || body == null) return null;

    final rawType = json['type']?.toString() ?? '';
    final payload = json['payload'] is Map
        ? Map<String, dynamic>.from(json['payload'])
        : null;
    final createdAt = DateTime.tryParse(json['created_at']?.toString() ?? '');

    return InAppNotification(
      id: id,
      title: title,
      body: body,
      timestamp: createdAt?.toLocal() ?? DateTime.now(),
      type: _typeFromBackend(rawType),
      isRead: json['is_read'] == true,
      actionRoute:
          payload?['route']?.toString() ?? _routeFor(rawType, payload),
      typeKey: rawType,
      payload: payload,
    );
  }

  NotificationType _typeFromBackend(String type) {
    if (type == 'queue.ready' || type.contains('turn')) {
      return NotificationType.turn;
    }
    if (type.contains('reminder') || type.contains('approaching')) {
      return NotificationType.approaching;
    }
    if (type.contains('cancel') || type.contains('delay')) {
      return NotificationType.delay;
    }
    if (type.contains('appointment')) {
      return NotificationType.bookingConfirmed;
    }
    return NotificationType.info;
  }

  String? _routeFor(String type, Map<String, dynamic>? payload) {
    if (type.startsWith('appointment')) return '/appointments';
    if (type.startsWith('queue')) return '/dashboard';
    if (type.startsWith('consultation')) {
      final sessionId =
          payload?['session_id'] ?? payload?['consultation_id'];
      final id = sessionId?.toString().trim();
      if (id != null && id.isNotEmpty) return '/consultations/$id';
      return '/consultations';
    }
    if (type.startsWith('wallet')) return '/wallet';
    if (type.startsWith('rating')) return '/appointments';
    if (type.startsWith('journey') || type.startsWith('doctor.')) {
      return '/dashboard';
    }
    return null;
  }

  bool _isServerId(String id) => RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(id);

  Future<void> _showOnDevice(InAppNotification notification) async {
    if (!_shownOnDevice.add(notification.id)) return;
    final isArabic = _ref.read(localeProvider).languageCode == 'ar';
    final localized = NotificationLocalizer.localize(
      notification,
      isArabic: isArabic,
    );
    await NotificationService.instance.show(
      title: localized.title,
      body: localized.body,
      payload: notification.actionRoute,
    );
  }

  void dismissLatestAlert() {
    state = state.copyWith(clearLatestAlert: true);
  }

  void markAsRead(String id) {
    InAppNotification? target;
    for (final item in state.notifications) {
      if (item.id == id) {
        target = item;
        break;
      }
    }
    final unreadBefore = state.unreadCount;

    state = state.copyWith(
      notifications: state.notifications.map((n) {
        if (n.id == id) return n.copyWith(isRead: true);
        return n;
      }).toList(),
      totalUnread: target != null && !target.isRead && unreadBefore > 0
          ? unreadBefore - 1
          : unreadBefore,
    );

    if (_isServerId(id)) {
      unawaited(
        _api.dio
            .post(ApiEndpoints.notificationRead(id))
            .then((_) {}, onError: (_) {}),
      );
    }
  }

  void markAllAsRead() {
    state = state.copyWith(
      notifications: state.notifications
          .map((n) => n.copyWith(isRead: true))
          .toList(),
      totalUnread: 0,
    );
    unawaited(
      _api.dio
          .post(ApiEndpoints.notificationsReadAll)
          .then((_) {}, onError: (_) {}),
    );
  }

  void clear() {
    state = const NotificationsState();
  }
}

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) {
      return NotificationsNotifier(ref);
    });
