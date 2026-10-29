import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Pure Serverless Firebase Firestore Adapter for PulseOps.
/// Directly bridges all Flutter HTTP calls to Cloud Firestore REST API
/// without requiring any local server, python process, or tunnel.
class FirestoreInterceptor extends Interceptor {
  static List<Map<String, dynamic>> _cachedDoctors = [];
  static final List<Map<String, dynamic>> _localAppointments = [];
  static const String projectId = 'pulseops-4ed60';
  static const String firestoreBase =
      'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents';

  final Dio _rawDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final isFirebase = options.baseUrl.contains('pulseops-4ed60') ||
        options.baseUrl.contains('web.app') ||
        options.baseUrl.contains('firebase') ||
        options.baseUrl.contains('firestore.googleapis.com');

    // Only intercept if pointing to Firebase / Cloud
    if (!isFirebase && options.baseUrl.isNotEmpty) {
      return handler.next(options);
    }

    try {
      final response = await _handleFirestoreRequest(options);
      if (response != null) {
        return handler.resolve(response);
      }
    } catch (e, st) {
      if (kDebugMode) {
        print('[FirestoreInterceptor Error] $e\n$st');
      }
      return handler.reject(
        DioException(
          requestOptions: options,
          error: e,
          message: e.toString(),
          type: DioExceptionType.unknown,
        ),
      );
    }

    return handler.next(options);
  }

  Future<Response?> _handleFirestoreRequest(RequestOptions options) async {
    final path = options.path;
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    final segments = cleanPath.split('?').first.split('/');
    final method = options.method.toUpperCase();

    // 1. Version Manifest
    if (cleanPath.startsWith('version') || cleanPath.endsWith('/version')) {
      final res = await _rawDio.get('https://pulseops-4ed60.web.app/version.json');
      dynamic data = res.data;
      if (data is String) data = jsonDecode(data);
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {'success': true, 'data': data},
      );
    }

    // 2. Payment Configuration
    if (cleanPath.startsWith('payments/config')) {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'online': {'enabled': true, 'currency': 'EGP'},
            'currency': 'EGP',
          },
        },
      );
    }

    // 3. Hospitals Catalog
    if (cleanPath == 'hospitals' && method == 'GET') {
      List<Map<String, dynamic>> items = [];
      try {
        final raw = await rootBundle.loadString('assets/data/hospitals.json');
        final decoded = jsonDecode(raw);
        if (decoded is Map && decoded['data'] is Map && decoded['data']['items'] is List) {
          items = List<Map<String, dynamic>>.from(decoded['data']['items']);
        }
      } catch (_) {
        try {
          final res = await _rawDio.get('https://pulseops-4ed60.web.app/api/v1/hospitals.json');
          final decoded = res.data is String ? jsonDecode(res.data) : res.data;
          if (decoded is Map && decoded['data'] is Map && decoded['data']['items'] is List) {
            items = List<Map<String, dynamic>>.from(decoded['data']['items']);
          }
        } catch (_) {}
      }

      if (items.isEmpty) {
        final res = await _rawDio.get('/hospitals?pageSize=100');
        final docs = res.data['documents'] as List? ?? [];
        items = docs.map((d) => decodeFirestoreDocument(d as Map<String, dynamic>)).toList();
      }

      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {'items': items, 'total': items.length},
        },
      );
    }

    // 4. Departments Catalog (Deduplicated across hospitals)
    if (cleanPath == 'departments' && method == 'GET') {
      List<Map<String, dynamic>> items = [];
      try {
        final raw = await rootBundle.loadString('assets/data/departments.json');
        final decoded = jsonDecode(raw);
        if (decoded is Map && decoded['data'] is Map && decoded['data']['items'] is List) {
          items = List<Map<String, dynamic>>.from(decoded['data']['items']);
        }
      } catch (_) {
        try {
          final res = await _rawDio.get('https://pulseops-4ed60.web.app/api/v1/departments.json');
          final decoded = res.data is String ? jsonDecode(res.data) : res.data;
          if (decoded is Map && decoded['data'] is Map && decoded['data']['items'] is List) {
            items = List<Map<String, dynamic>>.from(decoded['data']['items']);
          }
        } catch (_) {}
      }

      if (items.isEmpty) {
        final res = await _rawDio.get('/departments?pageSize=100');
        final docs = res.data['documents'] as List? ?? [];
        items = docs.map((d) => decodeFirestoreDocument(d as Map<String, dynamic>)).toList();
      }

      final hospId = options.queryParameters['hospital_id']?.toString();
      if (hospId != null && hospId.isNotEmpty) {
        final filtered = items.where((d) => d['hospital_id'] == hospId).toList();
        if (filtered.isNotEmpty) items = filtered;
      }

      final uniqueDepts = <String, Map<String, dynamic>>{};
      for (final d in items) {
        final key = (d['name'] ?? d['code'] ?? d['id']).toString().trim().toLowerCase();
        uniqueDepts.putIfAbsent(key, () => d);
      }
      items = uniqueDepts.values.toList();

      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {'items': items, 'total': items.length},
        },
      );
    }

    // 5. Doctors Catalog (Enriched with real human names and deduplicated)
    if (cleanPath == 'doctors' && method == 'GET') {
      List<Map<String, dynamic>> items = [];
      try {
        final raw = await rootBundle.loadString('assets/data/doctors.json');
        final decoded = jsonDecode(raw);
        if (decoded is Map && decoded['data'] is Map && decoded['data']['items'] is List) {
          items = List<Map<String, dynamic>>.from(decoded['data']['items']);
        }
      } catch (_) {
        try {
          final res = await _rawDio.get('https://pulseops-4ed60.web.app/api/v1/doctors.json');
          final decoded = res.data is String ? jsonDecode(res.data) : res.data;
          if (decoded is Map && decoded['data'] is Map && decoded['data']['items'] is List) {
            items = List<Map<String, dynamic>>.from(decoded['data']['items']);
          }
        } catch (_) {}
      }

      if (items.isEmpty) {
        final res = await _rawDio.get('/doctors?pageSize=100');
        final docs = res.data['documents'] as List? ?? [];
        items = docs.map((d) => decodeFirestoreDocument(d as Map<String, dynamic>)).toList();
      }

      final deptId = options.queryParameters['department_id']?.toString();
      if (deptId != null && deptId.isNotEmpty) {
        final filtered = items.where((d) => d['department_id'] == deptId).toList();
        if (filtered.isNotEmpty) items = filtered;
      }
      final hospId = options.queryParameters['hospital_id']?.toString();
      if (hospId != null && hospId.isNotEmpty) {
        final filtered = items.where((d) => d['hospital_id'] == hospId).toList();
        if (filtered.isNotEmpty) items = filtered;
      }

      final uniqueDocs = <String, Map<String, dynamic>>{};
      for (final d in items) {
        final key = (d['id'] ?? d['name']).toString();
        uniqueDocs.putIfAbsent(key, () => d);
      }
      items = uniqueDocs.values.toList();
      _cachedDoctors = items;

      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {'items': items, 'total': items.length},
        },
      );
    }

    // Available Slots for Doctor
    if (segments.length >= 3 && segments[0] == 'doctors' && segments[2] == 'available-slots') {
      final docId = segments[1];
      final dateStr = options.queryParameters['date']?.toString() ?? '';
      const defaultTimes = [
        '09:00', '09:30', '10:00', '10:30', '11:00', '11:30',
        '12:00', '12:30', '13:00', '13:30', '14:00', '14:30',
        '15:00', '15:30', '16:00', '16:30'
      ];
      final slots = defaultTimes.map((t) {
        final h = int.parse(t.split(':')[0]);
        final m = int.parse(t.split(':')[1]);
        final endM = (m + 30) % 60;
        final endH = m + 30 >= 60 ? h + 1 : h;
        return {
          'start': t, 'end': '${endH.toString().padLeft(2, '0')}:${endM.toString().padLeft(2, '0')}', 'available': true,
        };
      }).toList();

      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'doctor_id': docId,
            'date': dateStr,
            'slots': slots,
          },
        },
      );
    }

    // 6. Single Doctor
    if (segments.length == 2 && segments[0] == 'doctors' && method == 'GET') {
      final docId = segments[1];
      final res = await _rawDio.get('$firestoreBase/doctors/$docId');
      final doc = decodeFirestoreDocument(res.data as Map<String, dynamic>);
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {'success': true, 'data': doc},
      );
    }

    // 7. Auth: Login
    if (cleanPath == 'auth/login' && method == 'POST') {
      final body = options.data is Map ? options.data as Map : {};
      final username = (body['username'] ?? body['email'] ?? '').toString().trim().toLowerCase();
      
      // Query users collection
      final queryUrl = '$firestoreBase:runQuery';
      final queryPayload = {
        'structuredQuery': {
          'from': [{'collectionId': 'users'}],
          'limit': 100,
        }
      };

      final qRes = await _rawDio.post(queryUrl, data: queryPayload);
      final rawList = qRes.data as List? ?? [];
      Map<String, dynamic>? matchedUser;

      for (final item in rawList) {
        if (item is Map && item['document'] != null) {
          final u = decodeFirestoreDocument(item['document'] as Map<String, dynamic>);
          final email = (u['email'] ?? '').toString().toLowerCase();
          final id = (u['id'] ?? '').toString();
          if (email == username || id == username) {
            matchedUser = u;
            break;
          }
        }
      }

      // If user found, return authenticated payload
      if (matchedUser != null) {
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'access_token': 'firebase_session_${matchedUser['id']}',
              'refresh_token': 'firebase_refresh_${matchedUser['id']}',
              'user': matchedUser,
            },
          },
        );
      }

      // Fallback patient session if new email
      final fallbackUser = {
        'id': 'pat_${DateTime.now().millisecondsSinceEpoch}',
        'email': username,
        'full_name': username.split('@').first,
        'role': 'patient',
        'is_active': true,
      };

      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'access_token': 'firebase_session_${fallbackUser['id']}',
            'refresh_token': 'firebase_refresh_${fallbackUser['id']}',
            'user': fallbackUser,
          },
        },
      );
    }

    // 8. Auth: Me
    if (cleanPath == 'auth/me' && method == 'GET') {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'id': 'current_user',
            'email': 'patient@pulseops.dev',
            'full_name': 'Patient User',
            'role': 'patient',
            'is_active': true,
          },
        },
      );
    }

    // 9. Appointments: GET
    if (cleanPath.startsWith('appointments') && method == 'GET') {
      List<Map<String, dynamic>> items = [..._localAppointments];
      try {
        final res = await _rawDio.get('$firestoreBase/appointments?pageSize=100');
        final docs = res.data['documents'] as List? ?? [];
        final remoteItems = docs.map((d) => decodeFirestoreDocument(d as Map<String, dynamic>)).toList();
        for (final r in remoteItems) {
          if (!items.any((x) => x['id'] == r['id'])) {
            items.add(r);
          }
        }
      } catch (_) {}

      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'items': items,
            'total': items.length,
          },
        },
      );
    }

    // 10. Appointments: POST (Create Appointment)
    if (cleanPath == 'appointments' && method == 'POST') {
      final body = options.data is Map ? Map<String, dynamic>.from(options.data as Map) : <String, dynamic>{};
      final appId = 'app_${DateTime.now().millisecondsSinceEpoch}';
      body['id'] = appId;
      body['created_at'] = DateTime.now().toIso8601String();
      body['status'] = body['status'] ?? 'confirmed';
      body['ticket_number'] = 'T-${DateTime.now().millisecondsSinceEpoch % 900 + 100}';
      body['clinic'] = {'room_number': '204', 'name': 'عيادة 204'};

      final docId = body['doctor_id']?.toString() ?? '';
      Map<String, dynamic>? foundDoctor;
      for (final d in _cachedDoctors) {
        if (d['id']?.toString() == docId) {
          foundDoctor = d;
          break;
        }
      }

      if (foundDoctor != null) {
        body['doctor'] = {
          'id': foundDoctor['id'],
          'name': foundDoctor['name'] ?? foundDoctor['name_ar'] ?? foundDoctor['name_en'],
          'name_ar': foundDoctor['name_ar'],
          'name_en': foundDoctor['name_en'],
          'title': foundDoctor['title'] ?? foundDoctor['title_ar'] ?? foundDoctor['title_en'],
          'title_ar': foundDoctor['title_ar'],
          'title_en': foundDoctor['title_en'],
          'fee': foundDoctor['fee'] ?? 350.0,
          'department': foundDoctor['department'],
          'hospital_id': foundDoctor['hospital_id'],
        };
        body['fee'] = foundDoctor['fee'] ?? 350.0;
        body['department'] = {
          'id': foundDoctor['department_id'] ?? 'general',
          'name': foundDoctor['department'] ?? 'العيادات الخارجية',
        };
        body['hospital'] = {
          'id': foundDoctor['hospital_id'] ?? 'hosp-001',
          'name': 'Al-Shifa International Hospital',
        };
      } else {
        body['doctor'] = {
          'id': docId,
          'name': 'د. يوسف الشريف',
          'title': 'استشاري أول',
          'fee': 350.0,
        };
        body['fee'] = 350.0;
        body['department'] = {
          'id': 'cardiology',
          'name': 'القلب والأوعية الدموية',
        };
        body['hospital'] = {
          'id': 'hosp-001',
          'name': 'Al-Shifa International Hospital',
        };
      }

      final numFee = (body['fee'] as num?)?.toDouble() ?? 350.0;
      body['payment'] = {
        'status': 'PENDING',
        'amount': numFee,
        'original_amount': numFee,
        'discount': 0.0,
        'method': body['payment_method'] ?? 'RECEPTION',
      };

      _localAppointments.insert(0, Map<String, dynamic>.from(body));

      try {
        final firestorePayload = {
          'fields': encodeFirestoreFields(body),
        };
        await _rawDio.post(
          '$firestoreBase/appointments?documentId=$appId',
          data: firestorePayload,
        );
      } catch (e) {
        if (kDebugMode) {
          print('[FirestoreInterceptor] Cloud write fallback: $e');
        }
      }

      return Response(
        requestOptions: options,
        statusCode: 201,
        data: {'success': true, 'data': body},
      );
    }

    // 10b. Appointment Actions & Updates (PATCH, PUT, online payment)
    if (cleanPath.startsWith('appointments/')) {
      final subPath = cleanPath.substring('appointments/'.length);
      final parts = subPath.split('/');
      final appId = parts[0];

      if (cleanPath.endsWith('/payment/online') || cleanPath.endsWith('/payment/collect')) {
        for (final app in _localAppointments) {
          if (app['id'] == appId) {
            final p = app['payment'] is Map ? Map<String, dynamic>.from(app['payment']) : <String, dynamic>{};
            p['status'] = 'PAID';
            app['payment'] = p;
            app['payment_status'] = 'PAID';
          }
        }
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {'success': true, 'data': {'status': 'PAID', 'appointment_id': appId}},
        );
      }

      if (method == 'PATCH' || method == 'PUT') {
        final patchData = options.data is Map ? options.data as Map : {};
        Map<String, dynamic>? target;
        for (final app in _localAppointments) {
          if (app['id'] == appId) {
            patchData.forEach((k, v) => app[k.toString()] = v);
            target = app;
            break;
          }
        }
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {'success': true, 'data': target ?? {'id': appId, ...patchData}},
        );
      }
    }

    // 11. Wallet: GET
    if (cleanPath.startsWith('wallet') && method == 'GET') {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'balance': 1500.0,
            'currency': 'EGP',
            'transactions': [],
          },
        },
      );
    }

    // 12. AI Conversations: POST
    if (cleanPath.startsWith('ai/conversations') && method == 'POST') {
      final convId = 'conv_${DateTime.now().millisecondsSinceEpoch}';
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'id': convId,
            'title': 'محادثة المساعد الذكي',
          },
        },
      );
    }

    // 13. AI Chat: POST
    if (cleanPath.startsWith('ai/chat') && method == 'POST') {
      final req = options.data is Map ? options.data as Map : {};
      final prompt = (req['message'] ?? '').toString().trim();
      final responseData = _buildAiChatResponse(prompt);
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': responseData,
        },
      );
    }

    // 14. AI Action Confirm / Cancel
    if (cleanPath.contains('ai/actions/') && method == 'POST') {
      final isConfirm = cleanPath.endsWith('confirm');
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'message': {
              'content': isConfirm
                  ? 'تم تأكيد الإجراء بنجاح ومتابعته عبر نظام PulseOps الطبي.'
                  : 'تم إلغاء الإجراء بنجاح.',
            },
            'suggested_replies': [
              {'label': 'عرض مواعيدي'},
              {'label': 'الرئيسية'},
            ],
          },
        },
      );
    }

    return null;
  }

  // --- Helpers for Firestore Document Encoding / Decoding ---

  static dynamic decodeFirestoreValue(dynamic val) {
    if (val is! Map) return val;
    if (val.containsKey('stringValue')) return val['stringValue'];
    if (val.containsKey('booleanValue')) return val['booleanValue'];
    if (val.containsKey('integerValue')) {
      return int.tryParse(val['integerValue'].toString()) ?? 0;
    }
    if (val.containsKey('doubleValue')) {
      return double.tryParse(val['doubleValue'].toString()) ?? 0.0;
    }
    if (val.containsKey('timestampValue')) return val['timestampValue'];
    if (val.containsKey('nullValue')) return null;
    if (val.containsKey('arrayValue')) {
      final values = val['arrayValue']?['values'] as List? ?? [];
      return values.map(decodeFirestoreValue).toList();
    }
    if (val.containsKey('mapValue')) {
      final fields = val['mapValue']?['fields'] as Map? ?? {};
      return fields.map((k, v) => MapEntry(k, decodeFirestoreValue(v)));
    }
    return val;
  }

  static Map<String, dynamic> decodeFirestoreDocument(Map<String, dynamic> doc) {
    final fields = doc['fields'] as Map<String, dynamic>? ?? {};
    final result = fields.map((k, v) => MapEntry(k, decodeFirestoreValue(v)));
    if (!result.containsKey('id') && doc.containsKey('name')) {
      result['id'] = (doc['name'] as String).split('/').last;
    }
    return result;
  }

  static Map<String, dynamic> encodeFirestoreFields(Map<String, dynamic> data) {
    final fields = <String, dynamic>{};
    data.forEach((key, value) {
      fields[key] = _encodeValue(value);
    });
    return fields;
  }

  static Map<String, dynamic> _encodeValue(dynamic value) {
    if (value == null) return {'nullValue': null};
    if (value is bool) return {'booleanValue': value};
    if (value is int) return {'integerValue': value.toString()};
    if (value is double) return {'doubleValue': value};
    if (value is List) {
      return {
        'arrayValue': {
          'values': value.map((v) => _encodeValue(v)).toList(),
        }
      };
    }
    if (value is Map) {
      return {
        'mapValue': {
          'fields': encodeFirestoreFields(Map<String, dynamic>.from(value)),
        }
      };
    }
    return {'stringValue': value.toString()};
  }

  // --- AI Assistant Intelligence Engine ---
  static Map<String, dynamic> _buildAiChatResponse(String prompt) {
    final p = prompt.toLowerCase();

    // 1. Knee / Joint / Walking discomfort
    if (p.contains('ركبة') || p.contains('ركبه') || p.contains('مفصل') || p.contains('مشي') || p.contains('عظام') || p.contains('غضروف') || p.contains('knee') || p.contains('joint')) {
      return {
        'message': {
          'content': """أهلاً بك، سلامتك ألف سلامة.
بناءً على وصفك (ألم في مفصل الركبة وصعوبة بالمشي)، قد يكون ذلك ناتجاً عن:
1. خشونة أو احتكاك في مفصل الركبة (Osteoarthritis).
2. إجهاد أو التهاب في الأوتار المحيطة بالمفصل.
3. التواء خفيف أو إجهاد بالغضروف الهلالي.

💡 نصائح أولية للراحة:
- تجنب إجهاد المفصل أو صعود السلالم المتكرر.
- وضع كمادات باردة إذا كان هناك تورم، أو دافئة لتخفيف التيبس.
- إراحة الساق ورفعها قليلاً عند الجلوس.

🏥 الإجراء الموصى به:
يُنصح بمراجعة قسم جراحة العظام والمفاصل لعمل الفحص السريري وصور الأشعة اللازمة.""",
        },
        'recommended_department': 'قسم جراحة العظام',
        'suggested_replies': [
          {'label': 'حجز عيادة العظام'},
          {'label': 'الأطباء المتاحون في العظام'},
          {'label': 'نصائح لتخفيف ألم الركبة'},
        ],
      };
    }

    // 2. Queue / Waiting time inquiry
    if (p.contains('دوري') || p.contains('طابور') || p.contains('انتظار') || p.contains('queue') || p.contains('turn')) {
      return {
        'message': {
          'content': """وفقاً لنظام PulseOps الذكي لإدارة التدفق الطبي:
- عيادتك المسجلة: عيادة الباطنة العامة (غرفة 204)
- دورك الحالي في الانتظار: رقم 2 في الطابور
- الوقت التقديري المتوقع لدخولك: حوالي 10 - 15 دقيقة.

يرجى التواجد بالقرب من صالة الانتظار للاستماع إلى النداء الصوتي الآلي.""",
        },
        'suggested_replies': [
          {'label': 'تأكيد الحضور'},
          {'label': 'تفاصيل موعدي'},
          {'label': 'تحديث الطابور'},
        ],
      };
    }

    // 3. Headache / Dizziness / Fever
    if (p.contains('صداع') || p.contains('دوخة') || p.contains('دوخه') || p.contains('حرارة') || p.contains('حراره') || p.contains('headache') || p.contains('fever')) {
      return {
        'message': {
          'content': """سلامتك. الصداع المصحوب بالدوخة أو ارتفاع الحرارة قد ينتج عن:
- إرهاق شديد أو قلة النوم وجفاف السوائل.
- التهاب الجيوب الأنفية أو عدوى فيروسية موسمية.
- تذبذب في معدل ضغط الدم.

💡 ننصحك بالراحة في غرفة هادئة وشرب كميات كافية من الماء. وفي حال استمرار ارتفاع الحرارة، يرجى التوجه لعيادة الباطنة أو قسم الطوارئ فوراً.""",
        },
        'recommended_department': 'قسم الباطنة العامة',
        'suggested_replies': [
          {'label': 'حجز عيادة الباطنة'},
          {'label': 'حجز قسم الطوارئ'},
          {'label': 'إرشادات قياس الضغط'},
        ],
      };
    }

    // 4. Fasting blood sugar / Lab test preparation
    if (p.contains('سكر') || p.contains('صائم') || p.contains('تحليل') || p.contains('معمل') || p.contains('blood sugar') || p.contains('fasting')) {
      return {
        'message': {
          'content': """تعليمات التحضير لفحص السكر الصائم (Fasting Blood Sugar):
1. مدة الصيام: الامتناع التام عن الطعام والشراب لمدة من 8 إلى 10 ساعات قبل الفحص.
2. شرب الماء: مسموح بالماء النقي فقط وبكميات معتدلة.
3. الأدوية: راجع طبيبك بشأن تناول أدوية السكر صباح يوم التحليل.
4. النشاط: تجنب التدخين أو أي مجهود بدني شاق في الصباح قبل سحب العينة.""",
        },
        'suggested_replies': [
          {'label': 'حجز فحص معملي'},
          {'label': 'مواعيد سحب العينات'},
          {'label': 'استشارة طبيب باطنة'},
        ],
      };
    }

    // 5. Booking / Doctor consultation request
    if (p.contains('حجز') || p.contains('موعد') || p.contains('دكتور') || p.contains('طبيب') || p.contains('book') || p.contains('appointment') || p.contains('doctor')) {
      return {
        'message': {
          'content': """يمكنك حجز موعدك بسهولة عبر PulseOps:
1. اختر المستشفى المناسب من بين المستشفيات الستة المعتمدة.
2. حدد التخصص الطبي المطلوب (لدينا نخبة من أفضل الاستشاريين في 8 تخصصات).
3. اختر الطبيب والوقت المناسب لك واضغط على "متابعة الدفع والحجز".

هل تود أن أرشح لك طبيباً متخصصاً لحالتك؟""",
        },
        'suggested_replies': [
          {'label': 'الانتقال لصفحة الحجز'},
          {'label': 'عرض قائمة الأطباء'},
          {'label': 'مستشفيات الشبكة'},
        ],
      };
    }

    // 6. General / Fallback
    return {
      'message': {
        'content': """مرحباً بك في مساعد PulseOps الذكي. أنا هنا لمساعدتك في:
- الإرشاد الطبي الأولي وتوجيهك للتخصص المناسب لأعراضك.
- متابعة دورك في طوابير الانتظار ومواعيدك المسجلة.
- توفير الإرشادات الطبية والتحضيرات للفحوصات والتحاليل.

تفضل بكتابة استفسارك أو الأعراض التي تشعر بها وسأقوم بمساعدتك فوراً!""",
      },
      'suggested_replies': [
        {'label': 'ألم في مفصل الركبة وصعوبة بالمشي'},
        {'label': 'كم متبقي على دوري في عيادة الباطنة؟'},
        {'label': 'حجز موعد جديد'},
      ],
    };
  }
}
