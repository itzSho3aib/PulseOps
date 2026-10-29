import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/appointment_model.dart';
import '../models/hospital_model.dart';

class DoctorsDirectoryState {
  final List<DoctorModel> doctors;
  final List<HospitalModel> hospitals;
  final bool isLoading;
  final String? error;

  const DoctorsDirectoryState({
    this.doctors = const [],
    this.hospitals = const [],
    this.isLoading = false,
    this.error,
  });

  DoctorsDirectoryState copyWith({
    List<DoctorModel>? doctors,
    List<HospitalModel>? hospitals,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return DoctorsDirectoryState(
      doctors: doctors ?? this.doctors,
      hospitals: hospitals ?? this.hospitals,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Loads the public doctor directory across every active hospital. The
/// appointment booking provider remains scoped to one hospital, which is the
/// correct context for schedules and slots.
class DoctorsDirectoryNotifier extends StateNotifier<DoctorsDirectoryState> {
  DoctorsDirectoryNotifier() : super(const DoctorsDirectoryState()) {
    load();
  }

  final ApiClient _api = ApiClient();

  Future<void> load() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final responses = await Future.wait([
        _api.dio.get(ApiEndpoints.doctors, queryParameters: {'page_size': 200}),
        _api.dio.get(
          ApiEndpoints.hospitals,
          queryParameters: {'page_size': 200},
        ),
      ]);

      final doctors = _items(responses[0].data)
          .map((item) => DoctorModel.fromJson(Map<String, dynamic>.from(item)))
          .where((doctor) => doctor.id.isNotEmpty)
          .toList();

      final hospitals = _items(responses[1].data)
          .map(
            (item) => HospitalModel.fromJson(Map<String, dynamic>.from(item)),
          )
          .where((hospital) => hospital.id.isNotEmpty)
          .toList();

      if (!mounted) return;
      state = state.copyWith(
        doctors: doctors,
        hospitals: hospitals,
        isLoading: false,
      );
    } catch (error) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, error: _errorMessage(error));
    }
  }

  List<Map> _items(dynamic rawBody) {
    dynamic body = rawBody;
    if (body is String && body.trim().startsWith('{')) {
      try {
        body = jsonDecode(body);
      } catch (_) {}
    }
    final data = body is Map && body['data'] != null ? body['data'] : body;
    final raw = data is Map ? data['items'] : data;
    return raw is List ? raw.whereType<Map>().toList() : const [];
  }

  String _errorMessage(Object error) {
    if (error is DioException) {
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout) {
        return 'تعذر الاتصال بخادم PulseOps. تحقق من الاتصال ثم أعد المحاولة.';
      }
      final data = error.response?.data;
      if (data is Map) {
        final nested = data['error'];
        if (nested is Map && nested['message'] != null) {
          return nested['message'].toString();
        }
        if (data['detail'] != null) return data['detail'].toString();
      }
    }
    return 'تعذر تحميل دليل الأطباء من الخادم.';
  }
}

final doctorsDirectoryProvider =
    StateNotifierProvider<DoctorsDirectoryNotifier, DoctorsDirectoryState>((
      ref,
    ) {
      return DoctorsDirectoryNotifier();
    });
