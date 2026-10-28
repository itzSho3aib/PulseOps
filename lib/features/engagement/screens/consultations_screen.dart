import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/pulse_doctor_avatar.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/utils/currency.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../appointments/models/appointment_model.dart';
import '../../appointments/providers/doctors_directory_provider.dart';
import '../../appointments/providers/appointments_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/engagement_models.dart';
import '../providers/engagement_providers.dart';

class ConsultationsScreen extends ConsumerStatefulWidget {
  const ConsultationsScreen({super.key});

  @override
  ConsumerState<ConsultationsScreen> createState() =>
      _ConsultationsScreenState();
}

class _ConsultationsScreenState extends ConsumerState<ConsultationsScreen> {
  /// For doctors: 'doctor' (incoming patient consultations) or 'patient' (personal consultations as a patient).
  String _doctorMode = 'doctor';
  bool _starting = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _startNewConsultation(
    BuildContext context, {
    required bool isAr,
    required bool isStaff,
    required String? currentUserId,
  }) async {
    // 1. Ensure hospital appointments catalog is loaded to pull exact real doctors
    final aptNotifier = ref.read(appointmentsProvider.notifier);
    await aptNotifier.loadHospitals();
    final aptState = ref.read(appointmentsProvider);

    List<DoctorModel> availableDoctors = aptState.doctors.where((d) => d.id.isNotEmpty).toList();
    if (availableDoctors.isEmpty) {
      await ref.read(doctorsDirectoryProvider.notifier).load();
      if (!context.mounted) return;
      final dirState = ref.read(doctorsDirectoryProvider);
      availableDoctors = dirState.doctors.where((d) => d.id.isNotEmpty).toList();
    }

    final pickedDoctor = await showDialog<DoctorModel>(
      context: context,
      builder: (ctx) => _PickConsultationDoctorDialog(
        doctors: availableDoctors,
        isAr: isAr,
        isStaff: isStaff,
      ),
    );
    if (pickedDoctor == null || !context.mounted) return;

    final baseChatFee = 200.0;
    final payableFee = isStaff ? baseChatFee * 0.5 : baseChatFee;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF0C182C) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(LucideIcons.messageSquare, color: AppColors.teal),
            const SizedBox(width: 8),
            Text(isAr ? 'تأكيد الاستشارة الطبية' : 'Confirm Consultation'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAr
                  ? 'بدء استشارة أونلاين فورية مع ${pickedDoctor.localizedName(isAr)} (${pickedDoctor.localizedDepartment(isAr)})'
                  : 'Start instant online consultation with ${pickedDoctor.localizedName(isAr)} (${pickedDoctor.localizedDepartment(isAr)})',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.teal.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.teal.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Text(
                    isAr ? 'قيمة الاستشارة:' : 'Consultation Fee:',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const Spacer(),
                  Text(
                    '${payableFee.toStringAsFixed(0)} ${isAr ? 'ج.م' : 'EGP'}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.teal),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.teal),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isAr ? 'متابعة وبدء المحادثة' : 'Continue & Chat'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    setState(() => _starting = true);
    try {
      final session = await ref
          .read(engagementApiProvider)
          .startConsultation(doctorId: pickedDoctor.id);
      ref.invalidate(consultationsProvider);
      ref.invalidate(consultationsByModeProvider('doctor'));
      ref.invalidate(consultationsByModeProvider('patient'));
      if (!context.mounted) return;
      setState(() => _starting = false);
      context.push('/consultations/${session.id}');
    } on EngagementException catch (error) {
      if (!context.mounted) return;
      setState(() => _starting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!context.mounted) return;
      setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary;
    final muted = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;
    final auth = ref.watch(authProvider);
    final role = (auth.user?.role ?? 'patient').toLowerCase();
    final isDoctorAccount = role == 'doctor';
    final isStaff = role != 'patient';

    final effectiveMode = isDoctorAccount ? _doctorMode : 'patient';
    final sessions = ref.watch(consultationsByModeProvider(effectiveMode));

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(consultationsProvider);
            ref.invalidate(consultationsByModeProvider(effectiveMode));
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.navy.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      LucideIcons.messagesSquare,
                      color: AppColors.electricCyan,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isDoctorAccount
                              ? (_doctorMode == 'doctor'
                                    ? (isAr
                                          ? 'استشارات المرضى الواردة'
                                          : 'Incoming Patient Consultations')
                                    : (isAr
                                          ? 'استشاراتي كمريض (خصم 50%)'
                                          : 'My Consultations as Patient (-50%)'))
                              : (isAr
                                    ? 'الاستشارات الطبية أونلاين'
                                    : 'Online Consultations'),
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: text,
                          ),
                        ),
                        Text(
                          isDoctorAccount
                              ? (_doctorMode == 'doctor'
                                    ? (isAr
                                          ? 'الرد على الاستشارات الأونلاين الواردة من المرضى'
                                          : 'Reply to online consultations sent to you by patients')
                                    : (isAr
                                          ? 'احجز وتواصل مع الأطباء الآخرين كمريض بخصم الكادر 50%'
                                          : 'Consult other doctors as a patient with 50% staff discount'))
                              : (isAr
                                    ? 'محادثات فورية مع الأطباء عبر بوابة Paymob المصرية'
                                    : 'Direct doctor consultations via Paymob Egypt'),
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                      ],
                    ),
                  ),
                  if (!isDoctorAccount || _doctorMode == 'patient')
                    FilledButton.icon(
                      onPressed: _starting
                          ? null
                          : () => _startNewConsultation(
                              context,
                              isAr: isAr,
                              isStaff: isStaff,
                              currentUserId: auth.user?.id,
                            ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.teal,
                        foregroundColor: Colors.white,
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(LucideIcons.plus, size: 15),
                      label: Text(
                        isStaff
                            ? (isAr ? 'استشارة جديدة (-50%)' : 'New (-50%)')
                            : (isAr ? 'استشارة جديدة' : 'New'),
                      ),
                    ),
                ],
              ),

              // Dual Mode Switcher for Doctors (طبيب vs مريض)
              if (isDoctorAccount) ...[
                const SizedBox(height: 14),
                PulseLiquidGlass(
                  level: GlassLevel.subtle,
                  padding: const EdgeInsets.all(6),
                  child: Row(
                    children: [
                      Expanded(
                        child: _ModeTabButton(
                          selected: _doctorMode == 'doctor',
                          icon: LucideIcons.stethoscope,
                          label: isAr
                              ? 'بصفتي الطبيب (الرد على المرضى)'
                              : 'As Doctor (Patient Inquiries)',
                          onTap: () => setState(() => _doctorMode = 'doctor'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ModeTabButton(
                          selected: _doctorMode == 'patient',
                          icon: LucideIcons.userCheck,
                          label: isAr
                              ? 'بصفتي المريض (استشاراتي الخاصة)'
                              : 'As Patient (My Consultations)',
                          onTap: () => setState(() => _doctorMode = 'patient'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 14),
              TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: isDark ? const Color(0xFF0F172A) : Colors.white,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  hintText: isAr
                      ? 'ابحث باسم الطبيب، المريض، أو التخصص...'
                      : 'Search by doctor, patient, or department...',
                  hintStyle: TextStyle(fontSize: 12.5, color: muted),
                  prefixIcon: const Icon(LucideIcons.search, size: 18, color: AppColors.teal),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(LucideIcons.x, size: 16),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              sessions.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (error, _) => PulseLiquidGlass(
                  level: GlassLevel.subtle,
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    error is EngagementException
                        ? error.message
                        : (isAr
                              ? 'تعذر تحميل الاستشارات.'
                              : 'Unable to load consultations.'),
                    style: const TextStyle(color: AppColors.error),
                  ),
                ),
                data: (rawItems) {
                  final q = _searchQuery.trim().toLowerCase();
                  final items = q.isEmpty
                      ? rawItems
                      : rawItems.where((s) {
                          final dName = s.doctorName.toLowerCase();
                          final pName = s.patientName.toLowerCase();
                          final dept = s.doctorDepartment.toLowerCase();
                          return dName.contains(q) || pName.contains(q) || dept.contains(q);
                        }).toList();
                  if (items.isEmpty) {
                    final actingAsDoctor =
                        isDoctorAccount && _doctorMode == 'doctor';
                    return PulseLiquidGlass(
                      level: GlassLevel.subtle,
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        children: [
                          const Icon(
                            LucideIcons.messageCircle,
                            size: 40,
                            color: AppColors.electricCyan,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            actingAsDoctor
                                ? (isAr
                                      ? 'لا توجد استشارات مرضى واردة حاليًا'
                                      : 'No incoming patient consultations yet')
                                : (isAr
                                      ? 'لا توجد استشارات خاصة بك كمريض بعد'
                                      : 'No personal consultations yet'),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            actingAsDoctor
                                ? (isAr
                                      ? 'ستظهر هنا فور حجز أي مريض لاستشارة أونلاين معك لتتمكن من الرد عليه مباشرة.'
                                      : 'Consultations appear here as soon as a patient books an online session with you.')
                                : (isAr
                                      ? 'اختر طبيبًا وابدأ استشارة أونلاين عبر بوابة الدفع الإلكتروني (Paymob).'
                                      : 'Choose a doctor and start an online consultation via Paymob checkout.'),
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11.5, color: muted),
                          ),
                          if (!actingAsDoctor) ...[
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.teal,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => _startNewConsultation(
                                context,
                                isAr: isAr,
                                isStaff: isStaff,
                                currentUserId: auth.user?.id,
                              ),
                              icon: const Icon(
                                LucideIcons.messagesSquare,
                                size: 16,
                              ),
                              label: Text(
                                isStaff
                                    ? (isAr
                                          ? 'ابدأ استشارة أونلاين بخصم الكادر 50%'
                                          : 'Start consultation (50% staff off)')
                                    : (isAr
                                          ? 'ابدأ استشارة أونلاين الآن'
                                          : 'Start online consultation'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }
                  final actingAsDoctor =
                      isDoctorAccount && _doctorMode == 'doctor';
                  return Column(
                    children: items
                        .map(
                          (session) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _SessionTile(
                              session: session,
                              isAr: isAr,
                              isDark: isDark,
                              isDoctor: actingAsDoctor,
                              text: text,
                              muted: muted,
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeTabButton extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ModeTabButton({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [AppColors.teal, Color(0xFF0B8F8A)],
                )
              : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : AppColors.electricCyan,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? Colors.white : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickConsultationDoctorDialog extends StatefulWidget {
  final List<DoctorModel> doctors;
  final bool isAr;
  final bool isStaff;

  const _PickConsultationDoctorDialog({
    required this.doctors,
    required this.isAr,
    required this.isStaff,
  });

  @override
  State<_PickConsultationDoctorDialog> createState() =>
      _PickConsultationDoctorDialogState();
}

class _PickConsultationDoctorDialogState
    extends State<_PickConsultationDoctorDialog> {
  String _filter = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isAr;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? Colors.white : const Color(0xFF0B2848);
    final muted = isDark ? Colors.white70 : const Color(0xFF6B7F96);

    String norm(String s) {
      return s
          .toLowerCase()
          .replaceAll(RegExp(r'[أإآ]'), 'ا')
          .replaceAll('ة', 'ه')
          .replaceAll('ى', 'ي')
          .replaceAll(RegExp(r'[ً-ٟ]'), '')
          .trim();
    }

    final q = norm(_filter);
    final filtered = widget.doctors.where((d) {
      if (q.isEmpty) return true;
      final hay = norm('${d.nameAr} ${d.nameEn} ${d.departmentNameAr} ${d.departmentNameEn} ${d.hospitalName}');
      return hay.contains(q);
    }).toList();

    final screenW = MediaQuery.of(context).size.width;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        width: screenW > 540 ? 500 : double.infinity,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.82,
        ),
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.teal.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(LucideIcons.stethoscope, size: 19, color: AppColors.teal),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isAr ? 'اختر الطبيب للاستشارة الأونلاين' : 'Choose Doctor for Online Consultation',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: text,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(LucideIcons.x, size: 18),
                  onPressed: () => Navigator.of(context).pop(),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Search input
            TextField(
              controller: _searchCtrl,
              onChanged: (val) => setState(() => _filter = val),
              decoration: InputDecoration(
                filled: true,
                fillColor: isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF1F5F9),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                hintText: isAr
                    ? 'ابحث باسم الطبيب، التخصص، أو المستشفى...'
                    : 'Search by doctor, department, or hospital...',
                hintStyle: TextStyle(fontSize: 12, color: muted),
                prefixIcon: const Icon(LucideIcons.search, size: 17, color: AppColors.teal),
                suffixIcon: _filter.isNotEmpty
                    ? IconButton(
                        icon: const Icon(LucideIcons.x, size: 16),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _filter = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Doctors list
            Flexible(
              child: filtered.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 36),
                      child: Center(
                        child: Text(
                          isAr ? 'لا يوجد أطباء مطابقين للبحث.' : 'No matching doctors found.',
                          style: TextStyle(fontSize: 13, color: muted),
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      separatorBuilder: (_, index) => Divider(
                        height: 1,
                        color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                      ),
                      itemBuilder: (context, index) {
                        final d = filtered[index];
                        final rawFee = d.fee > 0 ? d.fee : 350.0;
                        final payable = widget.isStaff ? (rawFee / 2) : rawFee;

                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => Navigator.of(context).pop(d),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                            child: Row(
                              children: [
                                PulseDoctorAvatar(
                                  name: d.localizedName(isAr),
                                  size: 44,
                                  isDark: isDark,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        d.localizedName(isAr),
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: text,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${d.localizedDepartment(isAr)} • ${d.hospitalName.isNotEmpty ? d.hospitalName : (isAr ? "مستشفى نبض" : "PulseOps Hospital")}',
                                        style: TextStyle(fontSize: 11, color: muted),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        widget.isStaff
                                            ? '${payable.toStringAsFixed(0)} ${isAr ? "ج.م (-50% خصم الكادر)" : "EGP (-50% staff)"}'
                                            : '${payable.toStringAsFixed(0)} ${isAr ? "ج.م" : "EGP"}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF10B981),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FilledButton.tonal(
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  onPressed: () => Navigator.of(context).pop(d),
                                  child: Text(
                                    isAr ? 'اختيار' : 'Select',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  final ConsultationSession session;
  final bool isAr;
  final bool isDark;
  final bool isDoctor;
  final Color text;
  final Color muted;

  const _SessionTile({
    required this.session,
    required this.isAr,
    required this.isDark,
    required this.isDoctor,
    required this.text,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    final other = isDoctor ? session.patientName : session.doctorName;
    final subtitle = isDoctor
        ? session.doctorDepartment
        : (session.doctorDepartment.isEmpty
              ? (isAr ? 'استشارة أونلاين' : 'Online consultation')
              : session.doctorDepartment);
    final active = session.isActive;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push('/consultations/${session.id}'),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : const Color(0xFFE4EDF4),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.teal, Color(0xFF0B8F8A)],
                  ),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Center(
                  child: Text(
                    other.isEmpty ? '?' : other.substring(0, 1),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            other.isEmpty ? '—' : other,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: text,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: (active ? AppColors.emerald : muted)
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            active
                                ? (isAr ? 'نشطة' : 'Active')
                                : (isAr ? 'منتهية' : 'Ended'),
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: active ? AppColors.emerald : muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle.isEmpty ? '—' : subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, color: muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    session.fee.toStringAsFixed(0),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppColors.electricCyan : AppColors.navy,
                    ),
                  ),
                  Text(
                    currencyLabel(session.currency, isAr),
                    style: TextStyle(fontSize: 9, color: muted),
                  ),
                  if (session.lastMessageAt != null)
                    Text(
                      DateFormat(
                        'hh:mm a',
                        isAr ? 'ar' : 'en',
                      ).format(session.lastMessageAt!),
                      style: TextStyle(fontSize: 9, color: muted),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
