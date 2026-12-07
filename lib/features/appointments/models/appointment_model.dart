class AppointmentModel {
  final String id;
  final String doctorName;
  final String doctorSpecialty;
  final String? specialtyAr;
  final String? specialtyEn;
  final String department;
  final String? patientName;
  final String? patientPhone;
  final DateTime dateTime;
  final DateTime? endTime;
  final String status; // 'confirmed', 'completed', 'cancelled', 'in_progress'
  final String clinicRoom;
  final double fee;
  final String? ticketNumber;
  final String? notes;
  final String? hospitalId;
  final String? hospitalName;
  final String? doctorId;
  final String? paymentStatus;
  final double? paymentAmount;
  final double? paymentOriginalAmount;
  final double? paymentDiscount;
  final int paymentDiscountPercent;
  final String? paymentMethod;
  final bool paymentRefundPending;

  const AppointmentModel({
    required this.id,
    required this.doctorName,
    required this.doctorSpecialty,
    this.specialtyAr,
    this.specialtyEn,
    required this.department,
    this.patientName,
    this.patientPhone,
    required this.dateTime,
    this.endTime,
    this.status = 'confirmed',
    this.clinicRoom = '',
    this.fee = 0,
    this.ticketNumber,
    this.notes,
    this.hospitalId,
    this.hospitalName,
    this.doctorId,
    this.paymentStatus,
    this.paymentAmount,
    this.paymentOriginalAmount,
    this.paymentDiscount,
    this.paymentDiscountPercent = 0,
    this.paymentMethod,
    this.paymentRefundPending = false,
  });

  /// The appointment is over once its end time passes. A booked slot that
  /// ended earlier today must not be presented as an upcoming appointment.
  DateTime get effectiveEndTime =>
      endTime ?? dateTime.add(const Duration(minutes: 30));

  bool get hasEnded => effectiveEndTime.isBefore(DateTime.now());

  bool get isUpcoming {
    if (status == 'cancelled' ||
        status == 'completed' ||
        status == 'no_show') {
      return false;
    }
    // A patient who already checked in remains part of the live journey even
    // when the scheduled slot has technically ended.
    if (const {
      'arrived',
      'waiting',
      'serving',
      'in_consultation',
    }.contains(status)) {
      return true;
    }
    return effectiveEndTime.isAfter(DateTime.now());
  }

  bool get isCompleted => status == 'completed';

  bool get canRefund =>
      isUpcoming &&
      const {'booked', 'confirmed', 'arrived', 'waiting'}.contains(status);

  bool get canRate => isCompleted;

  bool get canChat => doctorId != null && doctorId!.isNotEmpty;

  bool get isPaid => (paymentStatus ?? '').toUpperCase() == 'PAID';

  bool get isOnlinePayment =>
      (paymentMethod ?? '').toUpperCase() == 'STRIPE';

  bool get isReceptionPayment =>
      (paymentMethod ?? '').toUpperCase() == 'CASH' ||
      (paymentMethod ?? '').toUpperCase() == 'CARD' ||
      (paymentMethod ?? '').toUpperCase() == 'INSURANCE';

  bool get needsPayment =>
      isUpcoming &&
      !isPaid &&
      paymentStatus != 'REFUNDED' &&
      paymentStatus != 'REFUND_PENDING';

  bool get hasDiscount => (paymentDiscount ?? 0) > 0;

  double get payableAmount => paymentAmount ?? fee;

  /// Any upcoming unpaid booking can be paid online via Paymob Egypt or Wallet.
  bool get canPayOnline => needsPayment;

  /// The doctor's specialty (title) in the user's language; falls back to the department.
  String getLocalizedSpecialty(bool isAr) {
    final byLang = (isAr ? specialtyAr : specialtyEn)?.trim() ?? '';
    if (byLang.isNotEmpty) return byLang;
    final any = doctorSpecialty.trim();
    if (any.isNotEmpty) return any;
    return getLocalizedDepartment(isAr);
  }

  String getLocalizedDepartment(bool isAr) {
    final lower = department.toLowerCase().trim();
    if (isAr) {
      if (lower.contains('neuro') ||
          lower.contains('أعصاب') ||
          lower.contains('اعصاب')) {
        return 'المخ والأعصاب';
      } else if (lower.contains('cardio') || lower.contains('قلب')) {
        return 'أمراض القلب';
      } else if (lower.contains('internal') || lower.contains('باطن')) {
        return 'الباطنة العامة';
      } else if (lower.contains('ortho') || lower.contains('عظام')) {
        return 'العظام';
      } else if (lower.contains('pediatric') ||
          lower.contains('أطفال') ||
          lower.contains('اطفال')) {
        return 'الأطفال';
      } else if (lower.contains('derma') || lower.contains('جلد')) {
        return 'الجلدية';
      } else if (lower.contains('gyn') ||
          lower.contains('نساء') ||
          lower.contains('توليد')) {
        return 'النساء والتوليد';
      } else if (lower.contains('ophthal') || lower.contains('عيون')) {
        return 'العيون';
      } else if (lower.contains('ent') ||
          lower.contains('أنف') ||
          lower.contains('انف')) {
        return 'الأنف والأذن والحنجرة';
      } else if (lower.contains('surg') || lower.contains('جراح')) {
        return 'الجراحة العامة';
      } else if (lower.contains('dent') ||
          lower.contains('أسنان') ||
          lower.contains('اسنان')) {
        return 'طب الأسنان';
      } else if (lower.contains('emerg') || lower.contains('طوارئ')) {
        return 'طوارئ المستشفى';
      }
      return department.isNotEmpty ? department : '—';
    } else {
      if (lower.contains('neuro') ||
          lower.contains('أعصاب') ||
          lower.contains('اعصاب')) {
        return 'Neurology Clinic';
      } else if (lower.contains('cardio') || lower.contains('قلب')) {
        return 'Cardiology Clinic';
      } else if (lower.contains('internal') || lower.contains('باطن')) {
        return 'Internal Medicine';
      } else if (lower.contains('ortho') || lower.contains('عظام')) {
        return 'Orthopedics Clinic';
      } else if (lower.contains('pediatric') ||
          lower.contains('أطفال') ||
          lower.contains('اطفال')) {
        return 'Pediatrics Clinic';
      } else if (lower.contains('derma') || lower.contains('جلد')) {
        return 'Dermatology Clinic';
      } else if (lower.contains('gyn') ||
          lower.contains('نساء') ||
          lower.contains('توليد')) {
        return 'Obstetrics & Gynecology';
      } else if (lower.contains('ophthal') || lower.contains('عيون')) {
        return 'Ophthalmology Clinic';
      } else if (lower.contains('ent') ||
          lower.contains('أنف') ||
          lower.contains('انف')) {
        return 'ENT Clinic';
      } else if (lower.contains('surg') || lower.contains('جراح')) {
        return 'General Surgery';
      } else if (lower.contains('dent') ||
          lower.contains('أسنان') ||
          lower.contains('اسنان')) {
        return 'Dental Clinic';
      } else if (lower.contains('emerg') || lower.contains('طوارئ')) {
        return 'Emergency Department';
      }
      return department.isNotEmpty ? department : '—';
    }
  }

  static const Map<String, String> _doctorNameEnToAr = {
    'rania el-banna': 'د. رانيا البنا',
    'ziad el-banna': 'د. زياد البنا',
    'khaled el-sawy': 'د. خالد الصاوي',
    'salma kamel': 'د. سلمى كامل',
    'heba magdy': 'د. هبة مجدي',
    'sameh sobhy': 'د. سامح صبحي',
    'hany adel': 'د. هاني عادل',
    'hassan kamel': 'د. حسن كامل',
    'ahmed hassan': 'د. أحمد حسن',
    'aya el-banna': 'د. آية البنا',
    'hany kamel': 'د. هاني كامل',
    'omar sobhy': 'د. عمر صبحي',
    'sherif el-banna': 'د. شريف البنا',
    'tamer kamel': 'د. تامر كامل',
    'mostafa el-banna': 'د. مصطفى البنا',
    'sarah mansour': 'د. سارة منصور',
    'nour kamel': 'د. نور كامل',
    'rania sobhy': 'د. رانيا صبحي',
    'rania kamel': 'د. رانيا كامل',
    'sherif kamel': 'د. شريف كامل',
    'amr el-banna': 'د. عمرو البنا',
    'nada kamel': 'د. ندى كامل',
    'ibrahim fawzy': 'د. إبراهيم فوزي',
    'farida sobhy': 'د. فريدة صبحي',
    'hany sobhy': 'د. هاني صبحي',
    'tamer el-banna': 'د. تامر البنا',
  };

  String getLocalizedDoctorName(bool isAr) {
    if (doctorName.trim().isEmpty) return '—';
    if (isAr) {
      final clean = doctorName.toLowerCase().replaceFirst(RegExp(r'^(dr\.?|د\.?)\s*'), '').trim();
      if (_doctorNameEnToAr.containsKey(clean)) {
        return _doctorNameEnToAr[clean]!;
      }
      if (doctorName.startsWith('د.')) return doctorName;
      return doctorName
          .replaceFirst(RegExp(r'^Dr\.?\s*'), 'د. ')
          .replaceFirst(RegExp(r'^(?!د\.)'), 'د. ');
    }
    final withoutArabicPrefix = doctorName.replaceFirst(
      RegExp(r'^د\.?\s*'),
      '',
    );
    return withoutArabicPrefix.startsWith('Dr.')
        ? withoutArabicPrefix
        : 'Dr. $withoutArabicPrefix';
  }

  String getLocalizedClinicRoom(bool isAr) {
    if (clinicRoom.trim().isEmpty) return '—';
    if (isAr) {
      var val = clinicRoom;
      if (val.contains('Main Hospital – Cardiology Clinic')) {
        return 'المستشفى الرئيسي • عيادة القلب';
      }
      if (val.contains('Outpatient Building – Clinic 204')) {
        return 'مبنى العيادات الخارجية • عيادة 204';
      }
      return val
          .replaceAll('Main Hospital', 'المستشفى الرئيسي')
          .replaceAll('Cardiology Clinic', 'عيادة القلب')
          .replaceAll('Cardiology', 'القلب')
          .replaceAll('Clinic', 'عيادة')
          .replaceAll('Building', 'مبنى')
          .replaceAll('Outpatient', 'العيادات الخارجية');
    }
    return clinicRoom
        .replaceAll('عيادة', 'Clinic')
        .replaceAll('مبنى', 'Building');
  }

  String getLocalizedHospitalName(bool isAr) {
    final hosp = (hospitalName ?? '').trim();
    if (hosp.isEmpty) return isAr ? 'مستشفى نبض' : 'PulseOps Hospital';
    if (!isAr) return hosp;
    if (hosp.contains('General') || hosp.contains('العام')) {
      return 'مستشفى نبض العام';
    }
    if (hosp.contains('International') || hosp.contains('الدولي')) {
      return 'مستشفى نبض الدولي';
    }
    if (hosp.toLowerCase().contains('pulseops')) {
      return 'مستشفى نبض';
    }
    return hosp;
  }

  String getLocalizedStatus(bool isAr) {
    final lower = status.toLowerCase();
    if (isAr) {
      switch (lower) {
        case 'booked':
          return 'محجوز';
        case 'confirmed':
          return 'مؤكد';
        case 'arrived':
          return 'تم الوصول';
        case 'waiting':
          return 'في الانتظار';
        case 'called':
          return 'تم النداء';
        case 'in_consultation':
        case 'in_progress':
        case 'serving':
          return 'داخل الكشف';
        case 'completed':
          return 'مكتمل';
        case 'cancelled':
          return 'ملغي';
        case 'no_show':
          return 'لم يحضر';
        default:
          return 'مجدول';
      }
    } else {
      switch (lower) {
        case 'booked':
          return 'Booked';
        case 'confirmed':
          return 'Confirmed';
        case 'arrived':
          return 'Arrived';
        case 'waiting':
          return 'Waiting';
        case 'called':
          return 'Called';
        case 'in_consultation':
        case 'in_progress':
        case 'serving':
          return 'In consultation';
        case 'completed':
          return 'Completed';
        case 'cancelled':
          return 'Cancelled';
        case 'no_show':
          return 'No-show';
        default:
          return 'Scheduled';
      }
    }
  }

  String get doctorAvatarAsset =>
      DoctorModel.avatarAssetForName(doctorName, doctorId ?? id);

  AppointmentModel copyWith({
    String? id,
    String? doctorName,
    String? doctorSpecialty,
    String? specialtyAr,
    String? specialtyEn,
    String? department,
    String? patientName,
    String? patientPhone,
    DateTime? dateTime,
    DateTime? endTime,
    String? status,
    String? clinicRoom,
    double? fee,
    String? ticketNumber,
    String? notes,
    String? hospitalId,
    String? hospitalName,
    String? doctorId,
    String? paymentStatus,
    double? paymentAmount,
    double? paymentOriginalAmount,
    double? paymentDiscount,
    int? paymentDiscountPercent,
    String? paymentMethod,
    bool? paymentRefundPending,
  }) {
    return AppointmentModel(
      id: id ?? this.id,
      doctorName: doctorName ?? this.doctorName,
      doctorSpecialty: doctorSpecialty ?? this.doctorSpecialty,
      specialtyAr: specialtyAr ?? this.specialtyAr,
      specialtyEn: specialtyEn ?? this.specialtyEn,
      department: department ?? this.department,
      patientName: patientName ?? this.patientName,
      patientPhone: patientPhone ?? this.patientPhone,
      dateTime: dateTime ?? this.dateTime,
      endTime: endTime ?? this.endTime,
      status: status ?? this.status,
      clinicRoom: clinicRoom ?? this.clinicRoom,
      fee: fee ?? this.fee,
      ticketNumber: ticketNumber ?? this.ticketNumber,
      notes: notes ?? this.notes,
      hospitalId: hospitalId ?? this.hospitalId,
      hospitalName: hospitalName ?? this.hospitalName,
      doctorId: doctorId ?? this.doctorId,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentAmount: paymentAmount ?? this.paymentAmount,
      paymentOriginalAmount:
          paymentOriginalAmount ?? this.paymentOriginalAmount,
      paymentDiscount: paymentDiscount ?? this.paymentDiscount,
      paymentDiscountPercent:
          paymentDiscountPercent ?? this.paymentDiscountPercent,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentRefundPending:
          paymentRefundPending ?? this.paymentRefundPending,
    );
  }

  /// Adds the Arabic doctor prefix without inventing or rewriting a name.
  static String _toArabicDoctorName(String? englishName) {
    if (englishName == null || englishName.trim().isEmpty) return '';
    final name = englishName.trim();
    if (name.startsWith('د.')) return name;
    return name
        .replaceFirst(RegExp(r'^Dr\.?\s*'), 'د. ')
        .replaceFirst(RegExp(r'^(?!د\.)'), 'د. ');
  }

  static Map<String, dynamic>? _asMap(Object? v) =>
      v is Map ? Map<String, dynamic>.from(v) : null;

  factory AppointmentModel.fromBackendJson(Map<String, dynamic> json) {
    final doc = _asMap(json['doctor']);
    final dept = _asMap(json['department']);
    final clinic = _asMap(json['clinic']);
    final hosp = _asMap(json['hospital']);
    final patient = _asMap(json['patient']);
    final dateStr = json['date']?.toString();
    final timeStr = json['start_time']?.toString() ?? '';
    DateTime dt = DateTime.now();
    DateTime? endDt;
    if (dateStr != null && dateStr.isNotEmpty) {
      String cleanTime = timeStr.trim();
      final colonCount = cleanTime.split(':').length - 1;
      if (colonCount == 1) {
        cleanTime = '$cleanTime:00';
      }
      final parsed = cleanTime.isEmpty
          ? DateTime.tryParse(dateStr)
          : (DateTime.tryParse('${dateStr}T$cleanTime') ??
                DateTime.tryParse('$dateStr $cleanTime'));
      if (parsed != null) dt = parsed;

      final endTimeStr = json['end_time']?.toString().trim() ?? '';
      if (endTimeStr.isNotEmpty) {
        var cleanEnd = endTimeStr;
        if (cleanEnd.split(':').length - 1 == 1) {
          cleanEnd = '$cleanEnd:00';
        }
        endDt =
            DateTime.tryParse('${dateStr}T$cleanEnd') ??
            DateTime.tryParse('$dateStr $cleanEnd');
        // A clinic slot never ends on the previous day; if the backend sends
        // an end time after midnight, roll it forward.
        if (endDt != null && endDt.isBefore(dt)) {
          endDt = endDt.add(const Duration(days: 1));
        }
      }
    }
    final rawId = json['id']?.toString() ?? '';
    final rawDocName = doc?['name']?.toString();
    final arabicDocName = _toArabicDoctorName(rawDocName);
    final paymentJson = json['payment'] is Map
        ? Map<String, dynamic>.from(json['payment'] as Map)
        : null;

    return AppointmentModel(
      id: rawId,
      doctorName: arabicDocName,
      doctorSpecialty:
          doc?['title']?.toString() ?? dept?['name']?.toString() ?? '',
      specialtyAr: doc?['title_ar']?.toString(),
      specialtyEn: doc?['title_en']?.toString(),
      department: dept?['name']?.toString() ?? '',
      patientName: patient?['name']?.toString(),
      patientPhone: patient?['phone']?.toString(),
      dateTime: dt,
      endTime: endDt,
      status: (json['status']?.toString().toLowerCase() ?? 'confirmed'),
      clinicRoom:
          clinic?['name']?.toString() ??
          clinic?['room_number']?.toString() ??
          '',
      fee: (json['fee'] as num?)?.toDouble() ?? 0,
      ticketNumber: json['ticket_number']?.toString(),
      notes: json['notes']?.toString(),
      hospitalId: hosp?['id']?.toString(),
      hospitalName: hosp?['name']?.toString(),
      doctorId: doc?['id']?.toString(),
      paymentStatus: _resolvePaymentStatus(
          paymentJson?['status']?.toString(),
          json['payment_status']?.toString()),
      paymentAmount: (paymentJson?['amount'] as num?)?.toDouble(),
      paymentOriginalAmount: (paymentJson?['original_amount'] as num?)
          ?.toDouble(),
      paymentDiscount: (paymentJson?['discount'] as num?)?.toDouble(),
      paymentDiscountPercent:
          (paymentJson?['discount_percent'] as num?)?.toInt() ?? 0,
      paymentMethod: paymentJson?['method']?.toString(),
      paymentRefundPending: paymentJson?['refund_pending'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'doctor_name': doctorName,
      'doctor_specialty': doctorSpecialty,
      'department': department,
      'patient_name': patientName,
      'patient_phone': patientPhone,
      'date_time': dateTime.toIso8601String(),
      'end_time': endTime?.toIso8601String(),
      'status': status,
      'clinic_room': clinicRoom,
      'fee': fee,
      'ticket_number': ticketNumber,
      'notes': notes,
      'hospital_id': hospitalId,
      'hospital_name': hospitalName,
      'doctor_id': doctorId,
      'payment_status': paymentStatus,
      'payment_amount': paymentAmount,
      'payment_original_amount': paymentOriginalAmount,
      'payment_discount': paymentDiscount,
      'payment_discount_percent': paymentDiscountPercent,
      'payment_method': paymentMethod,
      'payment_refund_pending': paymentRefundPending,
    };
  }
}

class DepartmentModel {
  final String id;
  final String code;
  final String nameEn;
  final String nameAr;
  final String iconName;
  final int doctorCount;

  const DepartmentModel({
    required this.id,
    this.code = '',
    required this.nameEn,
    required this.nameAr,
    required this.iconName,
    this.doctorCount = 4,
  });

  factory DepartmentModel.fromJson(Map<String, dynamic> json) {
    final name = json['name']?.toString() ?? '';
    final code = json['code']?.toString().toUpperCase() ?? '';
    return DepartmentModel(
      id: json['id']?.toString() ?? '',
      code: code,
      nameEn: name,
      nameAr: _arabicDepartmentName(code, name),
      iconName: _departmentIcon(code, name),
      doctorCount: 0,
    );
  }

  String localizedName(bool isAr) => isAr ? nameAr : nameEn;

  /// Public wrapper used when another model only has a department code/name
  /// from the API (for example the all-hospitals doctor directory).
  static String localizedDepartmentName(String code, String name, bool isAr) {
    if (!isAr) return name;
    return _arabicDepartmentName(code.toUpperCase(), name);
  }

  static String _arabicDepartmentName(String code, String name) {
    switch (code) {
      case 'CARD':
        return 'القلب والأوعية الدموية';
      case 'DERM':
        return 'الجلدية';
      case 'ENT':
        return 'الأنف والأذن والحنجرة';
      case 'GEN':
        return 'الباطنة العامة';
      case 'NEUR':
        return 'المخ والأعصاب';
      case 'OPTH':
        return 'العيون';
      case 'ORTH':
        return 'العظام';
      case 'PEDS':
        return 'الأطفال';
    }
    final lower = name.toLowerCase();
    if (lower.contains('cardio')) return 'القلب والأوعية الدموية';
    if (lower.contains('derm')) return 'الجلدية';
    if (lower.contains('ent') || lower.contains('ear')) {
      return 'الأنف والأذن والحنجرة';
    }
    if (lower.contains('neuro')) return 'المخ والأعصاب';
    if (lower.contains('ophthal') || lower.contains('eye')) return 'العيون';
    if (lower.contains('ortho')) return 'العظام';
    if (lower.contains('pediatric') || lower.contains('child')) {
      return 'الأطفال';
    }
    if (lower.contains('general') || lower.contains('internal')) {
      return 'الباطنة العامة';
    }
    return name;
  }

  static String _departmentIcon(String code, String name) {
    switch (code) {
      case 'CARD':
        return 'heart';
      case 'DERM':
        return 'sparkles';
      case 'ENT':
        return 'activity';
      case 'GEN':
        return 'stethoscope';
      case 'NEUR':
        return 'brain';
      case 'OPTH':
        return 'eye';
      case 'ORTH':
        return 'bone';
      case 'PEDS':
        return 'baby';
    }
    final lower = name.toLowerCase();
    if (lower.contains('cardio')) return 'heart';
    if (lower.contains('derm')) return 'sparkles';
    if (lower.contains('ent') || lower.contains('ear')) return 'activity';
    if (lower.contains('neuro')) return 'brain';
    if (lower.contains('ophthal') || lower.contains('eye')) return 'eye';
    if (lower.contains('ortho')) return 'bone';
    if (lower.contains('pediatric') || lower.contains('child')) return 'baby';
    return 'stethoscope';
  }
}

class DoctorModel {
  final String id;
  final String nameEn;
  final String nameAr;
  final String departmentId;
  final String departmentCode;
  final String departmentNameEn;
  final String departmentNameAr;
  final String titleEn;
  final String titleAr;
  final double rating;
  final int reviewsCount;
  final double fee;
  final List<String> availableSlots;
  final List<String> hospitalIds;
  final String hospitalId;
  final String hospitalName;

  const DoctorModel({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.departmentId,
    this.departmentCode = '',
    this.departmentNameEn = '',
    this.departmentNameAr = '',
    required this.titleEn,
    required this.titleAr,
    this.rating = 0,
    this.reviewsCount = 0,
    this.fee = 0,
    required this.availableSlots,
    this.hospitalIds = const [],
    this.hospitalId = '',
    this.hospitalName = '',
  });

  factory DoctorModel.fromJson(
    Map<String, dynamic> json, {
    String? hospitalId,
  }) {
    final department = json['department'];
    final departmentId = department is Map
        ? department['id']?.toString() ?? ''
        : json['department_id']?.toString() ?? '';
    final departmentCode = department is Map
        ? department['code']?.toString() ?? ''
        : '';
    final departmentName = department is Map
        ? department['name']?.toString() ?? ''
        : '';
    final hospital = json['hospital'];
    final resolvedHospitalId = hospital is Map
        ? hospital['id']?.toString() ?? ''
        : json['hospital_id']?.toString() ?? hospitalId ?? '';
    final resolvedHospitalName = hospital is Map
        ? hospital['name']?.toString() ?? ''
        : json['hospital_name']?.toString() ?? '';
    final nameAr = (json['name_ar'] ?? json['name'] ?? json['full_name'] ?? '').toString().trim();
    final nameEn = (json['name_en'] ?? json['name'] ?? json['full_name'] ?? '').toString().trim();
    final titleEn = (json['title_en'] ?? json['title'] ?? '').toString().trim();
    final titleAr = (json['title_ar'] ?? json['title'] ?? '').toString().trim();
    return DoctorModel(
      id: json['id']?.toString() ?? '',
      nameEn: nameEn.isNotEmpty && nameEn != 'null' ? nameEn : 'Dr. Specialist',
      nameAr: nameAr.isNotEmpty && nameAr != 'null' ? nameAr : 'د. طبيب متخصص',
      departmentId: departmentId,
      departmentCode: departmentCode.toUpperCase(),
      departmentNameEn: departmentName,
      departmentNameAr: DepartmentModel.localizedDepartmentName(
        departmentCode,
        departmentName,
        true,
      ),
      titleEn: titleEn,
      titleAr: titleAr,
      rating: 0,
      reviewsCount: 0,
      fee: (((json['fee'] ?? json['consultation_fee']) as num?)?.toDouble() ?? 0) > 0
          ? ((json['fee'] ?? json['consultation_fee']) as num).toDouble()
          : 350.0,
      availableSlots: const [],
      hospitalIds: [if (resolvedHospitalId.isNotEmpty) resolvedHospitalId],
      hospitalId: resolvedHospitalId,
      hospitalName: resolvedHospitalName,
    );
  }

  String localizedName(bool isAr) {
    final candidate = (isAr ? (nameAr.isNotEmpty ? nameAr : nameEn) : (nameEn.isNotEmpty ? nameEn : nameAr)).trim();
    if (candidate.isNotEmpty && candidate != 'null') return candidate;
    final t = localizedTitle(isAr).trim();
    if (t.isNotEmpty && t != 'null') return isAr ? 'د. ' + t : 'Dr. ' + t;
    return isAr ? 'د. طبيب متخصص' : 'Dr. Specialist';
  }
  String localizedTitle(bool isAr) => isAr ? titleAr : titleEn;
  String localizedDepartment(bool isAr) => isAr
      ? (departmentNameAr.isNotEmpty ? departmentNameAr : departmentNameEn)
      : (departmentNameEn.isNotEmpty ? departmentNameEn : departmentNameAr);

  String get avatarAsset => avatarAssetForName('$nameEn $nameAr', id);

  static const List<String> _doctorPortraitAssets = [
    'assets/images/doctors/dr-ahmed.jpg',
    'assets/images/doctors/dr-mona.jpg',
    'assets/images/doctors/dr-sarah.jpg',
    'assets/images/doctors/dr-khaled.jpg',
    'assets/images/doctors/dr-tarek.jpg',
    'assets/images/doctors/dr-youssef.jpg',
    'assets/images/doctors/dr-mahmoud.jpg',
    'assets/images/doctors/dr-mostafa.jpg',
    'assets/images/doctors/dr-hany.jpg',
    'assets/images/doctors/dr-rashad.jpg',
    'assets/images/doctors/dr-dina.jpg',
    'assets/images/doctors/dr-heba.jpg',
    'assets/images/doctors/dr-mai.jpg',
    'assets/images/doctors/dr-noha.jpg',
    'assets/images/doctors/dr-nouran.jpg',
    'assets/images/doctors/dr-reham.jpg',
    'assets/images/doctors/dr-salma.jpg',
  ];

  static String avatarAssetForName(String rawName, [String fallbackId = '']) {
    final lower = rawName.toLowerCase();
    if (lower.contains('ahmed') || lower.contains('أحمد') || lower.contains('احمد')) {
      return 'assets/images/doctors/dr-ahmed.jpg';
    }
    if (lower.contains('mona') || lower.contains('منى') || lower.contains('مني')) {
      return 'assets/images/doctors/dr-mona.jpg';
    }
    if (lower.contains('sara') || lower.contains('سارة') || lower.contains('ساره')) {
      return 'assets/images/doctors/dr-sarah.jpg';
    }
    if (lower.contains('khaled') || lower.contains('خالد')) {
      return 'assets/images/doctors/dr-khaled.jpg';
    }
    if (lower.contains('tarek') || lower.contains('طارق')) {
      return 'assets/images/doctors/dr-tarek.jpg';
    }
    if (lower.contains('youssef') || lower.contains('يوسف')) {
      return 'assets/images/doctors/dr-youssef.jpg';
    }
    if (lower.contains('mahmoud') || lower.contains('محمود')) {
      return 'assets/images/doctors/dr-mahmoud.jpg';
    }
    if (lower.contains('mostafa') || lower.contains('مصطفى') || lower.contains('مصطفي')) {
      return 'assets/images/doctors/dr-mostafa.jpg';
    }
    if (lower.contains('hany') || lower.contains('hani') || lower.contains('هاني')) {
      return 'assets/images/doctors/dr-hany.jpg';
    }
    if (lower.contains('rashad') || lower.contains('رشاد')) {
      return 'assets/images/doctors/dr-rashad.jpg';
    }
    if (lower.contains('dina') || lower.contains('دينا')) {
      return 'assets/images/doctors/dr-dina.jpg';
    }
    if (lower.contains('heba') || lower.contains('هبة') || lower.contains('هبه')) {
      return 'assets/images/doctors/dr-heba.jpg';
    }
    if (lower.contains('mai') || lower.contains('مي')) {
      return 'assets/images/doctors/dr-mai.jpg';
    }
    if (lower.contains('noha') || lower.contains('نهى') || lower.contains('نهي')) {
      return 'assets/images/doctors/dr-noha.jpg';
    }
    if (lower.contains('nouran') || lower.contains('نوران')) {
      return 'assets/images/doctors/dr-nouran.jpg';
    }
    if (lower.contains('reham') || lower.contains('ريهام')) {
      return 'assets/images/doctors/dr-reham.jpg';
    }
    if (lower.contains('salma') || lower.contains('سلمى') || lower.contains('سلمي')) {
      return 'assets/images/doctors/dr-salma.jpg';
    }
    final seed = '$rawName|$fallbackId';
    var hash = 0;
    for (var i = 0; i < seed.length; i++) {
      hash = (hash * 31 + seed.codeUnitAt(i)) & 0x7fffffff;
    }
    return _doctorPortraitAssets[hash % _doctorPortraitAssets.length];
  }
}

/// The saved top-level payment_status (written when a payment completes)
/// wins over a stale nested payment.status that still says PENDING.
String? _resolvePaymentStatus(String? nested, String? top) {
  final t = (top ?? '').trim().toUpperCase();
  final n = (nested ?? '').trim().toUpperCase();
  if (t.isNotEmpty && t != 'PENDING') return t;
  if (n.isNotEmpty) return n;
  return t.isEmpty ? null : t;
}
