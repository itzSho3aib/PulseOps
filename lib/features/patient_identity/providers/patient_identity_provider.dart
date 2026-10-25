import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/patient_barcode.dart';

class PatientIdentityApi {
  final ApiClient _client;

  PatientIdentityApi([ApiClient? client]) : _client = client ?? ApiClient();

  /// Fetches authentic Code 128 barcode from backend and saves to persistent storage.
  /// If offline, uses the authentic cached pass of the logged-in patient.
  Future<PatientBarcode> getMyBarcode() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final response = await _client.dio.get(ApiEndpoints.myBarcode);
      final data = response.data;
      if (data is Map && data['success'] == true && data['data'] is Map) {
        final barcode = PatientBarcode.fromJson(
          Map<String, dynamic>.from(data['data'] as Map),
        );
        await prefs.setString(
          'pulseops_cached_barcode',
          jsonEncode(data['data']),
        );
        return barcode;
      }
    } catch (e) {
      final cachedStr = prefs.getString('pulseops_cached_barcode');
      if (cachedStr != null && cachedStr.isNotEmpty) {
        try {
          final cachedMap = jsonDecode(cachedStr) as Map<String, dynamic>;
          return PatientBarcode.fromJson(cachedMap);
        } catch (_) {}
      }
      rethrow;
    }
    throw StateError('Unable to load the patient barcode.');
  }

  /// Real backend reception barcode lookup. Never simulates fake patients.
  Future<BarcodeLookup> lookupBarcode(String barcode) async {
    final clean = barcode.trim();
    final response = await _client.dio.post(
      ApiEndpoints.barcodeLookup,
      data: {'barcode': clean},
    );
    final data = response.data;
    if (data is Map && data['success'] == true && data['data'] is Map) {
      return BarcodeLookup.fromJson(
        Map<String, dynamic>.from(data['data'] as Map),
      );
    }
    final errorMsg = (data is Map && data['error'] is Map)
        ? data['error']['message']?.toString()
        : null;
    throw StateError(errorMsg ?? 'Barcode lookup failed.');
  }

  /// Real backend check-in execution.
  Future<BarcodeCheckInReceipt> checkIn({
    required String barcode,
    required String appointmentId,
  }) async {
    final response = await _client.dio.post(
      ApiEndpoints.barcodeCheckIn,
      data: {'barcode': barcode.trim(), 'appointment_id': appointmentId},
    );
    final data = response.data;
    if (data is Map && data['success'] == true && data['data'] is Map) {
      return BarcodeCheckInReceipt.fromJson(
        Map<String, dynamic>.from(data['data'] as Map),
      );
    }
    final errorMsg = (data is Map && data['error'] is Map)
        ? data['error']['message']?.toString()
        : null;
    throw StateError(errorMsg ?? 'Barcode check-in failed.');
  }
}

final patientIdentityApiProvider = Provider<PatientIdentityApi>(
  (ref) => PatientIdentityApi(),
);

final patientBarcodeProvider = FutureProvider.autoDispose<PatientBarcode>((
  ref,
) async {
  final api = ref.watch(patientIdentityApiProvider);
  return await api.getMyBarcode();
});
