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

class ChatMessageModel {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool isTriageWarning;
  final String? recommendedDepartment;
  final List<String> quickActions;
  final PendingAssistantAction? pendingAction;

  const ChatMessageModel({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.isTriageWarning = false,
    this.recommendedDepartment,
    this.quickActions = const [],
    this.pendingAction,
  });

  ChatMessageModel copyWith({
    String? id,
    String? text,
    bool? isUser,
    DateTime? timestamp,
    bool? isTriageWarning,
    String? recommendedDepartment,
    List<String>? quickActions,
    PendingAssistantAction? pendingAction,
    bool clearPendingAction = false,
  }) {
    return ChatMessageModel(
      id: id ?? this.id,
      text: text ?? this.text,
      isUser: isUser ?? this.isUser,
      timestamp: timestamp ?? this.timestamp,
      isTriageWarning: isTriageWarning ?? this.isTriageWarning,
      recommendedDepartment:
          recommendedDepartment ?? this.recommendedDepartment,
      quickActions: quickActions ?? this.quickActions,
      pendingAction: clearPendingAction
          ? null
          : pendingAction ?? this.pendingAction,
    );
  }
}
