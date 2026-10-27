class UserModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String role; // 'patient', 'doctor', 'admin'
  final bool isEmailVerified;
  final bool isPhoneVerified;
  final String? token;
  final String? refreshToken;
  final String? hospitalName;
  final String? hospitalId;
  final String? doctorId;
  final String? patientId;
  final String? gender;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.role = 'patient',
    this.isEmailVerified = false,
    this.isPhoneVerified = false,
    this.token,
    this.refreshToken,
    this.hospitalName,
    this.hospitalId,
    this.doctorId,
    this.patientId,
    this.gender,
  });

  bool get isDoctor => role == 'doctor';
  bool get isAdmin => role == 'admin';
  bool get isFullyVerified => isEmailVerified && isPhoneVerified;

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? role,
    bool? isEmailVerified,
    bool? isPhoneVerified,
    String? token,
    String? refreshToken,
    String? hospitalName,
    String? hospitalId,
    String? doctorId,
    String? patientId,
    String? gender,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
      isPhoneVerified: isPhoneVerified ?? this.isPhoneVerified,
      token: token ?? this.token,
      refreshToken: refreshToken ?? this.refreshToken,
      hospitalName: hospitalName ?? this.hospitalName,
      hospitalId: hospitalId ?? this.hospitalId,
      doctorId: doctorId ?? this.doctorId,
      patientId: patientId ?? this.patientId,
      gender: gender ?? this.gender,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawRole = (json['role'] ?? 'patient').toString().toLowerCase();
    String normalizedRole = 'patient';
    if (rawRole.contains('system_admin') || rawRole.contains('sys_admin')) {
      normalizedRole = 'system_admin';
    } else if (rawRole.contains('hospital_admin') ||
        rawRole == 'admin' ||
        rawRole.contains('director')) {
      normalizedRole = 'admin';
    } else if (rawRole.contains('department_manager') ||
        rawRole.contains('dept_manager') ||
        rawRole == 'manager') {
      normalizedRole = 'manager';
    } else if (rawRole.contains('doctor')) {
      normalizedRole = 'doctor';
    } else if (rawRole.contains('nurse')) {
      normalizedRole = 'nurse';
    } else if (rawRole.contains('reception')) {
      normalizedRole = 'receptionist';
    } else {
      normalizedRole = 'patient';
    }

    return UserModel(
      id: json['id']?.toString() ?? '',
      name: json['full_name'] ?? json['name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone']?.toString() ?? '',
      role: normalizedRole,
      isEmailVerified:
          json['is_email_verified'] ?? json['isEmailVerified'] ?? false,
      isPhoneVerified:
          json['is_phone_verified'] ?? json['isPhoneVerified'] ?? false,
      token: json['token'] ?? json['access_token'],
      refreshToken: json['refresh_token'],
      hospitalName: json['hospital_name'],
      gender: json['gender']?.toString(),
    );
  }

  factory UserModel.fromBackendPayload(Map<String, dynamic> data) {
    final userJson = data['user'] as Map<String, dynamic>? ?? {};
    final rolesList = data['roles'] as List<dynamic>? ?? [];
    final tokens = data['tokens'] as Map<String, dynamic>? ?? {};
    final activeHospital = data['active_hospital'] as Map<String, dynamic>?;

    final rawRoles = [
      ...rolesList.map((r) => r.toString().toUpperCase()),
      if (userJson['role'] != null) userJson['role'].toString().toUpperCase(),
    ];

    String parsedRole = 'patient';
    if (rawRoles.any(
      (r) =>
          r.contains('SYSTEM_ADMIN') ||
          r.contains('SYS_ADMIN') ||
          r == 'SYSTEM_ADMIN',
    )) {
      parsedRole = 'system_admin';
    } else if (rawRoles.any(
      (r) =>
          r.contains('HOSPITAL_ADMIN') ||
          r == 'ADMIN' ||
          r == 'HOSPITAL_DIRECTOR',
    )) {
      parsedRole = 'admin';
    } else if (rawRoles.any(
      (r) =>
          r.contains('DEPARTMENT_MANAGER') ||
          r.contains('DEPT_MANAGER') ||
          r == 'MANAGER',
    )) {
      parsedRole = 'manager';
    } else if (rawRoles.any((r) => r.contains('DOCTOR'))) {
      parsedRole = 'doctor';
    } else if (rawRoles.any((r) => r.contains('NURSE'))) {
      parsedRole = 'nurse';
    } else if (rawRoles.any(
      (r) => r.contains('RECEPTIONIST') || r.contains('RECEPTION'),
    )) {
      parsedRole = 'receptionist';
    } else {
      parsedRole = 'patient';
    }

    return UserModel(
      id: userJson['id']?.toString() ?? '',
      name: userJson['full_name'] ?? userJson['name'] ?? 'مستخدم PulseOps',
      email: userJson['email'] ?? '',
      phone: userJson['phone']?.toString() ?? '',
      role: parsedRole,
      isEmailVerified:
          userJson['is_email_verified'] as bool? ??
          userJson['isEmailVerified'] as bool? ??
          false,
      isPhoneVerified:
          userJson['is_phone_verified'] as bool? ??
          userJson['isPhoneVerified'] as bool? ??
          false,
      token: tokens['access_token']?.toString(),
      refreshToken: tokens['refresh_token']?.toString(),
      hospitalName: activeHospital?['name']?.toString(),
      hospitalId: activeHospital?['id']?.toString(),
      doctorId: (data['doctor_profile'] is Map)
          ? (data['doctor_profile'] as Map)['id']?.toString()
          : null,
      patientId: (data['patient_profile'] is Map)
          ? (data['patient_profile'] as Map)['id']?.toString()
          : null,
      gender: userJson['gender']?.toString() ??
          ((data['patient_profile'] is Map)
              ? (data['patient_profile'] as Map)['gender']?.toString()
              : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'is_email_verified': isEmailVerified,
      'is_phone_verified': isPhoneVerified,
      'token': token,
      'refresh_token': refreshToken,
      'hospital_name': hospitalName,
      'gender': gender,
    };
  }
}
