import 'package:flutter/material.dart';

import '../../../core/widgets/pulse_page_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/widgets/pulse_badge.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../../core/widgets/pulse_shimmer.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/appointment_model.dart';
import '../providers/doctors_directory_provider.dart';

class DoctorsDirectoryScreen extends ConsumerStatefulWidget {
  const DoctorsDirectoryScreen({super.key});

  @override
  ConsumerState<DoctorsDirectoryScreen> createState() =>
      _DoctorsDirectoryScreenState();
}

class _DoctorsDirectoryScreenState
    extends ConsumerState<DoctorsDirectoryScreen> {
  String _searchQuery = '';
  String? _selectedHospitalId;
  String? _selectedDepartmentCode;

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = ref.watch(doctorsDirectoryProvider);
    final role = ref.watch(authProvider).user?.role ?? 'patient';
    final text = isDark
        ? AppColors.textDarkPrimary
        : AppColors.textLightPrimary;
    final muted = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;

    final departments = <String, String>{};
    for (final doctor in state.doctors) {
      if (doctor.departmentCode.isNotEmpty &&
          !departments.containsKey(doctor.departmentCode)) {
        departments[doctor.departmentCode] = doctor.localizedDepartment(isAr);
      }
    }

    final doctors = state.doctors.where((doctor) {
      final matchesHospital =
          _selectedHospitalId == null ||
          doctor.hospitalId == _selectedHospitalId;
      if (!matchesHospital) return false;

      final matchesDepartment =
          _selectedDepartmentCode == null ||
          doctor.departmentCode == _selectedDepartmentCode;
      if (!matchesDepartment) return false;

      final query = _searchQuery.trim().toLowerCase();
      if (query.isEmpty) return true;
      return doctor.nameAr.toLowerCase().contains(query) ||
          doctor.nameEn.toLowerCase().contains(query) ||
          doctor.titleAr.toLowerCase().contains(query) ||
          doctor.titleEn.toLowerCase().contains(query) ||
          doctor.localizedDepartment(isAr).toLowerCase().contains(query) ||
          doctor.departmentNameEn.toLowerCase().contains(query) ||
          _hospitalNameFor(state, doctor, isAr).toLowerCase().contains(query);
    }).toList();

    return LiquidGlassBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: RefreshIndicator(
          onRefresh: () => ref.read(doctorsDirectoryProvider.notifier).load(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PulsePageHeader(
                  leading: IconButton(
                    tooltip: isAr ? 'رجوع' : 'Back',
                    icon: Icon(
                      isAr ? LucideIcons.arrowRight : LucideIcons.arrowLeft,
                      size: 20,
                    ),
                    onPressed: () {
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      } else {
                        context.go('/dashboard');
                      }
                    },
                  ),
                  title: isAr ? 'دليل الأطباء' : 'Doctors directory',
                  subtitle: isAr
                      ? 'قائمة محدثة من الخادم'
                      : 'Live directory from the server',
                  trailing: IconButton(
                    tooltip: isAr ? 'تحديث' : 'Refresh',
                    onPressed: state.isLoading
                        ? null
                        : () => ref.read(doctorsDirectoryProvider.notifier).load(),
                    icon: state.isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(LucideIcons.refreshCw, size: 20),
                  ),
                ),
              ),
              PulseLiquidGlass(
                level: GlassLevel.subtle,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.database,
                      size: 17,
                      color: AppColors.electricCyan,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isAr
                            ? 'قائمة الأطباء محدثة من الخادم • كل المستشفيات'
                            : 'Live directory from the server • all hospitals',
                        style: TextStyle(fontSize: 11.5, color: muted),
                      ),
                    ),
                    PulseBadge(
                      label: isAr ? 'مباشر' : 'Live',
                      variant: PulseBadgeVariant.success,
                      fontSize: 9,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0F1522) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withAlpha(26)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: TextField(
                  onChanged: (value) => setState(() => _searchQuery = value),
                  decoration: InputDecoration(
                    hintText: isAr
                        ? 'ابحث باسم الطبيب أو التخصص أو المستشفى...'
                        : 'Search by doctor, specialty, or hospital...',
                    hintStyle: TextStyle(fontSize: 13, color: muted),
                    prefixIcon: const Icon(
                      LucideIcons.search,
                      size: 18,
                      color: AppColors.teal,
                    ),
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: isAr ? 'مسح' : 'Clear',
                            icon: const Icon(LucideIcons.x, size: 17),
                            onPressed: () => setState(() => _searchQuery = ''),
                          ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (state.hospitals.isNotEmpty) ...[
                Text(
                  isAr ? 'المستشفى' : 'Hospital',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: muted,
                  ),
                ),
                const SizedBox(height: 7),
                ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (Rect rect) => LinearGradient(
                    begin: isAr ? Alignment.centerRight : Alignment.centerLeft,
                    end: isAr ? Alignment.centerLeft : Alignment.centerRight,
                    colors: const [Colors.white, Colors.white, Colors.transparent],
                    stops: const [0.0, 0.82, 1.0],
                  ).createShader(rect),
                  child: SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _filterChip(
                          isAr: isAr,
                          isDark: isDark,
                          selected: _selectedHospitalId == null,
                          label: isAr ? 'كل المستشفيات' : 'All hospitals',
                          onSelected: () =>
                              setState(() => _selectedHospitalId = null),
                        ),
                      ),
                      ...state.hospitals.map((hospital) {
                        final selected = _selectedHospitalId == hospital.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _filterChip(
                            isAr: isAr,
                            isDark: isDark,
                            selected: selected,
                            label: hospital.localizedName(isAr),
                            onSelected: () => setState(
                              () => _selectedHospitalId = hospital.id,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                ),
                const SizedBox(height: 12),
              ],
              if (departments.isNotEmpty) ...[
                Text(
                  isAr ? 'التخصص' : 'Specialty',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: muted,
                  ),
                ),
                const SizedBox(height: 7),
                ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (Rect rect) => LinearGradient(
                    begin: isAr ? Alignment.centerRight : Alignment.centerLeft,
                    end: isAr ? Alignment.centerLeft : Alignment.centerRight,
                    colors: const [Colors.white, Colors.white, Colors.transparent],
                    stops: const [0.0, 0.82, 1.0],
                  ).createShader(rect),
                  child: SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _filterChip(
                          isAr: isAr,
                          isDark: isDark,
                          selected: _selectedDepartmentCode == null,
                          label: isAr ? 'جميع التخصصات' : 'All specialties',
                          onSelected: () =>
                              setState(() => _selectedDepartmentCode = null),
                        ),
                      ),
                      ...departments.entries.map((entry) {
                        final selected = _selectedDepartmentCode == entry.key;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _filterChip(
                            isAr: isAr,
                            isDark: isDark,
                            selected: selected,
                            label: entry.value,
                            onSelected: () => setState(
                              () => _selectedDepartmentCode = entry.key,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                ),
              ],
              const SizedBox(height: 16),
              if (state.error != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.rose.withAlpha(18),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.rose.withAlpha(60)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        LucideIcons.wifiOff,
                        size: 17,
                        color: AppColors.rose,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          state.error!,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      TextButton(
                        onPressed: () =>
                            ref.read(doctorsDirectoryProvider.notifier).load(),
                        child: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (state.isLoading && doctors.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: PulseShimmer.list(count: 4, itemHeight: 120, padding: EdgeInsets.zero),
                )
              else if (doctors.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(
                          LucideIcons.userX,
                          size: 48,
                          color: isDark ? Colors.white24 : Colors.black26,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          state.doctors.isEmpty
                              ? (isAr
                                    ? 'لا يوجد أطباء محمّلون من الخادم.'
                                    : 'No doctors loaded from the server.')
                              : (isAr
                                    ? 'لم نجد أطباء يطابقون بحثك.'
                                    : 'No doctors matched your search.'),
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: muted),
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                Text(
                  isAr
                      ? '${doctors.length} طبيب متاح • ${doctors.map((d) => d.hospitalId).toSet().length} مستشفى'
                      : '${doctors.length} doctors available • ${doctors.map((d) => d.hospitalId).toSet().length} ${doctors.map((d) => d.hospitalId).toSet().length == 1 ? 'hospital' : 'hospitals'}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: muted,
                  ),
                ),
                const SizedBox(height: 10),
                ...doctors.map(
                  (doctor) => _DoctorCard(
                    doctor: doctor,
                    isAr: isAr,
                    isDark: isDark,
                    text: text,
                    muted: muted,
                    canBook: true,
                    isStaffSelfBooking: role != 'patient',
                    hospitalId: doctor.hospitalId,
                    hospitalName: _hospitalNameFor(state, doctor, isAr),
                    departmentName: doctor.localizedDepartment(isAr),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChip({
    required bool isAr,
    required bool isDark,
    required bool selected,
    required String label,
    required VoidCallback onSelected,
  }) {
    return FilterChip(
      selected: selected,
      label: Text(label),
      labelStyle: TextStyle(
        fontFamily: isAr ? 'Cairo' : 'Inter',
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: selected
            ? Colors.white
            : (isDark ? Colors.white70 : Colors.black87),
      ),
      backgroundColor: isDark ? const Color(0xFF0F1522) : Colors.white,
      selectedColor: AppColors.teal,
      checkmarkColor: Colors.white,
      side: BorderSide(
        color: selected
            ? AppColors.teal
            : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
      ),
      onSelected: (_) => onSelected(),
    );
  }

  String _hospitalNameFor(
    DoctorsDirectoryState state,
    DoctorModel doctor,
    bool isAr,
  ) {
    for (final hospital in state.hospitals) {
      if (hospital.id == doctor.hospitalId) return hospital.localizedName(isAr);
    }
    return doctor.hospitalName;
  }
}

class _DoctorCard extends StatelessWidget {
  final DoctorModel doctor;
  final bool isAr;
  final bool isDark;
  final Color text;
  final Color muted;
  final bool canBook;
  final bool isStaffSelfBooking;
  final String hospitalId;
  final String? hospitalName;
  final String departmentName;

  const _DoctorCard({
    required this.doctor,
    required this.isAr,
    required this.isDark,
    required this.text,
    required this.muted,
    required this.canBook,
    this.isStaffSelfBooking = false,
    required this.hospitalId,
    required this.hospitalName,
    required this.departmentName,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = doctor.localizedName(isAr);
    final initial = displayName.isNotEmpty ? displayName.characters.first : 'د';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F1522) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? Colors.white.withAlpha(20) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 70 : 10),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.navyDeep, AppColors.navyMid],
                  ),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 19,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: text,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (doctor.localizedTitle(isAr).isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        doctor.localizedTitle(isAr),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: muted,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (departmentName.isNotEmpty)
                _chip(LucideIcons.stethoscope, departmentName),
              if (hospitalName != null && hospitalName!.isNotEmpty)
                _chip(LucideIcons.building2, hospitalName!),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  isStaffSelfBooking
                      ? (isAr
                            ? 'متاح لحجز الكادر والإدارة بخصم 50% فوري.'
                            : 'Available for 50% staff self-booking discount.')
                      : (isAr
                            ? 'اختر هذا الطبيب لعرض الأوقات المتاحة من جدوله.'
                            : 'Choose this doctor to load real available slots.'),
                  style: TextStyle(fontSize: 10.5, height: 1.4, color: muted),
                ),
              ),
              if (canBook) ...[
                const SizedBox(width: 10),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.teal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => context.push(
                    '/book?department=${Uri.encodeComponent(doctor.departmentId)}&doctorId=${Uri.encodeComponent(doctor.id)}&hospitalId=${Uri.encodeComponent(hospitalId)}${isStaffSelfBooking ? '&self=1' : ''}',
                  ),
                  icon: Icon(
                    isStaffSelfBooking
                        ? LucideIcons.badgePercent
                        : LucideIcons.calendarCheck,
                    size: 14,
                  ),
                  label: Text(
                    isStaffSelfBooking
                        ? (isAr ? 'حجز بخصم 50%' : 'Book (-50%)')
                        : (isAr ? 'حجز' : 'Book'),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.teal.withAlpha(14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: AppColors.teal),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9.5,
              color: AppColors.teal,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
