double _asDouble(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

int _asInt(dynamic value, [int fallback = 0]) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

DateTime? _asDate(dynamic value) {
  final raw = value?.toString();
  if (raw == null || raw.isEmpty) return null;
  return DateTime.tryParse(raw)?.toLocal();
}

class WalletTransaction {
  final String id;
  final String direction;
  final double amount;
  final double balanceAfter;
  final String category;
  final String? description;
  final DateTime? createdAt;

  const WalletTransaction({
    required this.id,
    required this.direction,
    required this.amount,
    required this.balanceAfter,
    required this.category,
    this.description,
    this.createdAt,
  });

  bool get isCredit => direction.toUpperCase() == 'CREDIT';

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    return WalletTransaction(
      id: json['id']?.toString() ?? '',
      direction: json['direction']?.toString() ?? 'DEBIT',
      amount: _asDouble(json['amount']),
      balanceAfter: _asDouble(json['balance_after']),
      category: json['category']?.toString() ?? '',
      description: json['description']?.toString(),
      createdAt: _asDate(json['created_at']),
    );
  }
}

class WalletSummary {
  final double balance;
  final String currency;
  final List<WalletTransaction> transactions;

  const WalletSummary({
    this.balance = 0,
    this.currency = 'EGP',
    this.transactions = const [],
  });

  factory WalletSummary.fromJson(Map<String, dynamic> json) {
    final raw = json['transactions'];
    return WalletSummary(
      balance: _asDouble(json['balance']),
      currency: json['currency']?.toString() ?? 'EGP',
      transactions: raw is List
          ? raw
                .whereType<Map>()
                .map(
                  (item) => WalletTransaction.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : const [],
    );
  }
}

class ConsultationMessage {
  final String id;
  final String senderId;
  final String senderRole;
  final String body;
  final DateTime? createdAt;

  const ConsultationMessage({
    required this.id,
    required this.senderId,
    this.senderRole = '',
    required this.body,
    this.createdAt,
  });

  factory ConsultationMessage.fromJson(Map<String, dynamic> json) {
    return ConsultationMessage(
      id: json['id']?.toString() ?? '',
      senderId: json['sender_id']?.toString() ?? '',
      senderRole: json['sender_role']?.toString().toLowerCase() ?? '',
      body: json['body']?.toString() ?? '',
      createdAt: _asDate(json['created_at']),
    );
  }
}

class ConsultationSession {
  final String id;
  final String doctorId;
  final String? doctorUserId;
  final String doctorName;
  final String doctorDepartment;
  final String patientId;
  final String? patientUserId;
  final String patientName;
  final String? appointmentId;
  final String status;
  final double fee;
  final String currency;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final DateTime? lastMessageAt;
  final List<ConsultationMessage> messages;

  const ConsultationSession({
    required this.id,
    required this.doctorId,
    this.doctorUserId,
    required this.doctorName,
    required this.doctorDepartment,
    required this.patientId,
    this.patientUserId,
    required this.patientName,
    this.appointmentId,
    required this.status,
    required this.fee,
    required this.currency,
    this.startedAt,
    this.endedAt,
    this.lastMessageAt,
    this.messages = const [],
  });

  bool get isActive => status.toUpperCase() == 'ACTIVE';

  factory ConsultationSession.fromJson(Map<String, dynamic> json) {
    final rawMessages = json['messages'];
    return ConsultationSession(
      id: json['id']?.toString() ?? '',
      doctorId: json['doctor_id']?.toString() ?? '',
      doctorUserId: json['doctor_user_id']?.toString(),
      doctorName: json['doctor_name']?.toString() ?? '',
      doctorDepartment: json['doctor_department']?.toString() ?? '',
      patientId: json['patient_id']?.toString() ?? '',
      patientUserId: json['patient_user_id']?.toString(),
      patientName: json['patient_name']?.toString() ?? '',
      appointmentId: json['appointment_id']?.toString(),
      status: json['status']?.toString() ?? 'ACTIVE',
      fee: _asDouble(json['fee']),
      currency: json['currency']?.toString() ?? 'EGP',
      startedAt: _asDate(json['started_at']),
      endedAt: _asDate(json['ended_at']),
      lastMessageAt: _asDate(json['last_message_at']),
      messages: rawMessages is List
          ? rawMessages
                .whereType<Map>()
                .map(
                  (item) =>
                      ConsultationMessage.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList()
          : const [],
    );
  }
}

class VitalSigns {
  final String id;
  final String? appointmentId;
  final int? systolic;
  final int? diastolic;
  final double? pulse;
  final double? temperatureC;
  final int? spo2;
  final double? weightKg;
  final int? heightCm;
  final String? notes;
  final DateTime? recordedAt;

  const VitalSigns({
    required this.id,
    this.appointmentId,
    this.systolic,
    this.diastolic,
    this.pulse,
    this.temperatureC,
    this.spo2,
    this.weightKg,
    this.heightCm,
    this.notes,
    this.recordedAt,
  });

  String get bloodPressure {
    if (systolic == null || diastolic == null) return '—';
    return '$systolic/$diastolic';
  }

  factory VitalSigns.fromJson(Map<String, dynamic> json) {
    return VitalSigns(
      id: json['id']?.toString() ?? '',
      appointmentId: json['appointment_id']?.toString(),
      systolic: json['systolic'] == null ? null : _asInt(json['systolic']),
      diastolic: json['diastolic'] == null ? null : _asInt(json['diastolic']),
      pulse: json['pulse'] == null ? null : _asDouble(json['pulse']),
      temperatureC: json['temperature_c'] == null
          ? null
          : _asDouble(json['temperature_c']),
      spo2: json['spo2'] == null ? null : _asInt(json['spo2']),
      weightKg: json['weight_kg'] == null
          ? null
          : _asDouble(json['weight_kg']),
      heightCm: json['height_cm'] == null ? null : _asInt(json['height_cm']),
      notes: json['notes']?.toString(),
      recordedAt: _asDate(json['recorded_at']),
    );
  }
}

class JourneyEventItem {
  final String id;
  final String eventType;
  final String? location;
  final String? note;
  final DateTime? createdAt;

  const JourneyEventItem({
    required this.id,
    required this.eventType,
    this.location,
    this.note,
    this.createdAt,
  });

  factory JourneyEventItem.fromJson(Map<String, dynamic> json) {
    return JourneyEventItem(
      id: json['id']?.toString() ?? '',
      eventType: json['event_type']?.toString() ?? '',
      location: json['location']?.toString(),
      note: json['note']?.toString(),
      createdAt: _asDate(json['created_at']),
    );
  }
}

class JourneyData {
  final String appointmentId;
  final String status;
  final Map<String, dynamic> appointment;
  final List<JourneyEventItem> events;

  const JourneyData({
    this.appointmentId = '',
    this.status = '',
    this.appointment = const {},
    this.events = const [],
  });

  factory JourneyData.fromJson(Map<String, dynamic> json) {
    final appointment = json['appointment'] is Map
        ? Map<String, dynamic>.from(json['appointment'] as Map)
        : <String, dynamic>{};
    final raw = json['events'];
    return JourneyData(
      appointmentId: appointment['id']?.toString() ?? '',
      status: json['status']?.toString() ?? appointment['status']?.toString() ?? '',
      appointment: appointment,
      events: raw is List
          ? raw
                .whereType<Map>()
                .map(
                  (item) =>
                      JourneyEventItem.fromJson(Map<String, dynamic>.from(item)),
                )
                .toList()
          : const [],
    );
  }
}

class RatingData {
  final String id;
  final String? appointmentId;
  final int? doctorStars;
  final int? receptionistStars;
  final String? comment;
  final DateTime? createdAt;

  const RatingData({
    required this.id,
    this.appointmentId,
    this.doctorStars,
    this.receptionistStars,
    this.comment,
    this.createdAt,
  });

  factory RatingData.fromJson(Map<String, dynamic> json) {
    return RatingData(
      id: json['id']?.toString() ?? '',
      appointmentId: json['appointment_id']?.toString(),
      doctorStars: json['doctor_stars'] == null
          ? null
          : _asInt(json['doctor_stars']),
      receptionistStars: json['receptionist_stars'] == null
          ? null
          : _asInt(json['receptionist_stars']),
      comment: json['comment']?.toString(),
      createdAt: _asDate(json['created_at']),
    );
  }
}

class DoctorProfileData {
  final String doctorId;
  final double consultationFee;
  final double chatFee;
  final String currency;
  final bool chatEnabled;
  final double rating;
  final int reviewsCount;

  const DoctorProfileData({
    required this.doctorId,
    required this.consultationFee,
    required this.chatFee,
    required this.currency,
    required this.chatEnabled,
    required this.rating,
    required this.reviewsCount,
  });

  factory DoctorProfileData.fromJson(Map<String, dynamic> json) {
    return DoctorProfileData(
      doctorId: json['doctor_id']?.toString() ?? '',
      consultationFee: _asDouble(json['consultation_fee']),
      chatFee: _asDouble(json['chat_fee']),
      currency: json['currency']?.toString() ?? 'EGP',
      chatEnabled: json['chat_enabled'] != false,
      rating: _asDouble(json['rating']),
      reviewsCount: _asInt(json['reviews_count']),
    );
  }
}

class DoctorAffiliation {
  final String doctorId;
  final String hospitalId;
  final String hospitalName;
  final String city;
  final String department;
  final bool isActive;
  final int todayAppointments;
  final int upcomingAppointments;
  final bool isCurrent;
  final DoctorProfileData? profile;

  const DoctorAffiliation({
    required this.doctorId,
    required this.hospitalId,
    required this.hospitalName,
    required this.city,
    required this.department,
    required this.isActive,
    required this.todayAppointments,
    required this.upcomingAppointments,
    required this.isCurrent,
    this.profile,
  });

  factory DoctorAffiliation.fromJson(Map<String, dynamic> json) {
    final hospital = json['hospital'] is Map
        ? Map<String, dynamic>.from(json['hospital'] as Map)
        : <String, dynamic>{};
    return DoctorAffiliation(
      doctorId: json['doctor_id']?.toString() ?? '',
      hospitalId: hospital['id']?.toString() ?? '',
      hospitalName: hospital['name']?.toString() ?? '',
      city: hospital['city']?.toString() ?? '',
      department: json['department']?.toString() ?? '',
      isActive: json['is_active'] != false,
      todayAppointments: _asInt(json['today_appointments']),
      upcomingAppointments: _asInt(json['upcoming_appointments']),
      isCurrent: json['is_current'] == true,
      profile: json['profile'] is Map
          ? DoctorProfileData.fromJson(
              Map<String, dynamic>.from(json['profile'] as Map),
            )
          : null,
    );
  }
}

class TeamMember {
  final String userId;
  final String fullName;
  final String email;
  final String? phone;
  final String role;
  final String? departmentId;
  final bool isActive;

  const TeamMember({
    required this.userId,
    required this.fullName,
    required this.email,
    this.phone,
    required this.role,
    this.departmentId,
    required this.isActive,
  });

  factory TeamMember.fromJson(Map<String, dynamic> json) {
    return TeamMember(
      userId: json['user_id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      role: json['role']?.toString() ?? '',
      departmentId: json['department_id']?.toString(),
      isActive: json['is_active'] != false,
    );
  }
}

class CandidateUser {
  final String id;
  final String fullName;
  final String email;
  final String? phone;
  final String? currentRole;
  final List<String> currentRoles;

  const CandidateUser({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone,
    this.currentRole,
    this.currentRoles = const [],
  });

  factory CandidateUser.fromJson(Map<String, dynamic> json) {
    final roles = json['current_roles'];
    return CandidateUser(
      id: json['id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      currentRole: json['current_role']?.toString(),
      currentRoles: roles is List
          ? roles.map((role) => role.toString()).toList()
          : const [],
    );
  }
}

class SystemAdminAccount {
  final String userId;
  final String fullName;
  final String email;
  final String? phone;
  final bool isActive;
  final bool isSelf;

  const SystemAdminAccount({
    required this.userId,
    required this.fullName,
    required this.email,
    this.phone,
    required this.isActive,
    required this.isSelf,
  });

  factory SystemAdminAccount.fromJson(Map<String, dynamic> json) {
    return SystemAdminAccount(
      userId: json['user_id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      isActive: json['is_active'] != false,
      isSelf: json['is_self'] == true,
    );
  }
}

class AdminHospitalOption {
  final String id;
  final String name;
  final String nameAr;
  final String city;

  const AdminHospitalOption({
    required this.id,
    required this.name,
    required this.nameAr,
    this.city = '',
  });

  String localizedName(bool isAr) {
    if (isAr && nameAr.trim().isNotEmpty) return nameAr;
    return name.trim().isNotEmpty ? name : (nameAr.isNotEmpty ? nameAr : '—');
  }

  factory AdminHospitalOption.fromJson(Map<String, dynamic> json) {
    return AdminHospitalOption(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      nameAr:
          json['name_ar']?.toString() ??
          json['nameAr']?.toString() ??
          json['name']?.toString() ??
          '',
      city: json['city']?.toString() ?? '',
    );
  }
}

class SimpleUser {
  final String id;
  final String fullName;
  final String email;

  const SimpleUser({
    required this.id,
    required this.fullName,
    required this.email,
  });

  factory SimpleUser.fromJson(Map<String, dynamic> json) {
    return SimpleUser(
      id: json['id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
    );
  }
}

class DepartmentOption {
  final String id;
  final String name;
  final String code;

  const DepartmentOption({
    required this.id,
    required this.name,
    this.code = '',
  });

  factory DepartmentOption.fromJson(Map<String, dynamic> json) {
    return DepartmentOption(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
    );
  }
}

class DepartmentReport {
  final String department;
  final int total;
  final int waiting;
  final int inConsultation;
  final int completed;
  final int cancelled;

  const DepartmentReport({
    required this.department,
    required this.total,
    required this.waiting,
    required this.inConsultation,
    required this.completed,
    required this.cancelled,
  });

  factory DepartmentReport.fromJson(Map<String, dynamic> json) {
    return DepartmentReport(
      department: json['department']?.toString() ?? '',
      total: _asInt(json['total']),
      waiting: _asInt(json['waiting']),
      inConsultation: _asInt(json['in_consultation']),
      completed: _asInt(json['completed']),
      cancelled: _asInt(json['cancelled']),
    );
  }
}

class OperationsReport {
  final String date;
  final int totalAppointments;
  final int checkedIn;
  final Map<String, int> statusCounts;
  final List<DepartmentReport> departments;
  final double averageWaitMinutes;
  final double averageConsultationMinutes;
  final List<String> bottlenecks;
  final double revenue;
  final double refunds;
  final double averageRating;
  final int ratingsCount;

  const OperationsReport({
    required this.date,
    required this.totalAppointments,
    required this.checkedIn,
    required this.statusCounts,
    required this.departments,
    required this.averageWaitMinutes,
    required this.averageConsultationMinutes,
    required this.bottlenecks,
    required this.revenue,
    required this.refunds,
    required this.averageRating,
    required this.ratingsCount,
  });

  factory OperationsReport.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status_counts'];
    final rawDepartments = json['departments'];
    final rawBottlenecks = json['bottlenecks'];
    return OperationsReport(
      date: json['date']?.toString() ?? '',
      totalAppointments: _asInt(json['total_appointments']),
      checkedIn: _asInt(json['checked_in']),
      statusCounts: rawStatus is Map
          ? rawStatus.map(
              (key, value) => MapEntry(key.toString(), _asInt(value)),
            )
          : const {},
      departments: rawDepartments is List
          ? rawDepartments
                .whereType<Map>()
                .map(
                  (item) => DepartmentReport.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : const [],
      averageWaitMinutes: _asDouble(json['average_wait_minutes']),
      averageConsultationMinutes: _asDouble(
        json['average_consultation_minutes'],
      ),
      bottlenecks: rawBottlenecks is List
          ? rawBottlenecks.map((item) => item.toString()).toList()
          : const [],
      revenue: _asDouble(json['revenue']),
      refunds: _asDouble(json['refunds']),
      averageRating: _asDouble(json['average_rating']),
      ratingsCount: _asInt(json['ratings_count']),
    );
  }
}
