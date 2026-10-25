import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/notification_service.dart';

class NotificationPermissionState {
  final AppNotificationPermission status;
  final bool isChecking;
  final bool isRequesting;

  const NotificationPermissionState({
    this.status = AppNotificationPermission.notDetermined,
    this.isChecking = false,
    this.isRequesting = false,
  });

  NotificationPermissionState copyWith({
    AppNotificationPermission? status,
    bool? isChecking,
    bool? isRequesting,
  }) {
    return NotificationPermissionState(
      status: status ?? this.status,
      isChecking: isChecking ?? this.isChecking,
      isRequesting: isRequesting ?? this.isRequesting,
    );
  }
}

class NotificationPermissionNotifier
    extends StateNotifier<NotificationPermissionState> {
  NotificationPermissionNotifier()
    : super(const NotificationPermissionState()) {
    refresh();
  }

  Future<AppNotificationPermission> refresh() async {
    state = state.copyWith(isChecking: true);
    final status = await NotificationService.instance.permissionStatus();
    if (mounted) {
      state = state.copyWith(status: status, isChecking: false);
    }
    return status;
  }

  Future<AppNotificationPermission> request() async {
    state = state.copyWith(isRequesting: true);
    final status = await NotificationService.instance.requestPermission();
    if (mounted) {
      state = state.copyWith(status: status, isRequesting: false);
    }
    return status;
  }
}

final notificationPermissionProvider =
    StateNotifierProvider<
      NotificationPermissionNotifier,
      NotificationPermissionState
    >((ref) {
      return NotificationPermissionNotifier();
    });
