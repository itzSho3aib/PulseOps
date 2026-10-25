enum NotificationType { turn, approaching, bookingConfirmed, delay, info }

class InAppNotification {
  final String id;
  final String title;
  final String body;
  final DateTime timestamp;
  final NotificationType type;
  final bool isRead;
  final String? actionRoute;

  /// Raw server event type (for example `appointment.created`) used to render a
  /// localized copy of the stored English template.
  final String typeKey;

  /// Server payload with the structured fields needed for localization.
  final Map<String, dynamic>? payload;

  const InAppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    required this.type,
    this.isRead = false,
    this.actionRoute,
    this.typeKey = '',
    this.payload,
  });

  InAppNotification copyWith({
    String? id,
    String? title,
    String? body,
    DateTime? timestamp,
    NotificationType? type,
    bool? isRead,
    String? actionRoute,
    String? typeKey,
    Map<String, dynamic>? payload,
  }) {
    return InAppNotification(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      isRead: isRead ?? this.isRead,
      actionRoute: actionRoute ?? this.actionRoute,
      typeKey: typeKey ?? this.typeKey,
      payload: payload ?? this.payload,
    );
  }
}
