import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';

class LiveQueueEntry {
  final String id;
  final String ticketNumber;
  final String patientName;
  final String departmentId;
  final String departmentName;
  final String doctorName;
  final String status;
  final String? appointmentId;
  final DateTime? arrivalTime;
  final int? estimatedWaitMinutes;

  const LiveQueueEntry({
    required this.id,
    required this.ticketNumber,
    required this.patientName,
    required this.departmentId,
    required this.departmentName,
    required this.doctorName,
    required this.status,
    this.appointmentId,
    required this.arrivalTime,
    required this.estimatedWaitMinutes,
  });

  factory LiveQueueEntry.fromJson(Map<String, dynamic> json) {
    final patient = json['patient'];
    final doctor = json['doctor'];
    final department = json['department'];
    return LiveQueueEntry(
      id: json['id']?.toString() ?? '',
      ticketNumber: json['ticket_number']?.toString() ?? '',
      patientName: patient is Map
          ? patient['name']?.toString() ?? ''
          : patient?.toString() ?? '',
      departmentId: department is Map ? department['id']?.toString() ?? '' : '',
      departmentName: department is Map
          ? department['name']?.toString() ?? ''
          : '',
      doctorName: doctor is Map ? doctor['name']?.toString() ?? '' : '',
      status: json['status']?.toString() ?? 'WAITING',
      appointmentId: json['appointment_id']?.toString(),
      arrivalTime: DateTime.tryParse(json['arrival_time']?.toString() ?? ''),
      estimatedWaitMinutes: _asIntOrNull(json['estimated_wait_minutes']),
    );
  }

  int get waitedMinutes {
    final arrival = arrivalTime;
    if (arrival == null) return estimatedWaitMinutes ?? 0;
    final minutes = DateTime.now()
        .toUtc()
        .difference(arrival.toUtc())
        .inMinutes;
    return minutes < 0 ? 0 : minutes;
  }

  bool get isActive =>
      status == 'WAITING' || status == 'CALLED' || status == 'IN_SERVICE';
}

class QueueDepartment {
  final String id;
  final String name;

  const QueueDepartment({required this.id, required this.name});
}

class LiveQueueState {
  final List<LiveQueueEntry> entries;
  final List<QueueDepartment> departments;
  final bool isLoading;
  final String? error;
  final DateTime? lastUpdated;

  const LiveQueueState({
    this.entries = const [],
    this.departments = const [],
    this.isLoading = false,
    this.error,
    this.lastUpdated,
  });

  int countStatus(String status) =>
      entries.where((entry) => entry.status == status).length;

  LiveQueueState copyWith({
    List<LiveQueueEntry>? entries,
    List<QueueDepartment>? departments,
    bool? isLoading,
    String? error,
    DateTime? lastUpdated,
    bool clearError = false,
  }) {
    return LiveQueueState(
      entries: entries ?? this.entries,
      departments: departments ?? this.departments,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

class LiveQueueNotifier extends StateNotifier<LiveQueueState> {
  LiveQueueNotifier() : super(const LiveQueueState());

  final ApiClient _api = ApiClient();
  Timer? _timer;

  void startAutoRefresh() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      refresh(silent: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> refresh({bool silent = false}) async {
    if (state.isLoading) return;
    if (!silent) {
      state = state.copyWith(isLoading: true, clearError: true);
    }

    try {
      final token = await _api.getToken();
      if (token == null || token.isEmpty) {
        state = state.copyWith(
          isLoading: false,
          error: 'سجّل الدخول لعرض الطوابير الحقيقية.',
        );
        return;
      }

      final response = await _api.dio.get(ApiEndpoints.queues);
      final body = response.data;
      final data = body is Map && body['data'] != null ? body['data'] : body;
      if (data is! List) {
        throw const FormatException('Unexpected queues response');
      }

      final entries = <LiveQueueEntry>[];
      final departments = <String, QueueDepartment>{};

      for (final queue in data.whereType<Map>()) {
        final rawEntries = queue['entries'];
        if (rawEntries is! List) continue;
        for (final rawEntry in rawEntries.whereType<Map>()) {
          final entry = LiveQueueEntry.fromJson(
            Map<String, dynamic>.from(rawEntry),
          );
          if (entry.id.isEmpty) continue;
          entries.add(entry);
          if (entry.departmentId.isNotEmpty) {
            departments[entry.departmentId] = QueueDepartment(
              id: entry.departmentId,
              name: entry.departmentName,
            );
          }
        }
      }

      entries.sort((a, b) {
        final statusOrder = _statusRank(
          a.status,
        ).compareTo(_statusRank(b.status));
        if (statusOrder != 0) return statusOrder;
        return a.ticketNumber.compareTo(b.ticketNumber);
      });

      state = LiveQueueState(
        entries: entries,
        departments: departments.values.toList()
          ..sort((a, b) => a.name.compareTo(b.name)),
        isLoading: false,
        lastUpdated: DateTime.now(),
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'تعذر تحميل الطوابير من الخادم.',
      );
    }
  }

  Future<String?> performAction(String entryId, String action) async {
    try {
      final response = await _api.dio.post(
        '${ApiEndpoints.queueEntries}/$entryId/$action',
      );
      final body = response.data;
      if (body is Map && body['success'] == false) {
        return body['message']?.toString() ??
            body['detail']?.toString() ??
            'تعذر تنفيذ الإجراء.';
      }
      await refresh(silent: true);
      return null;
    } catch (error) {
      if (error.toString().contains('403')) {
        return 'ليس لديك صلاحية لتنفيذ هذا الإجراء.';
      }
      return 'تعذر تنفيذ الإجراء. تحقق من الاتصال وحاول مرة أخرى.';
    }
  }

  int _statusRank(String status) {
    switch (status) {
      case 'IN_SERVICE':
        return 0;
      case 'CALLED':
        return 1;
      case 'WAITING':
        return 2;
      case 'DONE':
        return 3;
      case 'SKIPPED':
        return 4;
      default:
        return 5;
    }
  }
}

int? _asIntOrNull(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

final liveQueueProvider =
    StateNotifierProvider.autoDispose<LiveQueueNotifier, LiveQueueState>((ref) {
      return LiveQueueNotifier();
    });
