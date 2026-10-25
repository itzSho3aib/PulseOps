import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';

class PatientSummary {
  final String id;
  final String userId;
  final String name;
  final String email;
  final String phone;

  const PatientSummary({
    required this.id,
    required this.userId,
    required this.name,
    required this.email,
    required this.phone,
  });

  factory PatientSummary.fromJson(Map<String, dynamic> json) {
    return PatientSummary(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
    );
  }
}

/// Real staff-side patient lookup used when booking an appointment on behalf
/// of a patient. Requires the `patients:read` permission on the backend.
final patientSearchProvider = FutureProvider.autoDispose
    .family<List<PatientSummary>, String>((ref, query) async {
      final term = query.trim();
      if (term.length < 2) return const [];
      final response = await ApiClient().dio.get(
        ApiEndpoints.patients,
        queryParameters: {'search': term, 'page_size': 20},
      );
      final body = response.data;
      final data = body is Map && body['data'] != null ? body['data'] : body;
      final items = data is Map ? data['items'] : data;
      if (items is! List) return const [];
      return items
          .whereType<Map>()
          .map(
            (item) => PatientSummary.fromJson(Map<String, dynamic>.from(item)),
          )
          .where((patient) => patient.id.isNotEmpty)
          .toList();
    });
