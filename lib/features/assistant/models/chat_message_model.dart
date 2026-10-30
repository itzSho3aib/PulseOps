class PendingAssistantAction {
  final String actionId;
  final String action;
  final String? doctorName;
  final String? departmentName;
  final String? hospitalName;
  final String? date;
  final String? startTime;
  final int? count;
  final DateTime? expiresAt;

  const PendingAssistantAction({
    required this.actionId,
    required this.action,
    this.doctorName,
    this.departmentName,
    this.hospitalName,
    this.date,
    this.startTime,
    this.count,
    this.expiresAt,
  });

  bool get isCancellation => action == 'CANCEL' || action == 'CANCEL_ALL';

  bool get isReschedule => action == 'RESCHEDULE';

  bool get isBooking => action == 'BOOK';

  factory PendingAssistantAction.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] is Map
        ? Map<String, dynamic>.from(json['summary'])
        : <String, dynamic>{};
    final rawCount = summary['count'] ?? json['count'];
    return PendingAssistantAction(
      actionId: json['action_id']?.toString() ?? '',
      action: json['action']?.toString().toUpperCase() ?? '',
      doctorName: summary['doctor_name']?.toString(),
      departmentName: summary['department_name']?.toString(),
      hospitalName: summary['hospital_name']?.toString(),
      date: summary['date']?.toString(),
      startTime: summary['start_time']?.toString(),
      count: rawCount is num
          ? rawCount.toInt()
          : int.tryParse(rawCount?.toString() ?? ''),
      expiresAt: DateTime.tryParse(json['expires_at']?.toString() ?? ''),
    );
  }
}

class RecommendedDoctorInfo {
  final String doctorId;
  final String doctorNameAr;
  final String doctorNameEn;
  final String departmentAr;
  final String departmentEn;
  final String hospitalId;
  final String hospitalNameAr;
  final String hospitalNameEn;
  final String titleAr;
  final String titleEn;
  final String avatarAsset;
  final double rating;
  final int reviewsCount;
  final double fee;
  final String clinicRoom;
  final String nextAvailableSlot;

  const RecommendedDoctorInfo({
    required this.doctorId,
    required this.doctorNameAr,
    required this.doctorNameEn,
    required this.departmentAr,
    required this.departmentEn,
    this.hospitalId = '',
    this.hospitalNameAr = '',
    this.hospitalNameEn = '',
    required this.titleAr,
    required this.titleEn,
    this.avatarAsset = '',
    this.rating = 4.9,
    this.reviewsCount = 142,
    this.fee = 350.0,
    this.clinicRoom = 'عيادة كشف • الاستشاريين',
    this.nextAvailableSlot = 'متاح اليوم',
  });
}

class ChatMessageModel {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool isTriageWarning;
  final String? recommendedDepartment;
  final List<RecommendedDoctorInfo> recommendedDoctors;
  final List<String> quickActions;
  final PendingAssistantAction? pendingAction;

  RecommendedDoctorInfo? get recommendedDoctor =>
      recommendedDoctors.isNotEmpty ? recommendedDoctors.first : null;

  ChatMessageModel({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.isTriageWarning = false,
    this.recommendedDepartment,
    List<RecommendedDoctorInfo> recommendedDoctors = const [],
    RecommendedDoctorInfo? recommendedDoctor,
    this.quickActions = const [],
    this.pendingAction,
  }) : recommendedDoctors = recommendedDoctors.isNotEmpty
            ? recommendedDoctors
            : (recommendedDoctor != null ? [recommendedDoctor] : const []);

  ChatMessageModel copyWith({
    String? id,
    String? text,
    bool? isUser,
    DateTime? timestamp,
    bool? isTriageWarning,
    String? recommendedDepartment,
    List<RecommendedDoctorInfo>? recommendedDoctors,
    RecommendedDoctorInfo? recommendedDoctor,
    List<String>? quickActions,
    PendingAssistantAction? pendingAction,
    bool clearPendingAction = false,
  }) {
    final docs = recommendedDoctors ??
        (recommendedDoctor != null ? [recommendedDoctor] : this.recommendedDoctors);
    return ChatMessageModel(
      id: id ?? this.id,
      text: text ?? this.text,
      isUser: isUser ?? this.isUser,
      timestamp: timestamp ?? this.timestamp,
      isTriageWarning: isTriageWarning ?? this.isTriageWarning,
      recommendedDepartment:
          recommendedDepartment ?? this.recommendedDepartment,
      recommendedDoctors: docs,
      quickActions: quickActions ?? this.quickActions,
      pendingAction: clearPendingAction
          ? null
          : pendingAction ?? this.pendingAction,
    );
  }
}
