import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/microphone_permission_service.dart';

class MicrophonePermissionState {
  final AppMicrophonePermission status;
  final bool isChecking;
  final bool isRequesting;

  const MicrophonePermissionState({
    this.status = AppMicrophonePermission.notDetermined,
    this.isChecking = false,
    this.isRequesting = false,
  });

  MicrophonePermissionState copyWith({
    AppMicrophonePermission? status,
    bool? isChecking,
    bool? isRequesting,
  }) {
    return MicrophonePermissionState(
      status: status ?? this.status,
      isChecking: isChecking ?? this.isChecking,
      isRequesting: isRequesting ?? this.isRequesting,
    );
  }
}

class MicrophonePermissionNotifier
    extends StateNotifier<MicrophonePermissionState> {
  MicrophonePermissionNotifier() : super(const MicrophonePermissionState()) {
    refresh();
  }

  Future<AppMicrophonePermission> refresh() async {
    state = state.copyWith(isChecking: true);
    final status = await MicrophonePermissionService.instance.status();
    if (mounted) {
      state = state.copyWith(status: status, isChecking: false);
    }
    return status;
  }

  Future<AppMicrophonePermission> request() async {
    state = state.copyWith(isRequesting: true);
    final status = await MicrophonePermissionService.instance.request();
    if (mounted) {
      state = state.copyWith(status: status, isRequesting: false);
    }
    return status;
  }
}

final microphonePermissionProvider =
    StateNotifierProvider<
      MicrophonePermissionNotifier,
      MicrophonePermissionState
    >((ref) {
      return MicrophonePermissionNotifier();
    });
