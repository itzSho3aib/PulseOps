import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';

/// Doctor Journey Update Sheet - 1:1 Pixel-Perfect Replica of
/// `C:\Users\Mohammed\Downloads\Project\Project\الدكتور\3 - Doctor Journey Update Showcase Mobile.png`
class DoctorJourneyUpdateSheet extends ConsumerStatefulWidget {
  final String patientName;
  final int currentStepIndex;

  const DoctorJourneyUpdateSheet({
    super.key,
    this.patientName = 'Ahmed Hassan',
    this.currentStepIndex = 1,
  });

  static Future<void> show(
    BuildContext context, {
    String patientName = 'Ahmed Hassan',
    int currentStepIndex = 1,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DoctorJourneyUpdateSheet(
        patientName: patientName,
        currentStepIndex: currentStepIndex,
      ),
    );
  }

  @override
  ConsumerState<DoctorJourneyUpdateSheet> createState() =>
      _DoctorJourneyUpdateSheetState();
}

class _DoctorJourneyUpdateSheetState
    extends ConsumerState<DoctorJourneyUpdateSheet> {
  late int _selectedNextStep;

  @override
  void initState() {
    super.initState();
    _selectedNextStep = (widget.currentStepIndex + 1).clamp(0, 4);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final sheetBg = isDark ? const Color(0xFF0F1E36) : Colors.white;
    final textPrimary = isDark
        ? AppColors.textDarkPrimary
        : const Color(0xFF0B2848);
    final textMuted = isDark
        ? AppColors.textDarkSecondary
        : const Color(0xFF6B7F96);
    final cardBg = isDark
        ? Colors.white.withAlpha(10)
        : const Color(0xFFF8FAFC);
    final cardBorder = isDark ? Colors.white12 : const Color(0xFFE2E8F0);

    final steps = _getJourneySteps(isAr);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),

          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Top Header: Wave Logo + Doctor Portal
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0A84FF).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              LucideIcons.stethoscope,
                              size: 13,
                              color: Color(0xFF0A84FF),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              isAr ? 'بوابة الطبيب' : 'Doctor Portal',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0A84FF),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(LucideIcons.x, size: 20),
                        color: textMuted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // 2. Title & Subtitle
                  Text(
                    isAr ? 'تحديث مسار المريض' : 'Update journey',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isAr
                        ? 'الحفاظ على المسار التشغيلي محدثاً بدقة'
                        : 'Keep the operational flow up to date',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: textMuted,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3. Patient Info Banner Card
                  _buildPatientBanner(
                    isAr: isAr,
                    isDark: isDark,
                    cardBg: cardBg,
                    cardBorder: cardBorder,
                    textPrimary: textPrimary,
                    textMuted: textMuted,
                  ),
                  const SizedBox(height: 20),

                  // 4. Live Journey Stepper
                  Text(
                    isAr ? 'المسار المباشر' : 'Live journey',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildLiveJourneyStepper(
                    steps: steps,
                    isDark: isDark,
                    textPrimary: textPrimary,
                    textMuted: textMuted,
                  ),
                  const SizedBox(height: 20),

                  // 5. "Choose next status" Card
                  _buildChooseNextStatusCard(
                    isAr: isAr,
                    isDark: isDark,
                    cardBg: cardBg,
                    cardBorder: cardBorder,
                    textPrimary: textPrimary,
                    textMuted: textMuted,
                  ),
                  const SizedBox(height: 20),

                  // 6. Action Buttons: Save update & Transfer
                  FilledButton(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isAr
                                ? 'تم تحديث مسار المريض بنجاح'
                                : 'Patient journey updated successfully',
                          ),
                          backgroundColor: const Color(0xFF10B981),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0A84FF),
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      isAr ? 'حفظ التحديث' : 'Save update',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () {
                      _showTransferDialog(context, isAr);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0A84FF),
                      side: const BorderSide(color: Color(0xFF0A84FF)),
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      isAr ? 'تحويل لقسم آخر' : 'Transfer to department',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPatientBanner({
    required bool isAr,
    required bool isDark,
    required Color cardBg,
    required Color cardBorder,
    required Color textPrimary,
    required Color textMuted,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.patientName,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    Text(
                      isAr ? 'قسم القلب والأوعية' : 'Cardiology',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isAr ? 'تم الدخول • 09:12 ص' : 'Checked in • 09:12 AM',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF10B981),
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMetricChip(
                label: isAr ? 'الحالة' : 'Status',
                value: isAr ? 'في الطابور' : 'In queue',
                color: const Color(0xFF0A84FF),
              ),
              _buildMetricChip(
                label: isAr ? 'الانتظار المتوقع' : 'Est. wait',
                value: isAr ? '18 دقيقة' : '18 min',
                color: const Color(0xFFF59E0B),
              ),
              _buildMetricChip(
                label: isAr ? 'العيادة' : 'Room',
                value: isAr ? 'غرفة A' : 'Room A',
                color: const Color(0xFF10B981),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricChip({
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
            color: Color(0xFF6B7F96),
          ),
        ),
      ],
    );
  }

  Widget _buildLiveJourneyStepper({
    required List<_JourneyStepItem> steps,
    required bool isDark,
    required Color textPrimary,
    required Color textMuted,
  }) {
    return Column(
      children: List.generate(steps.length, (index) {
        final step = steps[index];
        final isDone = index < widget.currentStepIndex;
        final isCurrent = index == widget.currentStepIndex;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Stepper indicator column
              Column(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: isDone
                          ? const Color(0xFF10B981)
                          : isCurrent
                              ? const Color(0xFF0A84FF)
                              : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDone
                            ? const Color(0xFF10B981)
                            : isCurrent
                                ? const Color(0xFF0A84FF)
                                : const Color(0xFFCBD5E1),
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: isDone
                          ? const Icon(LucideIcons.check, size: 13, color: Colors.white)
                          : isCurrent
                              ? Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                )
                              : null,
                    ),
                  ),
                  if (index < steps.length - 1)
                    Expanded(
                      child: Container(
                        width: 2,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        color: isDone
                            ? const Color(0xFF10B981)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              // Step text
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              step.title,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: isCurrent
                                    ? FontWeight.w700
                                    : isDone
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                color: isCurrent
                                    ? const Color(0xFF0A84FF)
                                    : isDone
                                        ? textPrimary
                                        : textMuted,
                              ),
                            ),
                          ),
                          if (step.time != null)
                            Text(
                              step.time!,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: textMuted,
                              ),
                            ),
                        ],
                      ),
                      if (step.subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          step.subtitle!,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: isCurrent
                                ? const Color(0xFF0A84FF)
                                : textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  // 5. Choose Next Status
  Widget _buildChooseNextStatusCard({
    required bool isAr,
    required bool isDark,
    required Color cardBg,
    required Color cardBorder,
    required Color textPrimary,
    required Color textMuted,
  }) {
    final options = [
      _StatusOption(
        index: 1,
        title: isAr ? 'في انتظار الكشف' : 'Waiting for consultation',
        icon: LucideIcons.hourglass,
      ),
      _StatusOption(
        index: 2,
        title: isAr ? 'قيد الكشف الطبي' : 'In consultation',
        icon: LucideIcons.stethoscope,
      ),
      _StatusOption(
        index: 3,
        title: isAr ? 'فحوصات وتحاليل إن لزم' : 'Tests if needed',
        icon: LucideIcons.flaskConical,
      ),
      _StatusOption(
        index: 4,
        title: isAr ? 'الصيدلية / إنهاء الزيارة' : 'Pharmacy / Check-out',
        icon: LucideIcons.pill,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isAr ? 'اختر الحالة التالية' : 'Choose next status',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            isAr
                ? 'حدد الخطوة التالية واحفظها في مسار ${widget.patientName}'
                : 'Select and save the next step in ${widget.patientName}\'s journey',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: textMuted,
            ),
          ),
          const SizedBox(height: 12),
          ...options.map((opt) {
            final isSelected = _selectedNextStep == opt.index;
            return InkWell(
              onTap: () => setState(() => _selectedNextStep = opt.index),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF0A84FF).withValues(alpha: 0.1)
                      : isDark
                          ? Colors.white.withAlpha(6)
                          : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF0A84FF)
                        : const Color(0xFFE2E8F0),
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      opt.icon,
                      size: 16,
                      color: isSelected
                          ? const Color(0xFF0A84FF)
                          : const Color(0xFF6B7F96),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        opt.title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: isSelected
                              ? const Color(0xFF0A84FF)
                              : textPrimary,
                        ),
                      ),
                    ),
                    Radio<int>(
                      value: opt.index,
                      groupValue: _selectedNextStep,
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedNextStep = val);
                      },
                      activeColor: const Color(0xFF0A84FF),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  void _showTransferDialog(BuildContext context, bool isAr) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(isAr ? 'تحويل المريض' : 'Transfer patient'),
        content: Text(
          isAr
              ? 'اختر القسم الطبي المطلوب تحويل المريض إليه (المختبر، الأشعة، أو عيادة أخرى).'
              : 'Select target department (Laboratory, Radiology, or another clinic).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: Text(isAr ? 'تأكيد التحويل' : 'Confirm transfer'),
          ),
        ],
      ),
    );
  }

  List<_JourneyStepItem> _getJourneySteps(bool isAr) {
    return [
      _JourneyStepItem(
        title: isAr ? 'تم الدخول والاستقبال' : 'Check-in complete',
        subtitle: isAr ? 'تم التحقق من بيانات المريض' : 'Reception verified',
        time: '09:12 AM',
      ),
      _JourneyStepItem(
        title: isAr ? 'في انتظار الكشف' : 'Waiting for consultation',
        subtitle: isAr ? 'الحالة الحالية - بانتظار الطبيب' : 'Current status - Waiting for doctor',
        time: null,
      ),
      _JourneyStepItem(
        title: isAr ? 'قيد الكشف الطبي' : 'In consultation',
        subtitle: isAr ? 'غرفة الفحص A' : 'Consultation room A',
        time: null,
      ),
      _JourneyStepItem(
        title: isAr ? 'فحوصات وتحاليل إن لزم' : 'Tests if needed',
        subtitle: null,
        time: null,
      ),
      _JourneyStepItem(
        title: isAr ? 'الصيدلية / إنهاء الزيارة' : 'Pharmacy / Check-out',
        subtitle: null,
        time: null,
      ),
    ];
  }
}

class _JourneyStepItem {
  final String title;
  final String? subtitle;
  final String? time;

  const _JourneyStepItem({
    required this.title,
    this.subtitle,
    this.time,
  });
}

class _StatusOption {
  final int index;
  final String title;
  final IconData icon;

  const _StatusOption({
    required this.index,
    required this.title,
    required this.icon,
  });
}
