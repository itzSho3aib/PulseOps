import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:dio/dio.dart';
import '../utils/display_name.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pure Serverless Firebase Firestore Adapter for PulseOps.
/// Directly bridges all Flutter HTTP calls to Cloud Firestore REST API
/// without requiring any local server, python process, or tunnel.
class FirestoreInterceptor extends Interceptor {
  static List<Map<String, dynamic>> _cachedDoctors = [];
  static final List<Map<String, dynamic>> _localAppointments = [];
  static double _walletBalance = 1500.0;
  static String _userName = 'سارة أحمد';
  static String _userEmail = 'patient.sara@pulseops.dev';
  static String _userPhone = '+20 10 1234 5678';
  static String _userBloodType = 'A+';
  static String _userGender = 'أنثى';
  static String _userEmergency = '+20 10 9876 5432';
  static String _userId = 'pat_current';
  static String _userRole = 'patient';
  static final List<Map<String, dynamic>> _walletTransactions = [
    {
      'id': 'tx_init_1',
      'direction': 'CREDIT',
      'amount': 1500.0,
      'balance_after': 1500.0,
      'category': 'INITIAL_TOPUP',
      'description': 'رصيد محفظة PulseOps الترحيبي',
      'created_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
    }
  ];
  static final List<Map<String, dynamic>> _localConsultations = [
    {
      'id': 'cs_live_01',
      'doctor_id': '8446d0f7-6b18-42d2-a61d-af957d599bad',
      'doctor_name': 'د. يوسف الشريف',
      'doctor_department': 'القلب والأوعية الدموية',
      'patient_id': 'pat_current',
      'patient_name': 'سارة أحمد',
      'appointment_id': null,
      'status': 'ACTIVE',
      'fee': 200.0,
      'currency': 'EGP',
      'started_at': DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
      'last_message_at': DateTime.now().subtract(const Duration(minutes: 25)).toIso8601String(),
      'messages': [
        {
          'id': 'm_01',
          'sender_id': '8446d0f7-6b18-42d2-a61d-af957d599bad',
          'sender_role': 'doctor',
          'body': 'أهلاً بك يا فندم. معك د. يوسف الشريف استشاري القلب والأوعية الدموية. أنا متواجد للرد على أي استفسار طبي.',
          'created_at': DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
        },
        {
          'id': 'm_02',
          'sender_id': 'pat_current',
          'sender_role': 'patient',
          'body': 'شكراً دكتورة، كنت محتاج استشارة بخصوص الصداع المستمر مع إرهاق خفيف.',
          'created_at': DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
        },
        {
          'id': 'm_03',
          'sender_id': '8446d0f7-6b18-42d2-a61d-af957d599bad',
          'sender_role': 'doctor',
          'body': 'سلامتك ألف سلامة. هل الصداع نابض أو شادد على الرقبة؟ وهل فحصت ضغط الدم مؤخراً؟',
          'created_at': DateTime.now().subtract(const Duration(minutes: 25)).toIso8601String(),
        },
      ],
    },
    {
      'id': 'cs_live_02',
      'doctor_id': '09405a69-6796-4a11-9965-3d7cc93af3d7',
      'doctor_name': 'د. زياد البنا',
      'doctor_department': 'جراحة العظام والمفاصل',
      'patient_id': 'pat_current',
      'patient_name': 'سارة أحمد',
      'appointment_id': null,
      'status': 'ACTIVE',
      'fee': 200.0,
      'currency': 'EGP',
      'started_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
      'last_message_at': DateTime.now().subtract(const Duration(hours: 4)).toIso8601String(),
      'messages': [
        {
          'id': 'm_10',
          'sender_id': '09405a69-6796-4a11-9965-3d7cc93af3d7',
          'sender_role': 'doctor',
          'body': 'مرحباً بك. معك د. زياد البنا استشاري جراحة العظام والعمود الفقري. كيف يمكنني مساعدتك اليوم؟',
          'created_at': DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
        },
        {
          'id': 'm_11',
          'sender_id': 'pat_current',
          'sender_role': 'patient',
          'body': 'عندي ألم في أسفل الظهر عند الجلوس لفترات طويلة في العمل.',
          'created_at': DateTime.now().subtract(const Duration(hours: 5)).toIso8601String(),
        },
        {
          'id': 'm_12',
          'sender_id': '09405a69-6796-4a11-9965-3d7cc93af3d7',
          'sender_role': 'doctor',
          'body': 'غالباً شد عضلي مع إجهاد فقرات. أنصحك بالوقوف كل 45 دقيقة مع وضع وسادة لدعم الفقرات القطنية، وسأحدد لك تمارين إطالة مناسبة.',
          'created_at': DateTime.now().subtract(const Duration(hours: 4)).toIso8601String(),
        },
      ],
    },
  ];
  static const String projectId = 'pulseops-4ed60';
  static const String firestoreBase =
      'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents';

  /// Saves "cancelled" on the appointment document in Firestore so it stays
  /// cancelled after the app restarts. Returns false if the write failed.
  Future<bool> _saveCancelled(String appId) async {
    try {
      await _rawDio.patch(
        '$firestoreBase/appointments/$appId'
        '?updateMask.fieldPaths=status&updateMask.fieldPaths=payment_status'
        '&currentDocument.exists=true',
        data: {
          'fields': {
            'status': {'stringValue': 'cancelled'},
            'payment_status': {'stringValue': 'REFUNDED'},
          },
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Saves "PAID" on the appointment document in Firestore so the paid state
  /// survives list reloads and app restarts. Returns false if the write failed.
  Future<bool> _savePaid(String appId) async {
    try {
      await _rawDio.patch(
        '$firestoreBase/appointments/$appId'
        '?updateMask.fieldPaths=payment_status'
        '&updateMask.fieldPaths=payment.status'
        '&currentDocument.exists=true',
        data: {
          'fields': {
            'payment_status': {'stringValue': 'PAID'},
            'payment': {
              'mapValue': {
                'fields': {
                  'status': {'stringValue': 'PAID'},
                },
              },
            },
          },
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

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

  static bool _walletLoaded = false;
  static final Set<String> _paidAppointmentIds = {};

  /// Loads the demo wallet (balance, history, paid appointments) saved on the
  /// phone so a restart does not give the money back or ask for payment again.
  Future<void> _loadWallet() async {
    if (_walletLoaded) return;
    _walletLoaded = true;
    try {
      final pr = await SharedPreferences.getInstance();
      final bal = pr.getDouble('pulseops_wallet_balance');
      if (bal != null) _walletBalance = bal;
      final tx = pr.getString('pulseops_wallet_tx');
      if (tx != null && tx.isNotEmpty) {
        final list = jsonDecode(tx);
        if (list is List) {
          _walletTransactions
            ..clear()
            ..addAll(list.whereType<Map>().map((m) => Map<String, dynamic>.from(m)));
        }
      }
      _paidAppointmentIds.addAll(pr.getStringList('pulseops_paid_appts') ?? const []);
    } catch (_) {}
  }

  Future<void> _saveWallet() async {
    try {
      final pr = await SharedPreferences.getInstance();
      await pr.setDouble('pulseops_wallet_balance', _walletBalance);
      await pr.setString('pulseops_wallet_tx', jsonEncode(_walletTransactions));
      await pr.setStringList('pulseops_paid_appts', _paidAppointmentIds.toList());
    } catch (_) {}
  }

  Future<Response?> _handleFirestoreRequest(RequestOptions options) async {
    final path = options.path;
    await _loadWallet();
    var cleanPath = path.startsWith('/') ? path.substring(1) : path;
    if (cleanPath.startsWith('api/v1/')) {
      cleanPath = cleanPath.substring('api/v1/'.length);
    }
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
      final now = DateTime.now();
      final parsedDate = DateTime.tryParse(dateStr);
      final isToday = parsedDate != null &&
          parsedDate.year == now.year &&
          parsedDate.month == now.month &&
          parsedDate.day == now.day;
      final isPastDay = parsedDate != null &&
          parsedDate.isBefore(DateTime(now.year, now.month, now.day));

      const defaultTimes = [
        '09:00', '09:30', '10:00', '10:30', '11:00', '11:30',
        '12:00', '12:30', '13:00', '13:30', '14:00', '14:30',
        '15:00', '15:30', '16:00', '16:30', '17:00', '17:30',
        '18:00', '18:30', '19:00', '19:30', '20:00', '20:30',
        '21:00', '21:30', '22:00', '22:30'
      ];
      final slots = defaultTimes.map((t) {
        final h = int.parse(t.split(':')[0]);
        final m = int.parse(t.split(':')[1]);
        final endM = (m + 30) % 60;
        final endH = m + 30 >= 60 ? h + 1 : h;
        bool available = true;
        if (isPastDay) {
          available = false;
        } else if (isToday) {
          final slotDt = DateTime(now.year, now.month, now.day, h, m);
          if (slotDt.isBefore(now.add(const Duration(minutes: 5)))) {
            available = false;
          }
        }
        return {
          'start': t,
          'end': '${endH.toString().padLeft(2, '0')}:${endM.toString().padLeft(2, '0')}',
          'available': available,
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
        // Resolve the account role so role-based dashboards route correctly:
        // prefer the doc's role/roles fields, then infer from the demo email.
        var matchedRole = (matchedUser['role'] ?? '').toString().trim();
        if (matchedRole.isEmpty && matchedUser['roles'] is List && (matchedUser['roles'] as List).isNotEmpty) {
          matchedRole = (matchedUser['roles'] as List).first.toString();
        }
        if (matchedRole.isEmpty) {
          final local = username.split('@').first;
          if (local.startsWith('doctor')) {
            matchedRole = 'doctor';
          } else if (local.startsWith('nurse')) {
            matchedRole = 'nurse';
          } else if (local.startsWith('reception')) {
            matchedRole = 'receptionist';
          } else if (local.startsWith('admin')) {
            matchedRole = 'hospital_admin';
          } else if (local.startsWith('manager')) {
            matchedRole = 'department_manager';
          } else if (local.startsWith('sysadmin')) {
            matchedRole = 'system_admin';
          } else {
            matchedRole = 'patient';
          }
        }
        // Staff test accounts are named by role (doctor.*, nurse.*, ...). A seed
        // doc with a generic or wrong role field ('user', 'staff', 'patient')
        // used to send every such account to the same experience, so the email
        // prefix wins for those accounts.
        {
          final local = username.split('@').first;
          String? byEmail;
          if (local.startsWith('sysadmin')) {
            byEmail = 'system_admin';
          } else if (local.startsWith('manager')) {
            byEmail = 'department_manager';
          } else if (local.startsWith('admin')) {
            byEmail = 'hospital_admin';
          } else if (local.startsWith('doctor')) {
            byEmail = 'doctor';
          } else if (local.startsWith('nurse')) {
            byEmail = 'nurse';
          } else if (local.startsWith('reception')) {
            byEmail = 'receptionist';
          }
          if (byEmail != null) matchedRole = byEmail;
        }
        matchedUser['role'] = matchedRole;
        // Demo/seed docs sometimes carry the email local part as the name
        // ("patient.sara"): show a real name instead.
        final prettyName = displayNameFor(
            (matchedUser['full_name'] ?? matchedUser['name'] ?? '').toString(),
            username);
        matchedUser['full_name'] = prettyName;
        matchedUser['name'] = prettyName;
        // Demo consultations thread patient messages under 'pat_current';
        // keep the patient account id consistent so sent/received bubbles
        // attribute correctly.
        if (matchedRole == 'patient') {
          matchedUser['id'] = 'pat_current';
        }
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'access_token': 'firebase_session_${matchedUser['id']}',
              'refresh_token': 'firebase_refresh_${matchedUser['id']}',
              'tokens': {
                'access_token': 'firebase_session_${matchedUser['id']}',
                'refresh_token': 'firebase_refresh_${matchedUser['id']}',
              },
              'user': matchedUser,
              'roles': [matchedRole.toUpperCase()],
            },
          },
        );
      }

      // No seed doc for this email. Staff test accounts (doctor.*, nurse.*,
      // reception.*, admin.*, manager.*, sysadmin*) still get their OWN role
      // and demo name; anything else is a new patient.
      final fbLocal = username.split('@').first;
      var fbRole = 'patient';
      String? fbName;
      if (fbLocal.startsWith('sysadmin')) {
        fbRole = 'system_admin';
        fbName = 'System Administrator';
      } else if (fbLocal.startsWith('manager')) {
        fbRole = 'department_manager';
        fbName = 'Cardiology Manager';
      } else if (fbLocal.startsWith('admin')) {
        fbRole = 'hospital_admin';
        fbName = 'Ahmed Radwan';
      } else if (fbLocal.startsWith('doctor')) {
        fbRole = 'doctor';
        fbName = fbLocal.contains('youssef') ? 'Dr. Youssef El-Sherif' : null;
      } else if (fbLocal.startsWith('nurse')) {
        fbRole = 'nurse';
        fbName = 'Huda Nasser';
      } else if (fbLocal.startsWith('reception')) {
        fbRole = 'receptionist';
        fbName = 'Karim Mostafa';
      }
      final fallbackUser = {
        'id': fbRole == 'patient' ? 'pat_${DateTime.now().millisecondsSinceEpoch}' : 'demo_${fbRole}_$fbLocal',
        'email': username,
        'full_name': fbName ?? displayNameFor('', username),
        'role': fbRole,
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
            'tokens': {
              'access_token': 'firebase_session_${fallbackUser['id']}',
              'refresh_token': 'firebase_refresh_${fallbackUser['id']}',
            },
            'user': fallbackUser,
            'roles': [fbRole.toUpperCase()],
          },
        },
      );
    }

    // 8. Auth: Me & Profile
    if ((cleanPath == 'auth/me' || cleanPath == 'auth/profile')) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final savedCustom = prefs.getString('pulseops_user_name');
        if (savedCustom != null && savedCustom.trim().isNotEmpty && savedCustom != 'Patient User') {
          _userName = savedCustom.trim();
        }
        final savedPhone = prefs.getString('pulseops_user_phone');
        if (savedPhone != null && savedPhone.trim().isNotEmpty) {
          _userPhone = savedPhone.trim();
        }
        final savedEmail = prefs.getString('pulseops_user_email');
        if (savedEmail != null && savedEmail.trim().isNotEmpty) {
          _userEmail = savedEmail.trim();
        }
        final savedRole = prefs.getString('pulseops_user_role');
        if (savedRole != null && savedRole.trim().isNotEmpty) {
          _userRole = savedRole.trim();
        }
        final savedId = prefs.getString('pulseops_user_id');
        if (savedId != null && savedId.trim().isNotEmpty) {
          _userId = savedId.trim();
        }
      } catch (_) {}
      if (method == 'PATCH' || method == 'PUT') {
        final reqData = options.data is Map ? (options.data as Map) : {};
        final newName = reqData['name'] ?? reqData['full_name'];
        if (newName != null && newName.toString().trim().isNotEmpty) {
          _userName = newName.toString().trim();
        }
        final newPhone = reqData['phone'];
        if (newPhone != null && newPhone.toString().trim().isNotEmpty) {
          _userPhone = newPhone.toString().trim();
        }
        final newEmail = reqData['email'];
        if (newEmail != null && newEmail.toString().trim().isNotEmpty) {
          _userEmail = newEmail.toString().trim();
        }
        final newBlood = reqData['blood_type'];
        if (newBlood != null && newBlood.toString().trim().isNotEmpty) {
          _userBloodType = newBlood.toString().trim();
        }
        final newGender = reqData['gender'];
        if (newGender != null && newGender.toString().trim().isNotEmpty) {
          _userGender = newGender.toString().trim();
        }
        final newEmergency = reqData['emergency_contact'];
        if (newEmergency != null && newEmergency.toString().trim().isNotEmpty) {
          _userEmergency = newEmergency.toString().trim();
        }
      }

      final userData = {
        'id': _userId,
        'email': _userEmail,
        'full_name': _userName,
        'name': _userName,
        'phone': _userPhone,
        'role': _userRole,
        'blood_type': _userBloodType,
        'gender': _userGender,
        'emergency_contact': _userEmergency,
        'is_active': true,
      };

      if (method == 'PATCH' || method == 'PUT') {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('pulseops_user_name', _userName);
          await prefs.setString('pulseops_user_phone', _userPhone);
          await prefs.setString('pulseops_user_email', _userEmail);
        } catch (_) {}
      }

      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'user': userData,
            'roles': [_userRole.toUpperCase()],
            'permissions': [],
          },
          'user': userData,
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

      for (final it in items) {
        if (_paidAppointmentIds.contains(it['id']?.toString())) {
          it['payment_status'] = 'PAID';
          if (it['payment'] is Map) {
            it['payment'] = {...Map<String, dynamic>.from(it['payment'] as Map), 'status': 'PAID'};
          }
        }
      }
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

    // 10b. Bulk Cancel Appointments
    if (cleanPath == 'appointments/bulk-cancel') {
      final body = options.data is Map ? options.data as Map : {};
      final ids = (body['appointment_ids'] as List?)?.map((e) => e.toString()).toList() ?? [];
      int count = 0;
      for (final app in _localAppointments) {
        if (body['all_mine'] == true || ids.contains(app['id'])) {
          app['status'] = 'cancelled';
          await _saveCancelled(app['id'].toString());
          count++;
        }
      }
      // Appointments that only live in Firestore: cancel them there too.
      try {
        final res = await _rawDio.get('$firestoreBase/appointments?pageSize=100');
        for (final d in (res.data['documents'] as List? ?? [])) {
          final r = decodeFirestoreDocument(d as Map<String, dynamic>);
          final id = r['id'].toString();
          final already = _localAppointments.any((x) => x['id'] == id);
          if (!already &&
              r['status'] != 'cancelled' &&
              (body['all_mine'] == true || ids.contains(id))) {
            if (await _saveCancelled(id)) count++;
          }
        }
      } catch (_) {}
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'cancelled': count > 0 ? count : ids.length,
            'cancelled_count': count > 0 ? count : ids.length,
          },
        },
      );
    }

    // 10c. All Single Appointment Operations (Cancel, Reschedule, Check-in, Payment, Journey, Status)
    if (cleanPath.startsWith('appointments/')) {
      final subPath = cleanPath.substring('appointments/'.length);
      final parts = subPath.split('/');
      final appId = parts[0];
      final action = parts.length > 1 ? parts[1].toLowerCase() : '';

      // Find or register appointment locally
      Map<String, dynamic> app = _localAppointments.firstWhere(
        (a) => a['id'] == appId,
        orElse: () {
          final placeholder = <String, dynamic>{
            'id': appId,
            'status': 'confirmed',
            'ticket_number': 'T-204',
            'fee': 350.0,
          };
          _localAppointments.add(placeholder);
          return placeholder;
        },
      );

      // A. Cancel & Refund
      if (action == 'cancel' || cleanPath.endsWith('/cancel')) {
        app['status'] = 'cancelled';
        final saved = await _saveCancelled(appId);
        // An appointment that only lives in Firestore got an empty placeholder
        // above: drop it, the list is then read back from Firestore (cancelled).
        if (saved && app['doctor'] == null && app['date'] == null) {
          _localAppointments.remove(app);
        }
        final p = app['payment'] is Map ? Map<String, dynamic>.from(app['payment'] as Map) : <String, dynamic>{};
        p['status'] = 'REFUNDED';
        app['payment'] = p;
        app['payment_status'] = 'REFUNDED';
        final reqData = options.data is Map ? options.data as Map : {};
        final refundTo = (reqData['refund_to'] ?? 'WALLET').toString().toUpperCase();
        final rawFee = (app['fee'] as num?)?.toDouble() ?? 350.0;
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'appointment_id': appId,
              'status': 'cancelled',
              'refunded': rawFee,
              'refunded_amount': rawFee,
              'refund_to': refundTo,
              'message': 'تم إلغاء الموعد بنجاح واسترداد المبلغ',
            },
          },
        );
      }

      // B. Reschedule
      if (action == 'reschedule' || cleanPath.endsWith('/reschedule')) {
        final reqData = options.data is Map ? options.data as Map : {};
        if (reqData['date'] != null) app['date'] = reqData['date'];
        if (reqData['start_time'] != null) app['start_time'] = reqData['start_time'];
        app['status'] = 'confirmed';
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'data': app,
          },
        );
      }

      // C. Status Updates (check-in, confirm, start, complete, no-show)
      if (action == 'check-in' || action == 'confirm' || action == 'start' || action == 'complete' || action == 'no-show') {
        final newStatus = action == 'check-in'
            ? 'checked_in'
            : (action == 'start'
                ? 'in_consultation'
                : (action == 'complete'
                    ? 'completed'
                    : (action == 'no-show' ? 'no_show' : 'confirmed')));
        app['status'] = newStatus;
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'data': app,
          },
        );
      }

      // D. Payment (online, collect, wallet)
      if (cleanPath.contains('/payment')) {
        if (_paidAppointmentIds.contains(appId) || app['payment_status'] == 'PAID') {
          // Already paid: never charge twice.
          return Response(
            requestOptions: options,
            statusCode: 200,
            data: {
              'success': true,
              'data': {
                'status': 'PAID',
                'appointment_id': appId,
                'payment': app['payment'] is Map ? app['payment'] : {'status': 'PAID'},
                'balance': _walletBalance,
              },
            },
          );
        }
        final rawFee = (app['fee'] as num?)?.toDouble() ?? 350.0;
        final p = app['payment'] is Map ? Map<String, dynamic>.from(app['payment'] as Map) : <String, dynamic>{};
        final isWallet = cleanPath.contains('wallet') || (options.data is Map && options.data['method'] == 'WALLET');

        if (isWallet) {
          if (_walletBalance < rawFee) {
            return Response(
              requestOptions: options,
              statusCode: 400,
              data: {
                'success': false,
                'error': {
                  'message': 'الرصيد في المحفظة غير كافٍ. رصيدك الحالي ${_walletBalance.toStringAsFixed(2)} ج.م والمطلوب ${rawFee.toStringAsFixed(2)} ج.م.',
                },
              },
            );
          }
          _walletBalance -= rawFee;
          _walletTransactions.insert(0, {
            'id': 'tx_${DateTime.now().millisecondsSinceEpoch}',
            'direction': 'DEBIT',
            'amount': rawFee,
            'balance_after': _walletBalance,
            'category': 'APPOINTMENT',
            'description': 'سداد كشف طبي - ${app['doctor_name'] ?? 'العيادة'}',
            'created_at': DateTime.now().toIso8601String(),
          });
          await _saveWallet();
          p['method'] = 'WALLET';
        }

        p['status'] = 'PAID';
        p['amount'] = rawFee;
        app['payment'] = p;
        app['payment_status'] = 'PAID';
        _paidAppointmentIds.add(appId);
        await _saveWallet();
        app['status'] = 'confirmed';
        final savedPaid = await _savePaid(appId);
        // An appointment that only lives in Firestore got an empty placeholder
        // above: drop it, the list is then read back from Firestore (paid).
        if (savedPaid && app['doctor'] == null && app['date'] == null) {
          _localAppointments.remove(app);
        }
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'status': 'PAID',
              'appointment_id': appId,
              'payment': p,
              'balance': _walletBalance,
            },
          },
        );
      }

      // E. Journey
      if (action == 'journey' || cleanPath.endsWith('/journey')) {
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'current_step': 'ARRIVED',
              'steps': [
                {'title': 'تم تأكيد الحجز', 'completed': true},
                {'title': 'تأكيد الحضور بالعيادة', 'completed': true},
                {'title': 'الكشف مع الطبيب', 'completed': false},
                {'title': 'اكتمال الزيارة', 'completed': false},
              ],
            },
          },
        );
      }

      // F. Generic PATCH / PUT / POST / GET
      if (method == 'PATCH' || method == 'PUT' || method == 'POST') {
        final patchData = options.data is Map ? options.data as Map : {};
        patchData.forEach((k, v) => app[k.toString()] = v);
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {'success': true, 'data': app},
        );
      }

      if (method == 'GET') {
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {'success': true, 'data': app},
        );
      }
    }

    // 11. Wallet: GET & TOPUP
    if (cleanPath.startsWith('wallet')) {
      if (cleanPath.contains('topup') && method == 'POST') {
        final reqData = options.data is Map ? options.data as Map : {};
        final amountCents = (reqData['amount_cents'] as num?)?.toDouble() ?? 0.0;
        final topupAmount = amountCents > 0 ? (amountCents / 100.0) : ((reqData['amount'] as num?)?.toDouble() ?? 100.0);
        _walletBalance += topupAmount;
        _walletTransactions.insert(0, {
          'id': 'tx_${DateTime.now().millisecondsSinceEpoch}',
          'direction': 'CREDIT',
          'amount': topupAmount,
          'balance_after': _walletBalance,
          'category': 'TOPUP',
          'description': reqData['description']?.toString() ?? 'شحن رصيد المحفظة',
          'created_at': DateTime.now().toIso8601String(),
        });
        await _saveWallet();
      }
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'balance': _walletBalance,
            'currency': 'EGP',
            'transactions': _walletTransactions,
          },
        },
      );
    }

    // 11-B. Consultations: GET, POST, DETAILS, MESSAGES, END
    if (cleanPath.startsWith('consultations')) {
      final subPath = cleanPath.substring('consultations'.length);
      final cleanSub = subPath.startsWith('/') ? subPath.substring(1) : subPath;
      final parts = cleanSub.split('?').first.split('/');
      final sessId = parts[0];

      // A. List Consultations (GET /consultations or /consultations?mode=...)
      if (sessId.isEmpty && method == 'GET') {
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'data': _localConsultations,
          },
        );
      }

      // B. Start New Consultation (POST /consultations)
      if (sessId.isEmpty && method == 'POST') {
        final reqData = options.data is Map ? options.data as Map : {};
        final docId = reqData['doctor_id']?.toString() ?? 'doc_consult';
        final paymentMethod = reqData['payment_method']?.toString().toUpperCase() ?? 'WALLET';
        final fee = 200.0;

        String docName = 'د. استشاري PulseOps';
        String docDept = 'الاستشارات العامة';
        for (final d in _cachedDoctors) {
          if (d['id']?.toString() == docId) {
            final nm = (d['name_ar'] ?? d['name'] ?? '').toString().trim();
            if (nm.isNotEmpty) docName = nm.startsWith('د.') ? nm : 'د. $nm';
            final dp = (d['department'] ?? '').toString().trim();
            if (dp.isNotEmpty) docDept = dp;
            break;
          }
        }
        for (final app in _localAppointments) {
          if (app['doctor_id'] == docId || (app['doctor'] is Map && app['doctor']['id'] == docId)) {
            docName = app['doctor_name'] ?? (app['doctor'] is Map ? app['doctor']['name'] : docName);
            docDept = app['department_name'] ?? (app['department'] is Map ? app['department']['name'] : docDept);
            break;
          }
        }

        if (paymentMethod == 'WALLET') {
          if (_walletBalance < fee) {
            return Response(
              requestOptions: options,
              statusCode: 400,
              data: {
                'success': false,
                'error': {
                  'message': 'الرصيد في المحفظة غير كافٍ لسداد الاستشارة (${fee.toStringAsFixed(0)} ج.م). رصيدك الحالي ${_walletBalance.toStringAsFixed(2)} ج.م.',
                },
              },
            );
          }
          _walletBalance -= fee;
          _walletTransactions.insert(0, {
            'id': 'tx_${DateTime.now().millisecondsSinceEpoch}',
            'direction': 'DEBIT',
            'amount': fee,
            'balance_after': _walletBalance,
            'category': 'CONSULTATION',
            'description': 'سداد استشارة طبية أونلاين - $docName',
            'created_at': DateTime.now().toIso8601String(),
          });
          await _saveWallet();
        }

        String newPatientName = 'سارة أحمد';
        try {
          final pn = await SharedPreferences.getInstance();
          final sn = (pn.getString('pulseops_user_name') ?? '').trim();
          if (sn.isNotEmpty && sn != 'Patient User') newPatientName = sn;
        } catch (_) {}
        final newSession = {
          'id': 'cs_${DateTime.now().millisecondsSinceEpoch}',
          'doctor_id': docId,
          'doctor_name': docName,
          'doctor_department': docDept,
          'patient_id': 'pat_current',
          'patient_name': newPatientName,
          'appointment_id': reqData['appointment_id'],
          'status': 'ACTIVE',
          'fee': fee,
          'currency': 'EGP',
          'started_at': DateTime.now().toIso8601String(),
          'last_message_at': DateTime.now().toIso8601String(),
          'messages': [
            {
              'id': 'm_${DateTime.now().millisecondsSinceEpoch}',
              'sender_id': docId,
              'body': 'أهلاً بك! معك $docName. تم تأكيد سداد الاستشارة وبدء الجلسة الطبية. تفضل بشرح ما تشعر به وسأكون معك خطوة بخطوة.',
              'created_at': DateTime.now().toIso8601String(),
            }
          ],
        };
        _localConsultations.insert(0, newSession);

        return Response(
          requestOptions: options,
          statusCode: 201,
          data: {
            'success': true,
            'data': newSession,
          },
        );
      }

      // Find consultation session
      final session = _localConsultations.firstWhere(
        (s) => s['id'] == sessId,
        orElse: () => _localConsultations.first,
      );

      // C. Send Message (POST /consultations/:id/messages)
      if (parts.length > 1 && parts[1] == 'messages' && method == 'POST') {
        final reqData = options.data is Map ? options.data as Map : {};
        final userBody = reqData['body']?.toString() ?? '';
        String sendRole = 'patient';
        try {
          final pr = await SharedPreferences.getInstance();
          sendRole = (pr.getString('pulseops_user_role') ?? 'patient').toLowerCase();
        } catch (_) {}
        final sentByDoctor = sendRole == 'doctor';
        final userMsg = {
          'id': 'm_${DateTime.now().millisecondsSinceEpoch}',
          'sender_id': sentByDoctor ? (session['doctor_id'] ?? 'doctor').toString() : 'pat_current',
          'sender_role': sentByDoctor ? 'doctor' : 'patient',
          'body': userBody,
          'created_at': DateTime.now().toIso8601String(),
        };
        final msgs = session['messages'] is List ? List<dynamic>.from(session['messages'] as List) : <dynamic>[];
        msgs.add(userMsg);
        session['messages'] = msgs;
        session['last_message_at'] = DateTime.now().toIso8601String();

        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'data': userMsg,
          },
        );
      }

      // D. End Consultation (POST /consultations/:id/end)
      if (parts.length > 1 && parts[1] == 'end' && method == 'POST') {
        session['status'] = 'COMPLETED';
        session['ended_at'] = DateTime.now().toIso8601String();
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'data': session,
          },
        );
      }

      // E. Single Consultation Details (GET /consultations/:id)
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': session,
        },
      );
    }

    // 11b. Queues (mine & all)
    if (cleanPath.startsWith('queues')) {
      final now = DateTime.now();
      final todayStr = '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      Map<String, dynamic>? activeAppt;
      for (final app in _localAppointments) {
        final status = (app['status'] ?? '').toString().toLowerCase();
        final date = (app['appointment_date'] ?? app['date'] ?? '').toString();
        final checkedIn = app['checked_in'] == true ||
            status == 'arrived' ||
            status == 'waiting' ||
            status == 'in_consultation';
        if (checkedIn &&
            (date.isEmpty || date.startsWith(todayStr)) &&
            status != 'cancelled' &&
            status != 'completed') {
          activeAppt = app;
          break;
        }
      }

      if (activeAppt != null) {
        final ticket = activeAppt['ticket_number'] ?? 'A-14';
        final docName = activeAppt['doctor_name'] ??
            (activeAppt['doctor'] is Map ? activeAppt['doctor']['name'] : 'د. الطبيب المعالج');
        final dept = activeAppt['department'] ??
            (activeAppt['doctor'] is Map ? activeAppt['doctor']['department'] : 'العيادات الخارجية');
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'ticket_number': ticket,
              'queue_number': 1,
              'estimated_wait_minutes': 10,
              'clinic_name': 'عيادة $dept',
              'clinic_room': 'غرفة 102',
              'doctor_name': docName,
              'status': 'WAITING',
              'items': [
                {
                  'id': 'q_01',
                  'ticket_number': ticket,
                  'patient_name': 'مريض PulseOps',
                  'status': 'WAITING',
                  'position': 1,
                }
              ],
              'total': 1,
            },
          },
        );
      } else {
        return Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'success': true,
            'data': {
              'ticket_number': '',
              'queue_number': 0,
              'estimated_wait_minutes': 0,
              'clinic_name': '',
              'clinic_room': '',
              'doctor_name': '',
              'status': 'NONE',
              'items': [],
              'total': 0,
            },
          },
        );
      }
    }

    // 11c. Patients & Barcode
    if (cleanPath.startsWith('patients')) {
      final code = 'P-948123';
      final passCode = 'PULSEOPS-PASS-$code';
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'barcode': code,
            'qr_code': passCode,
            'barcode_value': passCode,
            'patient_identifier': code,
            'patient_name': _userName,
            'checked_in': true,
            'items': [],
            'total': 0,
          },
        },
      );
    }

    // 11d. Ratings
    if (cleanPath.startsWith('ratings')) {
      return Response(
        requestOptions: options,
        statusCode: 200,
        data: {
          'success': true,
          'data': {'rating': 5, 'message': 'تم تسجيل تقييمك بنجاح'},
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
      // Rewrite the canned reply with Gemini so it follows the user's language
      // (Egyptian Arabic for Arabic, English for English). On any failure the
      // canned reply above is returned unchanged.
      try {
        final draft = (responseData['message'] as Map)['content'].toString();
        final res = await _rawDio.post(
          _chatUrl,
          data: {'message': prompt, 'draft': draft},
          options: Options(
            receiveTimeout: const Duration(seconds: 25),
            headers: _chatToken.isEmpty ? null : {'X-TTS-Token': _chatToken},
          ),
        );
        final reply = (res.data is Map ? res.data['reply'] : null)?.toString().trim() ?? '';
        if (reply.isNotEmpty) (responseData['message'] as Map)['content'] = reply;
      } catch (_) {}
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
  static const String _chatUrl = String.fromEnvironment(
    'PULSEOPS_CHAT_URL',
    defaultValue: 'https://pulse-ops-eosin.vercel.app/chat',
  );
  // Same shared secret the voice service uses: the server checks one token for
  // both /tts and /chat. Empty means the deployment has not set one yet.
  static const String _chatToken = String.fromEnvironment('PULSEOPS_TTS_TOKEN');

  static Map<String, dynamic> _buildAiChatResponse(String prompt) {
    final p = prompt.trim().toLowerCase();

    // 1. Headache / Dizziness / Brain / Neuro (مصدع، صداع، راسي، دوخة)
    if (p.contains('مصدع') || p.contains('صداع') || p.contains('دوار') || p.contains('دوخة') || p.contains('دوخه') ||
        p.contains('راسي') || p.contains('رأسي') || p.contains('شقيقة') || p.contains('اعصاب') || p.contains('أعصاب') ||
        p.contains('تنميل') || p.contains('headache') || p.contains('dizzy') || p.contains('migraine')) {
      return {
        'message': {
          'content': '''أهلاً بك، سلامتك ألف سلامة وخفف الله عنك.
الشعور بالصداع قد يكون ناتجاً عن:
1. صداع توتري (Tension Headache) بسبب الإجهاد وقلة النوم أو الجلوس المطول أمام الشاشات.
2. صداع نصفي (Migraine) أو اضطراب في الجيوب الأنفية.
3. تذبذب في ضغط الدم أو إجهاد في عضلات الرقبة والنظر.

💡 نصائح سريعة للراحة:
- الاسترخاء في غرفة مظلمة وهادئة.
- شرب كوب من الماء البارد، والابتعاد عن الشاشات لفترة.
- تدليك خفيف للرقبة والصدغين.

🏥 التخصص الموصى به:
يُنصح بمراجعة قسم المخ والأعصاب أو الباطنة العامة إذا استمر الصداع، خاصة إذا كان مصحوباً بدوخة أو تشوش رؤية.''',
        },
        'recommended_department': 'قسم المخ والأعصاب',
        'suggested_replies': [
          {'label': 'حجز عيادة المخ والأعصاب'},
          {'label': 'أطباء علاج الصداع'},
          {'label': 'نصائح لراحة الصداع'},
        ],
      };
    }

    // 2. Back pain / Spine / Disc (ظهري واجعني، ألم بالظهر، فقرات، عظام)
    if (p.contains('ظهر') || p.contains('واجعني') || p.contains('يوجعني') || p.contains('بيوجعني') ||
        p.contains('فقرات') || p.contains('عمود فقري') || p.contains('انزلاق') || p.contains('غضروف') ||
        p.contains('عرق النسا') || p.contains('ديسك') || p.contains('back') || p.contains('spine')) {
      return {
        'message': {
          'content': '''سلامتك وألف لا بأس عليك.
ألم الظهر من الشكاوى الشائعة جداً، وغالباً ما ينتج عن:
1. إجهاد أو شد عضلي حاد في عضلات أسفل الظهر بسبب حركة مفاجئة أو حمل وزن ثقيل.
2. وضعيات جلوس خاطئة لفترات طويلة أو انحناء متكرر.
3. ضغط على الفقرات القطنية أو بداية التهاب غضروفي (Disc Herniation).

💡 إرشادات أولية لتسكين الألم:
- تجنب حمل أي أوزان ثقيلة أو الانحناء المفاجئ تماماً.
- الاستلقاء على سطح مستوٍ مع وضع وسادة صغيرة تحت الركبتين لتقليل الضغط على الفقرات.
- تطبيق كمادات دافئة لتخفيف الشد العضلي.

🏥 التخصص الموصى به:
يُنصح بشدة بمراجعة قسم جراحة العظام والعمود الفقري للفحص السريري والتأكد من سلامة الفقرات والأعصاب.''',
        },
        'recommended_department': 'قسم جراحة العظام والعمود الفقري',
        'suggested_replies': [
          {'label': 'حجز عيادة العظام'},
          {'label': 'استشاريو العمود الفقري'},
          {'label': 'تمارين إطالة أسفل الظهر'},
        ],
      };
    }

    // 3. Knee / Joints / Bones (ركبة، مفصل، كسر، عظام)
    if (p.contains('ركبة') || p.contains('ركبه') || p.contains('مفصل') || p.contains('مشي') ||
        p.contains('عظام') || p.contains('رجلي') || p.contains('كتف') || p.contains('knee') || p.contains('joint')) {
      return {
        'message': {
          'content': '''ألف سلامة عليك.
ألم الركبة والمفاصل وصعوبة الحركة قد تعود إلى:
1. خشونة أو احتكاك في غضاريف المفصل (Osteoarthritis).
2. التهاب في الأوتار المحيطة أو إجهاد الأربطة.
3. التواء خفيف أو إجهاد غضروفي نتيجة المشي أو صعود الدرج.

💡 إرشادات الراحة:
- إراحة المفصل وتجنب الوقوف لفترات طويلة.
- استخدام كمادات باردة عند وجود تورم، أو دافئة لتخفيف التيبس.

🏥 التخصص الموصى به:
قسم جراحة العظام والمفاصل هو الأنسب لفحصك وتقديم الخطة العلاجية.''',
        },
        'recommended_department': 'قسم جراحة العظام والمفاصل',
        'suggested_replies': [
          {'label': 'حجز عيادة العظام'},
          {'label': 'أطباء المفاصل المتاحون'},
          {'label': 'تعليمات حماية الركبة'},
        ],
      };
    }

    // 4. Stomach / Abdomen / Digestion (بطني، معدتي، مغص، إسهال، حموضة، ترجيع)
    if (p.contains('بطن') || p.contains('معدة') || p.contains('معده') || p.contains('مغص') ||
        p.contains('اسهال') || p.contains('إسهال') || p.contains('امساك') || p.contains('إمساك') ||
        p.contains('حموضة') || p.contains('حرقان') || p.contains('ترجيع') || p.contains('غثيان') ||
        p.contains('قولون') || p.contains('stomach') || p.contains('abdomen') || p.contains('colon')) {
      return {
        'message': {
          'content': '''سلامتك. ألم البطن والمعدة قد يرجع إلى:
1. تهيج في القولون العصبي أو اضطراب في حركة الأمعاء.
2. نزلة معوية خفيفة أو عسر هضم ناتج عن وجبة دسمة.
3. التهاب في جدار المعدة أو ارتجاع مريئي.

💡 نصائح مفيدة:
- تناول وجبات خفيفة والابتعاد عن المقليات والمأكولات الحارة والبهارات.
- شرب السوائل الدافئة كالنعناع والبابونج.
- شرب كميات وفيرة من الماء لتعويض أي نقص.

🏥 التخصص الموصى به:
عيادة الباطنة العامة وأمراض الجهاز الهضمي.''',
        },
        'recommended_department': 'قسم الباطنة والجهاز الهضمي',
        'suggested_replies': [
          {'label': 'حجز عيادة الباطنة'},
          {'label': 'نصائح لتهدئة القولون'},
          {'label': 'أقرب طبيب باطنة'},
        ],
      };
    }

    // 5. Chest / Heart / Breathing (صدري، قلبي، ضيق تنفس، نهجان، ضغط)
    if (p.contains('صدر') || p.contains('قلب') || p.contains('تنفس') || p.contains('نهجان') ||
        p.contains('كتمة') || p.contains('خفقان') || p.contains('نغزة') || p.contains('ضغط') ||
        p.contains('heart') || p.contains('chest') || p.contains('breath')) {
      return {
        'message': {
          'content': '''نولي اهتماماً خاصاً لأعراض الصدر والتنفس.
⚠️ تنبيه هام: إذا كان الألم شديداً، أو يمتد إلى الذراع الأيسر أو الفك، أو مصحوباً بضيق تنفس شديد وتعرق بارد، يرجى التوجه فوراً لقسم الطوارئ (123).

أما إذا كانت نغزات خفيفة أو إجهاد:
- فقد تعود لتوتر عضلي في جدار الصدر، أو ارتداد حمضي من المعدة، أو إرهاق بدني.
- ننصحك بالجلوس بهدوء وأخذ أنفاس منتظمة وعميقة.

🏥 التخصص الموصى به:
قسم أمراض القلب والأوعية الدموية لعمل تخطيط قلب وفحص سريري للاطمئنان الكامل.''',
        },
        'recommended_department': 'قسم أمراض القلب',
        'suggested_replies': [
          {'label': 'حجز عيادة القلب'},
          {'label': 'طلب طوارئ 123'},
          {'label': 'أطباء القلب المتاحون'},
        ],
      };
    }

    // 6. ENT / Throat / Ear / Cough (أذني، ودني، حلقي، زوري، احتقان، لوز، كحة)
    if (p.contains('أذن') || p.contains('اذن') || p.contains('ودن') || p.contains('حلق') ||
        p.contains('زور') || p.contains('احتقان') || p.contains('لوز') || p.contains('كحة') ||
        p.contains('سعال') || p.contains('بلغم') || p.contains('جيوب') || p.contains('throat') || p.contains('ear') || p.contains('cough')) {
      return {
        'message': {
          'content': '''سلامتك وألف عافية.
أعراض الحلق والأذن والأنف غالباً تشير إلى:
1. التهاب في الحلق أو احتقان بالبلعوم ناتج عن عدوى فيروسية موسمية.
2. تهيج في الجيوب الأنفية أو حساسية تنفسية.
3. تراكم شمع الأذن أو التهاب بالقناة السمعية.

💡 نصائح للمساعدة:
- المضمضة بماء دافئ وملح لتخفيف احتقان الحلق.
- استنشاق بخار ماء دافئ لفتح الجيوب الأنفية.
- تناول المشروبات الدافئة المحلاة بالعسل الطبيعي والليمون.

🏥 التخصص الموصى به:
قسم الأنف والأذن والحنجرة (ENT).''',
        },
        'recommended_department': 'قسم الأنف والأذن والحنجرة',
        'suggested_replies': [
          {'label': 'حجز عيادة الأنف والأذن'},
          {'label': 'أطباء الأنف والأذن'},
          {'label': 'علاجات منزلية لاحتقان الحلق'},
        ],
      };
    }

    // 7. Eye / Vision (عيني، عيوني، نظر، زغللة)
    if (p.contains('عين') || p.contains('عيون') || p.contains('نظر') || p.contains('زغللة') ||
        p.contains('رؤية') || p.contains('رمد') || p.contains('احمرار') || p.contains('eye') || p.contains('vision')) {
      return {
        'message': {
          'content': '''سلامة عينيك ألف سلامة.
إجهاد أو ألم العينين غالباً يرتبط بـ:
1. جفاف العين أو إجهاد بصري ناتج عن شاشات الهاتف والحاسوب.
2. التهاب ملتحمة أو حساسية موسمية.
3. الحاجة لقياس النظر وتحديث النظارة الطبية.

💡 ننصحك بإراحة عينيك بقاعدة 20-20-20، واستخدام قطرات ترطيب معقمة (دموع اصطناعية).

🏥 التخصص الموصى به:
قسم طب وجراحة العيون.''',
        },
        'recommended_department': 'قسم طب وجراحة العيون',
        'suggested_replies': [
          {'label': 'حجز عيادة العيون'},
          {'label': 'فحص النظر المتاح'},
        ],
      };
    }

    // 8. Dermatology / Skin (جلدي، حساسية، هرش، حبوب، اكزيما)
    if (p.contains('جلد') || p.contains('حساسية') || p.contains('حساسيه') || p.contains('هرش') ||
        p.contains('حكة') || p.contains('حكه') || p.contains('حبوب') || p.contains('اكزيما') || p.contains('skin') || p.contains('rash')) {
      return {
        'message': {
          'content': '''سلامتك. أعراض الحكة أو الطفح الجلدي قد تنجم عن:
- تحسس تلامسي لمنتج معين أو مادة كيميائية أو أطعمة معينة.
- جفاف شديد بالبشرة أو إكزيما خفيفة.
- عدوى جلدية سطحية.

💡 تجنب حك المنطقة المصابة، واستخدم مرطباً طبياً خالياً من العطور، وكمادات ماء بارد لتهدئة الحكة.

🏥 التخصص الموصى به:
عيادة الأمراض الجلدية والتجميل.''',
        },
        'recommended_department': 'قسم الأمراض الجلدية',
        'suggested_replies': [
          {'label': 'حجز عيادة الجلدية'},
          {'label': 'أطباء الجلدية المتاحون'},
        ],
      };
    }

    // 9. Pediatrics / Children (طفل، طفلي، ابني، بنتي، تطعيم)
    if (p.contains('طفل') || p.contains('ابني') || p.contains('بنتي') || p.contains('رضيع') ||
        p.contains('حرارة طفلي') || p.contains('تطعيم') || p.contains('child') || p.contains('pediatric')) {
      return {
        'message': {
          'content': '''أهلاً بك، نتمنى لصغيرك دوام الصحة والعافية.
لصحة طفلك:
- يرجى قياس درجة حرارته بمقياس حرارة رقمي وتدوينها بدقة.
- الحفاظ على ترطيب الطفل بالرضاعة أو السوائل بانتظام.
- في حال ارتفاع الحرارة المستمر، تجنب إعطاء أدوية دون استشارة الطبيب المختص.

🏥 التخصص الموصى به:
قسم طب الأطفال وحديثي الولادة.''',
        },
        'recommended_department': 'قسم طب الأطفال',
        'suggested_replies': [
          {'label': 'حجز عيادة الأطفال'},
          {'label': 'أطباء الأطفال المتاحون'},
        ],
      };
    }

    // 10. Queue & Waiting Status (طابور، دوري، انتظار، متى ادخل، كشف)
    if (p.contains('دوري') || p.contains('طابور') || p.contains('انتظار') || p.contains('متى') || p.contains('queue') || p.contains('turn')) {
      final activeAppointments = _localAppointments.where((app) {
        final status = (app['status'] ?? '').toString().toLowerCase();
        return status != 'cancelled' && status != 'completed' && status != 'no_show';
      }).toList();

      if (activeAppointments.isEmpty) {
        return {
          'message': {
            'content': '''لا توجد لديك أي مواعيد محجوزة أو أدوار انتظار نشطة حالياً في النظام.

💡 يمكنك حجز موعد جديد في أي تخصص بسهولة عبر قسم "احجز موعد" في التطبيق واختيار الطبيب والوقت المناسب لك.''',
          },
          'suggested_replies': [
            {'label': 'احجز موعد الآن'},
            {'label': 'عرض العيادات المتاحة'},
            {'label': 'استشارة طبية سريعة'},
          ],
        };
      }

      final appt = activeAppointments.first;
      final docName = appt['doctor_name'] ?? (appt['doctor'] is Map ? (appt['doctor']['name_ar'] ?? appt['doctor']['name']) : 'الطبيب المعالج');
      final deptName = appt['department_name'] ?? (appt['department'] is Map ? (appt['department']['name_ar'] ?? appt['department']['name']) : 'العيادة التخصصية');
      final apptDate = appt['appointment_date'] ?? appt['date'] ?? '';
      final apptTime = appt['appointment_time'] ?? appt['time'] ?? '';
      final ticketNum = appt['ticket_number'] ?? 'قيد التجهيز';
      final status = (appt['status'] ?? '').toString().toLowerCase();
      final isCheckedIn = appt['checked_in'] == true ||
          const {'arrived', 'waiting', 'serving', 'in_consultation'}.contains(status);

      return {
        'message': {
          'content': '''وفقاً لسجل مواعيدك الفعلي في PulseOps:
- العيادة: $deptName
- الطبيب المعالج: $docName
- موعد الكشف: $apptDate في تمام الساعة $apptTime
- تذكرة الحضور: $ticketNum
- حالة الدور: ${isCheckedIn ? 'تم تأكيد حضورك، وأنت مسجل في قائمة الانتظار للمعاينة.' : 'لم يتم تسجيل الحضور بعد (يرجى إبراز كود الحضور عند الوصول للعيادة للبدء في النداء الآلي).'}''',
        },
        'suggested_replies': [
          {'label': 'عرض تذكرة الحضور'},
          {'label': 'تعديل الموعد'},
          {'label': 'موقعي بالمستشفى'},
        ],
      };
    }

    // 11. Booking & Doctor selection
    if (p.contains('حجز') || p.contains('موعد') || p.contains('دكتور') || p.contains('طبيب') || p.contains('book') || p.contains('appointment')) {
      return {
        'message': {
          'content': '''يمكنك حجز موعدك بسهولة عبر PulseOps:
1. اختر المستشفى المناسب من بين المستشفيات الستة المعتمدة.
2. حدد التخصص الطبي المطلوب (لدينا نخبة من أفضل الاستشاريين في 8 تخصصات).
3. اختر الطبيب والوقت المناسب لك واضغط على "متابعة الدفع والحجز".

هل تود أن أرشح لك طبيباً متخصصاً لحالتك؟''',
        },
        'suggested_replies': [
          {'label': 'الانتقال لصفحة الحجز'},
          {'label': 'عرض قائمة الأطباء'},
          {'label': 'مستشفيات الشبكة'},
        ],
      };
    }

    // 12. Dynamic Fallback
    return {
      'message': {
        'content': '''أهلاً بك، فهمت استفسارك بخصوص: "$prompt".
بصفتي مساعد PulseOps الطبي الذكي، يمكنني مساعدتك في:
- توجيهك للعيادة والتخصص الطبي الأنسب لأعراضك السريرية.
- ترتيب وحجز موعد كشف مع نخبة أطباء واستشاريي PulseOps في 6 مستشفيات.
- متابعة رقمك في طابور الانتظار وتأكيد وصولك عبر الباركود.

يرجى إخباري بتفاصيل أكثر عن ما تشعر به وسأوجهك فوراً لأفضل رعاية طبية!''',
      },
      'suggested_replies': [
        {'label': 'حجز كشف عاجل'},
        {'label': 'الأطباء المتاحون الآن'},
        {'label': 'الاستفسار عن دوري بالطابور'},
      ],
    };
  }
}
