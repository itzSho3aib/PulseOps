import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/engagement_models.dart';

class EngagementException implements Exception {
  final String message;
  final int? statusCode;

  const EngagementException(this.message, {this.statusCode});

  bool get isInsufficientFunds => statusCode == 402;

  @override
  String toString() => message;
}

dynamic _unwrap(dynamic body) {
  if (body is Map && body.containsKey('data')) return body['data'];
  return body;
}

Never _throwFrom(DioException error) {
  final response = error.response;
  final data = response?.data;
  String message = 'تعذر إتمام العملية. يرجى المحاولة مرة أخرى.';
  if (data is Map) {
    final inner = data['error'] ?? data['detail'] ?? data['message'];
    if (inner is Map) {
      message = inner['message']?.toString() ?? message;
    } else if (inner != null) {
      message = inner.toString();
    }
  }
  throw EngagementException(message, statusCode: response?.statusCode);
}

class EngagementApi {
  final ApiClient _api = ApiClient();

  Future<WalletSummary> wallet() async {
    try {
      final response = await _api.dio.get(ApiEndpoints.wallet);
      return WalletSummary.fromJson(
        Map<String, dynamic>.from(_unwrap(response.data) as Map),
      );
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<WalletSummary> topUp(
    String? userId,
    double amount, {
    String? description,
  }) async {
    try {
      final response = await _api.dio.post(
        ApiEndpoints.walletTopUp,
        data: {
          if (userId != null && userId.isNotEmpty) 'user_id': userId,
          'amount_cents': (amount * 100).round(),
          if (description != null) 'description': description,
        },
      );
      return WalletSummary.fromJson(
        Map<String, dynamic>.from(_unwrap(response.data) as Map),
      );
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<List<ConsultationSession>> consultations({String? mode}) async {
    try {
      final response = await _api.dio.get(
        ApiEndpoints.consultations,
        queryParameters: {
          if (mode != null && mode.isNotEmpty) 'mode': mode,
        },
      );
      final data = _unwrap(response.data);
      if (data is! List) return const [];
      return data
          .whereType<Map>()
          .map(
            (item) =>
                ConsultationSession.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<ConsultationSession> consultation(String id) async {
    try {
      final response = await _api.dio.get(ApiEndpoints.consultation(id));
      return ConsultationSession.fromJson(
        Map<String, dynamic>.from(_unwrap(response.data) as Map),
      );
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<ConsultationSession> startConsultation({
    required String doctorId,
    String? appointmentId,
    String? paymentMethod,
  }) async {
    try {
      final response = await _api.dio.post(
        ApiEndpoints.consultations,
        data: {
          'doctor_id': doctorId,
          if (appointmentId != null) 'appointment_id': appointmentId,
          if (paymentMethod != null) 'payment_method': paymentMethod,
        },
      );
      return ConsultationSession.fromJson(
        Map<String, dynamic>.from(_unwrap(response.data) as Map),
      );
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<ConsultationMessage> sendMessage(String sessionId, String body) async {
    try {
      final response = await _api.dio.post(
        ApiEndpoints.consultationMessages(sessionId),
        data: {'body': body},
      );
      return ConsultationMessage.fromJson(
        Map<String, dynamic>.from(_unwrap(response.data) as Map),
      );
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<ConsultationSession> endConsultation(String sessionId) async {
    try {
      final response = await _api.dio.post(
        ApiEndpoints.consultationEnd(sessionId),
      );
      return ConsultationSession.fromJson(
        Map<String, dynamic>.from(_unwrap(response.data) as Map),
      );
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<List<VitalSigns>> vitals(String appointmentId) async {
    try {
      final response = await _api.dio.get(
        ApiEndpoints.appointmentVitals(appointmentId),
      );
      final data = _unwrap(response.data);
      if (data is! List) return const [];
      return data
          .whereType<Map>()
          .map((item) => VitalSigns.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<VitalSigns> recordVitals({
    required String appointmentId,
    int? systolic,
    int? diastolic,
    int? pulse,
    int? temperatureC,
    int? spo2,
    int? weightG,
    int? heightCm,
    String? notes,
    String? location,
  }) async {
    try {
      final response = await _api.dio.post(
        ApiEndpoints.vitals,
        data: {
          'appointment_id': appointmentId,
          if (systolic != null) 'systolic': systolic,
          if (diastolic != null) 'diastolic': diastolic,
          if (pulse != null) 'pulse': pulse,
          if (temperatureC != null) 'temperature_c': temperatureC,
          if (spo2 != null) 'spo2': spo2,
          if (weightG != null) 'weight_g': weightG,
          if (heightCm != null) 'height_cm': heightCm,
          if (notes != null && notes.isNotEmpty) 'notes': notes,
          if (location != null && location.isNotEmpty) 'location': location,
        },
      );
      return VitalSigns.fromJson(
        Map<String, dynamic>.from(_unwrap(response.data) as Map),
      );
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<JourneyData> journey(String appointmentId) async {
    try {
      final response = await _api.dio.get(
        ApiEndpoints.appointmentJourney(appointmentId),
      );
      return JourneyData.fromJson(
        Map<String, dynamic>.from(_unwrap(response.data) as Map),
      );
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<JourneyEventItem> addJourneyEvent({
    required String appointmentId,
    required String eventType,
    String? location,
    String? note,
  }) async {
    try {
      final response = await _api.dio.post(
        ApiEndpoints.appointmentJourney(appointmentId),
        data: {
          'event_type': eventType,
          if (location != null) 'location': location,
          if (note != null) 'note': note,
        },
      );
      return JourneyEventItem.fromJson(
        Map<String, dynamic>.from(_unwrap(response.data) as Map),
      );
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<RatingData> rateVisit({
    String? appointmentId,
    String? doctorId,
    String? receptionistUserId,
    int? doctorStars,
    int? receptionistStars,
    String? comment,
    String? medicalNote,
    String? adminNote,
  }) async {
    try {
      final response = await _api.dio.post(
        ApiEndpoints.ratings,
        data: {
          if (appointmentId != null) 'appointment_id': appointmentId,
          if (doctorId != null) 'doctor_id': doctorId,
          if (receptionistUserId != null)
            'receptionist_user_id': receptionistUserId,
          if (doctorStars != null) 'doctor_stars': doctorStars,
          if (receptionistStars != null)
            'receptionist_stars': receptionistStars,
          if (comment != null && comment.isNotEmpty) 'comment': comment,
        },
      );
      return RatingData.fromJson(
        Map<String, dynamic>.from(_unwrap(response.data) as Map),
      );
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<Map<String, dynamic>> refundAppointment(
    String appointmentId, {
    String? refundTo,
    String? reason,
  }) async {
    try {
      final response = await _api.dio.post(
        ApiEndpoints.appointmentRefund(appointmentId),
        data: {
          if (refundTo != null && refundTo.isNotEmpty) 'refund_to': refundTo,
          if (reason != null && reason.isNotEmpty) 'reason': reason,
        },
      );
      return Map<String, dynamic>.from(_unwrap(response.data) as Map);
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<DoctorProfileData?> doctorProfile() async {
    try {
      final response = await _api.dio.get(ApiEndpoints.doctorProfile);
      return DoctorProfileData.fromJson(
        Map<String, dynamic>.from(_unwrap(response.data) as Map),
      );
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 403 || status == 404) return null;
      _throwFrom(error);
    }
  }

  Future<DoctorProfileData> updateDoctorProfile({
    int? consultationFeeCents,
    int? chatFeeCents,
    bool? chatEnabled,
  }) async {
    try {
      final response = await _api.dio.put(
        ApiEndpoints.doctorProfile,
        data: {
          if (consultationFeeCents != null)
            'consultation_fee_cents': consultationFeeCents,
          if (chatFeeCents != null) 'chat_fee_cents': chatFeeCents,
          if (chatEnabled != null) 'chat_enabled': chatEnabled,
        },
      );
      return DoctorProfileData.fromJson(
        Map<String, dynamic>.from(_unwrap(response.data) as Map),
      );
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<List<DoctorAffiliation>> affiliations() async {
    try {
      final response = await _api.dio.get(ApiEndpoints.doctorAffiliations);
      final data = _unwrap(response.data);
      if (data is! List) return const [];
      return data
          .whereType<Map>()
          .map(
            (item) =>
                DoctorAffiliation.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 403 || status == 404) return const [];
      _throwFrom(error);
    }
  }

  Future<List<TeamMember>> team({String? hospitalId}) async {
    try {
      final response = await _api.dio.get(
        ApiEndpoints.team,
        queryParameters: {
          if (hospitalId != null && hospitalId.isNotEmpty)
            'hospital_id': hospitalId,
        },
      );
      final data = _unwrap(response.data);
      if (data is! List) return const [];
      return data
          .whereType<Map>()
          .map((item) => TeamMember.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<List<CandidateUser>> teamCandidates(
    String search, {
    String? hospitalId,
  }) async {
    try {
      final response = await _api.dio.get(
        ApiEndpoints.teamCandidates,
        queryParameters: {
          'search': search,
          if (hospitalId != null && hospitalId.isNotEmpty)
            'hospital_id': hospitalId,
        },
      );
      final data = _unwrap(response.data);
      if (data is! List) return const [];
      return data
          .whereType<Map>()
          .map(
            (item) => CandidateUser.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<List<SystemAdminAccount>> systemAdmins() async {
    try {
      final response = await _api.dio.get(ApiEndpoints.teamSystemAdmins);
      final data = _unwrap(response.data);
      if (data is! List) return const [];
      return data
          .whereType<Map>()
          .map(
            (item) =>
                SystemAdminAccount.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 403) return const [];
      _throwFrom(error);
    }
  }

  Future<void> removeSystemAdmin(String userId) async {
    try {
      await _api.dio.delete('${ApiEndpoints.teamSystemAdmins}/$userId');
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<List<SimpleUser>> receptionists() async {
    try {
      final response = await _api.dio.get(ApiEndpoints.teamReceptionists);
      final data = _unwrap(response.data);
      if (data is! List) return const [];
      return data
          .whereType<Map>()
          .map((item) => SimpleUser.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 403) return const [];
      _throwFrom(error);
    }
  }

  Future<Map<String, dynamic>> assignRole({
    required String userId,
    required String role,
    String? hospitalId,
    String? departmentId,
    double? consultationFee,
  }) async {
    try {
      final response = await _api.dio.post(
        ApiEndpoints.teamRoles,
        data: {
          'user_id': userId,
          'role': role,
          if (hospitalId != null && hospitalId.isNotEmpty)
            'hospital_id': hospitalId,
          if (departmentId != null) 'department_id': departmentId,
          if (consultationFee != null)
            'consultation_fee_cents': (consultationFee * 100).round(),
        },
      );
      return Map<String, dynamic>.from(_unwrap(response.data) as Map);
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<void> removeRole(String userId, {String? hospitalId}) async {
    try {
      await _api.dio.delete(
        '${ApiEndpoints.teamRoles}/$userId',
        queryParameters: {
          if (hospitalId != null && hospitalId.isNotEmpty)
            'hospital_id': hospitalId,
        },
      );
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<List<DepartmentOption>> departments(String hospitalId) async {
    try {
      final response = await _api.dio.get(
        ApiEndpoints.departments,
        queryParameters: {'hospital_id': hospitalId},
      );
      final data = _unwrap(response.data);
      if (data is! List) return const [];
      return data
          .whereType<Map>()
          .map(
            (item) =>
                DepartmentOption.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList();
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<OperationsReport> operationsReport(DateTime date) async {
    try {
      final response = await _api.dio.get(
        ApiEndpoints.operationsReport,
        queryParameters: {'date': _dateKey(date)},
      );
      return OperationsReport.fromJson(
        Map<String, dynamic>.from(_unwrap(response.data) as Map),
      );
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  Future<List<int>> operationsReportCsv(DateTime date) async {
    try {
      final response = await _api.dio.get(
        ApiEndpoints.operationsReportCsv,
        queryParameters: {'date': _dateKey(date)},
        options: Options(responseType: ResponseType.bytes),
      );
      final data = response.data;
      if (data is List<int>) return data;
      if (data is List) return data.cast<int>();
      return <int>[];
    } on DioException catch (error) {
      _throwFrom(error);
    }
  }

  static String _dateKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}

final engagementApiProvider = Provider<EngagementApi>((ref) => EngagementApi());

final walletProvider = FutureProvider<WalletSummary>((ref) {
  return ref.watch(engagementApiProvider).wallet();
});

final consultationsProvider = FutureProvider<List<ConsultationSession>>((ref) {
  return ref.watch(engagementApiProvider).consultations();
});

final consultationsByModeProvider =
    FutureProvider.family<List<ConsultationSession>, String?>((ref, mode) {
      return ref.watch(engagementApiProvider).consultations(mode: mode);
    });

final consultationProvider =
    FutureProvider.family<ConsultationSession, String>((ref, id) {
      return ref.watch(engagementApiProvider).consultation(id);
    });

final journeyProvider = FutureProvider.family<JourneyData, String>((ref, id) {
  return ref.watch(engagementApiProvider).journey(id);
});

final vitalsProvider = FutureProvider.family<List<VitalSigns>, String>((
  ref,
  appointmentId,
) {
  return ref.watch(engagementApiProvider).vitals(appointmentId);
});

final doctorProfileProvider = FutureProvider<DoctorProfileData?>((ref) {
  return ref.watch(engagementApiProvider).doctorProfile();
});

final affiliationsProvider = FutureProvider<List<DoctorAffiliation>>((ref) {
  return ref.watch(engagementApiProvider).affiliations();
});

final teamProvider = FutureProvider<List<TeamMember>>((ref) {
  return ref.watch(engagementApiProvider).team();
});

final teamCandidatesProvider =
    FutureProvider.family<List<CandidateUser>, String>((ref, search) {
      return ref.watch(engagementApiProvider).teamCandidates(search.trim());
    });

final adminHospitalsProvider = FutureProvider<List<AdminHospitalOption>>((
  ref,
) async {
  final response = await ref
      .watch(engagementApiProvider)
      ._api
      .dio
      .get(ApiEndpoints.hospitals, queryParameters: {'page_size': 100});
  final body = response.data;
  final data = body is Map && body['data'] != null ? body['data'] : body;
  final raw = data is Map ? data['items'] : data;
  if (raw is! List) return const [];
  return raw
      .whereType<Map>()
      .map(
        (item) => AdminHospitalOption.fromJson(
          Map<String, dynamic>.from(item),
        ),
      )
      .where((hospital) => hospital.id.isNotEmpty)
      .toList();
});

final adminTeamProvider = FutureProvider.family<List<TeamMember>, String>((
  ref,
  hospitalId,
) {
  if (hospitalId.isEmpty) return const [];
  return ref.watch(engagementApiProvider).team(hospitalId: hospitalId);
});

final adminTeamCandidatesProvider =
    FutureProvider.family<List<CandidateUser>, String>((ref, search) {
      if (search.trim().length < 2) return const [];
      return ref
          .watch(engagementApiProvider)
          .teamCandidates(search.trim());
    });

final adminHospitalDepartmentsProvider =
    FutureProvider.family<List<DepartmentOption>, String>((ref, hospitalId) {
      if (hospitalId.isEmpty) return const [];
      return ref.watch(engagementApiProvider).departments(hospitalId);
    });

final systemAdminsProvider = FutureProvider<List<SystemAdminAccount>>((ref) {
  return ref.watch(engagementApiProvider).systemAdmins();
});

final receptionistsProvider = FutureProvider<List<SimpleUser>>((ref) {
  return ref.watch(engagementApiProvider).receptionists();
});

final hospitalDepartmentsProvider =
    FutureProvider<List<DepartmentOption>>((ref) {
      final hospitalId = ref.watch(authProvider).user?.hospitalId ?? '';
      if (hospitalId.isEmpty) return const [];
      return ref.watch(engagementApiProvider).departments(hospitalId);
    });

final operationsReportProvider =
    FutureProvider.family<OperationsReport, DateTime>((ref, date) {
      return ref.watch(engagementApiProvider).operationsReport(date);
    });
