import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../auth/providers/auth_provider.dart';

class DoctorQueueItem {
  final String id;
  final String ticketNumber;
  final String patientName;
  final String appointmentTime;
  final int waitMinutes;
  final String status;
  final String chiefComplaint;
  final String? appointmentId;
  final String? patientId;

  const DoctorQueueItem({
    required this.id,
    required this.ticketNumber,
    required this.patientName,
    required this.appointmentTime,
    required this.waitMinutes,
    required this.status,
    required this.chiefComplaint,
    this.appointmentId,
    this.patientId,
  });
}

class DoctorQueueState {
  final DoctorQueueItem? currentPatient;
  final List<DoctorQueueItem> waitingQueue;
  final List<DoctorQueueItem> completedToday;
  final bool isLoading;
  final String? error;
  final DateTime? lastUpdated;

  const DoctorQueueState({
    this.currentPatient,
    this.waitingQueue = const [],
    this.completedToday = const [],
    this.isLoading = false,
    this.error,
    this.lastUpdated,
  });

  DoctorQueueState copyWith({
    DoctorQueueItem? currentPatient,
    List<DoctorQueueItem>? waitingQueue,
    List<DoctorQueueItem>? completedToday,
    bool? isLoading,
    String? error,
    DateTime? lastUpdated,
    bool clearCurrentPatient = false,
    bool clearError = false,
  }) {
    return DoctorQueueState(
      currentPatient: clearCurrentPatient
          ? null
          : (currentPatient ?? this.currentPatient),
      waitingQueue: waitingQueue ?? this.waitingQueue,
      completedToday: completedToday ?? this.completedToday,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

class DoctorQueueNotifier extends StateNotifier<DoctorQueueState> {
  DoctorQueueNotifier(this.doctorName) : super(const DoctorQueueState()) {
    Future.microtask(refresh);
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      refresh(silent: true);
    });
  }

  final String? doctorName;
  final ApiClient _api = ApiClient();
  Timer? _timer;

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
          error: 'سجّل الدخول لعرض قائمة عيادتك الحقيقية.',
        );
        return;
      }
      if (doctorName == null || doctorName!.trim().isEmpty) {
        state = state.copyWith(
          isLoading: false,
          error: 'تعذر تحديد اسم الطبيب من الحساب الحالي.',
        );
        return;
      }

      final response = await _api.dio.get(ApiEndpoints.queues);
      final body = response.data;
      final data = body is Map && body['data'] != null ? body['data'] : body;
      if (data is! List) {
        throw const FormatException('Unexpected queues response');
      }

      final mine = <DoctorQueueItem>[];
      for (final queue in data.whereType<Map>()) {
        final entries = queue['entries'];
        if (entries is! List) continue;
        for (final raw in entries.whereType<Map>()) {
          final entry = Map<String, dynamic>.from(raw);
          final doctor = entry['doctor'];
          final entryDoctorName = doctor is Map
              ? doctor['name']?.toString()
              : null;
          if (!_sameDoctor(entryDoctorName)) continue;

          final patient = entry['patient'];
          final arrival = DateTime.tryParse(
            entry['arrival_time']?.toString() ?? '',
          );
          final appointmentTime = DateTime.tryParse(
            entry['appointment_time']?.toString() ?? '',
          );
          final waitMinutes = arrival == null
              ? _asInt(entry['estimated_wait_minutes'])
              : DateTime.now()
                    .toUtc()
                    .difference(arrival.toUtc())
                    .inMinutes
                    .clamp(0, 10000)
                    .toInt();

          mine.add(
            DoctorQueueItem(
              id: entry['id']?.toString() ?? '',
              ticketNumber: entry['ticket_number']?.toString() ?? '',
              patientName: patient is Map
                  ? patient['name']?.toString() ?? ''
                  : '',
              appointmentTime: appointmentTime != null
                  ? DateFormat('hh:mm a').format(appointmentTime.toLocal())
                  : arrival != null
                  ? DateFormat('hh:mm a').format(arrival.toLocal())
                  : '—',
              waitMinutes: waitMinutes,
              status: entry['status']?.toString() ?? 'WAITING',
              chiefComplaint: '—',
              appointmentId: entry['appointment_id']?.toString(),
              patientId: patient is Map ? patient['id']?.toString() : null,
            ),
          );
        }
      }

      DoctorQueueItem? current;
      final waiting = <DoctorQueueItem>[];
      final completed = <DoctorQueueItem>[];
      for (final item in mine) {
        if (item.status == 'IN_SERVICE' && current == null) {
          current = item;
        } else if (item.status == 'CALLED' && current == null) {
          current = item;
        } else if (item.status == 'WAITING') {
          waiting.add(item);
        } else if (item.status == 'DONE' || item.status == 'COMPLETED') {
          completed.add(item);
        }
      }
      waiting.sort((a, b) => a.ticketNumber.compareTo(b.ticketNumber));

      state = DoctorQueueState(
        currentPatient: current,
        waitingQueue: waiting,
        completedToday: completed,
        isLoading: false,
        lastUpdated: DateTime.now(),
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'تعذر تحميل قائمة العيادة من الخادم.',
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
        return body['message']?.toString() ?? 'تعذر تنفيذ الإجراء.';
      }
      await refresh(silent: true);
      return null;
    } catch (_) {
      return 'تعذر تنفيذ الإجراء. تحقق من الاتصال وحاول مرة أخرى.';
    }
  }

  Future<String?> callNextPatient() async {
    if (state.waitingQueue.isEmpty) {
      return 'لا يوجد مرضى في قائمة الانتظار حالياً.';
    }
    final first = state.waitingQueue.first;
    return performAction(first.id, 'call');
  }

  Future<String?> finishConsultation() async {
    final current = state.currentPatient;
    if (current == null) return null;
    return performAction(current.id, 'complete');
  }

  bool _sameDoctor(String? other) {
    if (other == null || doctorName == null) return false;
    final a = _normalize(doctorName!);
    final b = _normalize(other);
    return a.isNotEmpty && a == b;
  }

  String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'^dr\.?\s*'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

final doctorQueueProvider =
    StateNotifierProvider.autoDispose<DoctorQueueNotifier, DoctorQueueState>((
      ref,
    ) {
      final name = ref.watch(authProvider).user?.name;
      return DoctorQueueNotifier(name);
    });
