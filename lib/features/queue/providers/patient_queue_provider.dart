import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';

class PatientQueueStatus {
  final String ticketNumber;
  final String status;
  final int? position;
  final int? peopleAhead;
  final int? estimatedWaitMinutes;
  final int? waitingElapsedMinutes;
  final String departmentName;
  final String doctorName;
  final String? stateLabel;
  final String? waitExplanation;
  final String? appointmentDate;
  final String? appointmentTime;
  final String? queueDate;
  final bool? isReservedFlag;
  final bool? isFutureAppointment;
  final DateTime? arrivalTime;
  final int? timeUntilAppointmentMinutes;

  const PatientQueueStatus({
    required this.ticketNumber,
    required this.status,
    required this.position,
    required this.peopleAhead,
    required this.estimatedWaitMinutes,
    required this.waitingElapsedMinutes,
    required this.departmentName,
    required this.doctorName,
    required this.stateLabel,
    required this.waitExplanation,
    this.appointmentDate,
    this.appointmentTime,
    this.queueDate,
    this.isReservedFlag,
    this.isFutureAppointment,
    this.arrivalTime,
    this.timeUntilAppointmentMinutes,
  });

  factory PatientQueueStatus.fromJson(Map<String, dynamic> json) {
    final department = json['department'];
    final doctor = json['doctor'];
    return PatientQueueStatus(
      ticketNumber: json['ticket_number']?.toString() ?? '',
      status: json['status']?.toString() ?? 'WAITING',
      position: _asInt(json['position']),
      peopleAhead: _asInt(json['people_ahead']),
      estimatedWaitMinutes: _asInt(json['estimated_wait_minutes']),
      waitingElapsedMinutes: _asInt(json['waiting_elapsed_minutes']),
      departmentName: department is Map
          ? department['name']?.toString() ?? ''
          : '',
      doctorName: doctor is Map ? doctor['name']?.toString() ?? '' : '',
      stateLabel: json['queue_state_label']?.toString(),
      waitExplanation: json['wait_explanation']?.toString(),
      appointmentDate: json['appointment_date']?.toString(),
      appointmentTime: json['appointment_time']?.toString(),
      queueDate: json['date']?.toString(),
      isReservedFlag: json['is_reserved'] == true,
      isFutureAppointment: json['is_future_appointment'] == true,
      arrivalTime: _parseArrivalTime(json),
      timeUntilAppointmentMinutes: _asInt(
        json['time_until_appointment_minutes'],
      ),
    );
  }

  bool get isActive =>
      status == 'WAITING' || status == 'CALLED' || status == 'IN_SERVICE';

  /// Ticket was assigned online at booking time but is not part of the live
  /// staff queue until the patient confirms attendance with the QR pass.
  bool get isReserved => status == 'RESERVED' || isReservedFlag == true;

  /// The backend may return a full ISO timestamp or a time-only value such as
  /// `10:12:00`. Combine the latter with the queue/appointment date so the
  /// journey card can show a real arrival time instead of a hardcoded one.
  static DateTime? _parseArrivalTime(Map<String, dynamic> json) {
    final raw = json['arrival_time']?.toString().trim() ?? '';
    if (raw.isEmpty) return null;
    final direct = DateTime.tryParse(raw);
    if (direct != null) return direct;
    final date =
        json['date']?.toString() ??
        json['appointment_date']?.toString() ??
        '';
    if (date.isEmpty) return null;
    return DateTime.tryParse('${date}T$raw') ??
        DateTime.tryParse('$date $raw');
  }

  static int? _asInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}

/// Real patient queue entry from `/queues/mine`.
///
/// Returns `null` when the patient has not checked in yet. No ticket is ever
/// fabricated on the client.
final patientQueueProvider = FutureProvider.autoDispose<PatientQueueStatus?>((
  ref,
) async {
  final response = await ApiClient().dio.get(ApiEndpoints.myQueue);
  final body = response.data;
  if (body is! Map || body['success'] != true) return null;
  final data = body['data'];
  if (data is! Map) return null;
  return PatientQueueStatus.fromJson(Map<String, dynamic>.from(data));
});
