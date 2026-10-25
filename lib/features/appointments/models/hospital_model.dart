class HospitalModel {
  final String id;
  final String nameEn;
  final String nameAr;
  final String cityEn;
  final String cityAr;
  final String code;
  final String addressEn;
  final String addressAr;
  final int activeClinics;
  final String phone;
  final bool isAvailable;

  const HospitalModel({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.cityEn,
    required this.cityAr,
    required this.code,
    required this.addressEn,
    required this.addressAr,
    required this.activeClinics,
    required this.phone,
    this.isAvailable = true,
  });

  String localizedName(bool isAr) => isAr ? nameAr : nameEn;
  String localizedCity(bool isAr) => isAr ? cityAr : cityEn;
  String localizedAddress(bool isAr) => isAr ? addressAr : addressEn;

  factory HospitalModel.fromJson(Map<String, dynamic> json) {
    return HospitalModel(
      id: json['id']?.toString() ?? '',
      nameEn: json['name_en'] ?? json['name'] ?? '',
      nameAr: json['name_ar'] ?? json['name'] ?? '',
      cityEn: json['city_en'] ?? json['city'] ?? '',
      cityAr: json['city_ar'] ?? json['city'] ?? '',
      code: json['code'] ?? '',
      addressEn: json['address_en'] ?? json['address'] ?? '',
      addressAr: json['address_ar'] ?? json['address'] ?? '',
      activeClinics: (json['active_clinics'] as num?)?.toInt() ?? 0,
      phone: json['phone']?.toString() ?? '',
      isAvailable: json['is_active'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name_en': nameEn,
      'name_ar': nameAr,
      'city_en': cityEn,
      'city_ar': cityAr,
      'code': code,
      'address_en': addressEn,
      'address_ar': addressAr,
      'active_clinics': activeClinics,
      'phone': phone,
      'is_available': isAvailable,
    };
  }
}
