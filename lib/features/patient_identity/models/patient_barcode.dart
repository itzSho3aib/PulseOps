class PatientBarcode {
  final String patientName;
  final String patientIdentifier;
  final String barcodeValue;
  final String symbology;

  const PatientBarcode({
    required this.patientName,
    required this.patientIdentifier,
    required this.barcodeValue,
    required this.symbology,
  });

  factory PatientBarcode.fromJson(Map<String, dynamic> json) => PatientBarcode(
    patientName: json['patient_name']?.toString() ?? '',
    patientIdentifier: json['patient_identifier']?.toString() ?? '',
    barcodeValue: json['barcode_value']?.toString() ?? '',
    symbology: json['symbology']?.toString() ?? 'CODE128',
  );
}

class BarcodeLookup {
  final String patientName;
  final String patientIdentifier;
  final String appointmentId;
  final String appointmentDate;
  final String startTime;
  final String doctorName;
  final String departmentName;
  final String eligibility;
  final bool canCheckIn;

  const BarcodeLookup({
    required this.patientName,
    required this.patientIdentifier,
    required this.appointmentId,
    required this.appointmentDate,
    required this.startTime,
    required this.doctorName,
    required this.departmentName,
    required this.eligibility,
    required this.canCheckIn,
  });

  factory BarcodeLookup.fromJson(Map<String, dynamic> json) {
    final patient = Map<String, dynamic>.from(
      json['patient'] as Map? ?? const {},
    );
    final appointment = Map<String, dynamic>.from(
      json['appointment'] as Map? ?? const {},
    );
    final doctor = Map<String, dynamic>.from(
      appointment['doctor'] as Map? ?? const {},
    );
    final department = Map<String, dynamic>.from(
      appointment['department'] as Map? ?? const {},
    );
    return BarcodeLookup(
      patientName: patient['name']?.toString() ?? '',
      patientIdentifier: patient['patient_identifier']?.toString() ?? '',
      appointmentId: appointment['id']?.toString() ?? '',
      appointmentDate: appointment['date']?.toString() ?? '',
      startTime: appointment['start_time']?.toString() ?? '',
      doctorName: doctor['name']?.toString() ?? '',
      departmentName: department['name']?.toString() ?? '',
      eligibility: json['eligibility']?.toString() ?? 'NOT_ELIGIBLE',
      canCheckIn: json['can_check_in'] == true,
    );
  }
}

class BarcodeCheckInReceipt {
  final String appointmentStatus;
  final String? ticketNumber;

  const BarcodeCheckInReceipt({
    required this.appointmentStatus,
    this.ticketNumber,
  });

  factory BarcodeCheckInReceipt.fromJson(Map<String, dynamic> json) {
    final appointment = Map<String, dynamic>.from(
      json['appointment'] as Map? ?? const {},
    );
    final queueEntry = Map<String, dynamic>.from(
      json['queue_entry'] as Map? ?? const {},
    );
    return BarcodeCheckInReceipt(
      appointmentStatus: appointment['status']?.toString() ?? '',
      ticketNumber: queueEntry['ticket_number']?.toString(),
    );
  }
}
