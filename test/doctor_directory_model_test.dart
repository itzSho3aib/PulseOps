import 'package:flutter_test/flutter_test.dart';
import 'package:pulseops_flutter/features/appointments/models/appointment_model.dart';
import 'package:pulseops_flutter/features/assistant/models/chat_message_model.dart';

void main() {
  test('doctor model parses hospital and department metadata', () {
    final doctor = DoctorModel.fromJson({
      'id': 'doctor-1',
      'name': 'Dr. Aya El-Banna',
      'title': 'Consultant Cardiologist',
      'hospital_id': 'hospital-1',
      'hospital': {
        'id': 'hospital-1',
        'name': 'Giza Specialist Hospital',
        'code': 'GIZA',
      },
      'department': {'id': 'dept-1', 'name': 'Cardiology', 'code': 'CARD'},
    });

    expect(doctor.hospitalId, 'hospital-1');
    expect(doctor.hospitalName, 'Giza Specialist Hospital');
    expect(doctor.departmentCode, 'CARD');
    expect(doctor.localizedDepartment(true), 'القلب والأوعية الدموية');
    expect(doctor.hospitalIds, ['hospital-1']);
  });

  test('pending assistant booking parses hospital name', () {
    final action = PendingAssistantAction.fromJson({
      'action_id': 'action-1',
      'action': 'BOOK',
      'summary': {
        'doctor_name': 'Dr. Aya El-Banna',
        'department_name': 'Cardiology',
        'hospital_name': 'Giza Specialist Hospital',
        'date': '2026-10-23',
        'start_time': '13:00',
      },
    });

    expect(action.hospitalName, 'Giza Specialist Hospital');
    expect(action.isBooking, isTrue);
  });
}
