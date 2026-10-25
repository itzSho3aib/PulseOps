import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';

class DeptLoad {
  final String name;
  final int count;

  const DeptLoad({required this.name, required this.count});

  factory DeptLoad.fromJson(Map<String, dynamic> json) {
    return DeptLoad(
      name: json['department']?.toString() ?? '',
      count: _asInt(json['count']),
    );
  }
}

class OpsOverview {
  final int totalAppointments;
  final int activeQueueEntries;
  final double? avgWaitMinutes;
  final double? noShowRate30d;
  final int upcoming7d;
  final Map<String, int> byStatus;
  final List<DeptLoad> perDepartment;

  const OpsOverview({
    required this.totalAppointments,
    required this.activeQueueEntries,
    required this.avgWaitMinutes,
    required this.noShowRate30d,
    required this.upcoming7d,
    required this.byStatus,
    required this.perDepartment,
  });

  factory OpsOverview.fromJson(Map<String, dynamic> json) {
    final statusMap = <String, int>{};
    final rawStatus = json['by_status'];
    if (rawStatus is Map) {
      rawStatus.forEach((key, value) {
        statusMap[key.toString()] = _asInt(value);
      });
    }
    final depts = <DeptLoad>[];
    final rawDepts = json['per_department'];
    if (rawDepts is List) {
      depts.addAll(
        rawDepts.whereType<Map>().map(
          (item) => DeptLoad.fromJson(Map<String, dynamic>.from(item)),
        ),
      );
    }
    return OpsOverview(
      totalAppointments: _asInt(json['total_appointments']),
      activeQueueEntries: _asInt(json['active_queue_entries']),
      avgWaitMinutes: _asDouble(
        json['avg_wait_minutes_today'] ?? json['avg_wait_minutes'],
      ),
      noShowRate30d: _asDouble(json['no_show_rate_30d']),
      upcoming7d: _asInt(json['upcoming_7d']),
      byStatus: statusMap,
      perDepartment: depts,
    );
  }
}

class WaitingRow {
  final String departmentName;
  final double? avgWaitMinutes;
  final double? avgDelayMinutes;
  final double? avgConsultationMinutes;
  final double? noShowRate;
  final int appointments;

  const WaitingRow({
    required this.departmentName,
    required this.avgWaitMinutes,
    required this.avgDelayMinutes,
    required this.avgConsultationMinutes,
    required this.noShowRate,
    required this.appointments,
  });

  factory WaitingRow.fromJson(Map<String, dynamic> json) {
    return WaitingRow(
      departmentName: json['department_name']?.toString() ?? '',
      avgWaitMinutes: _asDouble(json['avg_wait_minutes']),
      avgDelayMinutes: _asDouble(json['avg_delay_minutes']),
      avgConsultationMinutes: _asDouble(json['avg_consultation_minutes']),
      noShowRate: _asDouble(json['no_show_rate']),
      appointments: _asInt(json['appointments']),
    );
  }
}

class BottleneckRow {
  final String departmentName;
  final Map<String, dynamic> metrics;
  final List<String> findings;

  const BottleneckRow({
    required this.departmentName,
    required this.metrics,
    required this.findings,
  });

  factory BottleneckRow.fromJson(Map<String, dynamic> json) {
    final findings = <String>[];
    final raw = json['findings'];
    if (raw is List) {
      findings.addAll(raw.map((item) => item.toString()));
    }
    return BottleneckRow(
      departmentName: json['department_name']?.toString() ?? '',
      metrics: json['metrics'] is Map
          ? Map<String, dynamic>.from(json['metrics'])
          : const {},
      findings: findings,
    );
  }
}

class DoctorUtilizationRow {
  final String doctorName;
  final String departmentName;
  final int bookedSlots;
  final int capacitySlots;
  final double? utilization;

  const DoctorUtilizationRow({
    required this.doctorName,
    required this.departmentName,
    required this.bookedSlots,
    required this.capacitySlots,
    required this.utilization,
  });

  factory DoctorUtilizationRow.fromJson(Map<String, dynamic> json) {
    return DoctorUtilizationRow(
      doctorName: json['doctor_name']?.toString() ?? '',
      departmentName: json['department_name']?.toString() ?? '',
      bookedSlots: _asInt(json['booked_slots']),
      capacitySlots: _asInt(json['capacity_slots']),
      utilization: _asDouble(json['utilization']),
    );
  }
}

class QueueSnapshot {
  final String departmentName;
  final int waiting;
  final int called;
  final int inService;
  final int completed;

  const QueueSnapshot({
    required this.departmentName,
    required this.waiting,
    required this.called,
    required this.inService,
    required this.completed,
  });

  int get active => waiting + called + inService;

  factory QueueSnapshot.fromJson(Map<String, dynamic> json) {
    final department = json['department'];
    final name = department is Map
        ? department['name']?.toString() ?? ''
        : department?.toString() ?? '';
    var waiting = 0;
    var called = 0;
    var inService = 0;
    var completed = 0;
    final entries = json['entries'];
    if (entries is List) {
      for (final entry in entries.whereType<Map>()) {
        switch (entry['status']?.toString()) {
          case 'WAITING':
            waiting++;
          case 'CALLED':
            called++;
          case 'IN_SERVICE':
            inService++;
          case 'DONE':
          case 'COMPLETED':
            completed++;
        }
      }
    }
    return QueueSnapshot(
      departmentName: name,
      waiting: waiting,
      called: called,
      inService: inService,
      completed: completed,
    );
  }
}

class OpsAnalyticsState {
  final OpsOverview? overview;
  final List<WaitingRow> waiting;
  final List<BottleneckRow> bottlenecks;
  final List<DoctorUtilizationRow> utilization;
  final List<QueueSnapshot> queues;
  final bool isLoading;
  final String? error;
  final DateTime? lastUpdated;

  const OpsAnalyticsState({
    this.overview,
    this.waiting = const [],
    this.bottlenecks = const [],
    this.utilization = const [],
    this.queues = const [],
    this.isLoading = false,
    this.error,
    this.lastUpdated,
  });

  OpsAnalyticsState copyWith({
    OpsOverview? overview,
    List<WaitingRow>? waiting,
    List<BottleneckRow>? bottlenecks,
    List<DoctorUtilizationRow>? utilization,
    List<QueueSnapshot>? queues,
    bool? isLoading,
    String? error,
    DateTime? lastUpdated,
    bool clearError = false,
  }) {
    return OpsAnalyticsState(
      overview: overview ?? this.overview,
      waiting: waiting ?? this.waiting,
      bottlenecks: bottlenecks ?? this.bottlenecks,
      utilization: utilization ?? this.utilization,
      queues: queues ?? this.queues,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

class OpsAnalyticsNotifier extends StateNotifier<OpsAnalyticsState> {
  OpsAnalyticsNotifier() : super(const OpsAnalyticsState());

  final ApiClient _api = ApiClient();

  Future<void> refresh() async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final token = await _api.getToken();
      if (token == null || token.isEmpty) {
        state = state.copyWith(
          isLoading: false,
          error: 'سجّل الدخول لعرض بيانات العمليات الحقيقية.',
        );
        return;
      }

      final results = await Future.wait<dynamic>([
        _get(ApiEndpoints.analyticsOverview),
        _get(ApiEndpoints.analyticsWaitingTime, {'days': 14}),
        _get(ApiEndpoints.analyticsBottlenecks, {'days': 14}),
        _get(ApiEndpoints.analyticsUtilization, {'days': 14}),
        _get(ApiEndpoints.queues),
      ]);

      final overview = results[0];
      final waiting = results[1];
      final bottlenecks = results[2];
      final utilization = results[3];
      final queues = results[4];

      final waitingRows = waiting is List
          ? waiting
                .whereType<Map>()
                .map((e) => WaitingRow.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : <WaitingRow>[];

      final bottleneckRows =
          bottlenecks is Map && bottlenecks['bottlenecks'] is List
          ? (bottlenecks['bottlenecks'] as List)
                .whereType<Map>()
                .map(
                  (e) => BottleneckRow.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : <BottleneckRow>[];

      final utilizationRows = utilization is List
          ? utilization
                .whereType<Map>()
                .map(
                  (e) => DoctorUtilizationRow.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : <DoctorUtilizationRow>[];

      final queueRows = queues is List
          ? queues
                .whereType<Map>()
                .map(
                  (e) => QueueSnapshot.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
          : <QueueSnapshot>[];

      final hasAnyData =
          overview is Map ||
          waitingRows.isNotEmpty ||
          bottleneckRows.isNotEmpty ||
          utilizationRows.isNotEmpty ||
          queueRows.isNotEmpty;

      state = OpsAnalyticsState(
        overview: overview is Map
            ? OpsOverview.fromJson(Map<String, dynamic>.from(overview))
            : state.overview,
        waiting: waitingRows,
        bottlenecks: bottleneckRows,
        utilization: utilizationRows,
        queues: queueRows,
        isLoading: false,
        error: hasAnyData
            ? null
            : 'لا توجد بيانات تشغيلية متاحة لهذا الحساب بعد.',
        lastUpdated: DateTime.now(),
      );
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'تعذر تحميل بيانات العمليات. تحقق من اتصال الخادم.',
      );
    }
  }

  Future<dynamic> _get(String path, [Map<String, dynamic>? query]) async {
    try {
      final response = await _api.dio.get(path, queryParameters: query);
      final body = response.data;
      if (body is Map && body['data'] != null) return body['data'];
      return body;
    } catch (_) {
      return null;
    }
  }
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double? _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value == null) return null;
  return double.tryParse(value.toString());
}

final opsAnalyticsProvider =
    StateNotifierProvider<OpsAnalyticsNotifier, OpsAnalyticsState>((ref) {
      return OpsAnalyticsNotifier();
    });
