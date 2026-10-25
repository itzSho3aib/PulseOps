import 'package:flutter_test/flutter_test.dart';
import 'package:pulseops_flutter/features/assistant/models/chat_message_model.dart';

void main() {
  test('parses a pending cancellation with its real summary fields', () {
    final action = PendingAssistantAction.fromJson({
      'action_id': 'action-1',
      'action': 'CANCEL',
      'expires_at': '2026-10-21T07:07:54.000Z',
      'summary': {
        'doctor_name': 'Dr. Youssef El-Sherif',
        'department_name': 'Cardiology',
        'date': '2026-10-21',
        'start_time': '08:00',
      },
    });

    expect(action.actionId, 'action-1');
    expect(action.action, 'CANCEL');
    expect(action.isCancellation, isTrue);
    expect(action.doctorName, 'Dr. Youssef El-Sherif');
    expect(action.departmentName, 'Cardiology');
    expect(action.date, '2026-10-21');
    expect(action.startTime, '08:00');
    expect(action.expiresAt, isNotNull);
  });

  test('parses cancel-all count without inventing missing fields', () {
    final action = PendingAssistantAction.fromJson({
      'action_id': 'action-2',
      'action': 'CANCEL_ALL',
      'summary': {'count': 3, 'appointments': []},
    });

    expect(action.count, 3);
    expect(action.isCancellation, isTrue);
    expect(action.doctorName, isNull);
    expect(action.date, isNull);
  });

  test('clearing a handled action also clears its old chips', () {
    final message = ChatMessageModel(
      id: 'm1',
      text: 'Prepared',
      isUser: false,
      timestamp: DateTime(2026),
      quickActions: const ['Confirm'],
      pendingAction: const PendingAssistantAction(
        actionId: 'a1',
        action: 'BOOK',
      ),
    );

    final cleared = message.copyWith(
      clearPendingAction: true,
      quickActions: const [],
    );
    expect(cleared.pendingAction, isNull);
    expect(cleared.quickActions, isEmpty);
  });
}
