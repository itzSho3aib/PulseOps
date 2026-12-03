import 'package:flutter/material.dart';
import '../../../core/widgets/pulse_page_header.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../../core/widgets/pulseops_logo.dart';
import '../../auth/providers/auth_provider.dart';
import '../widgets/doctor_journey_update_sheet.dart';

/// Doctor Patient Details Screen - 1:1 Pixel-Perfect Replica of
/// `C:\Users\Mohammed\Downloads\Project\Project\الدكتور\4 - Doctor Patient Details Mobile.png`
class DoctorPatientDetailsScreen extends ConsumerWidget {
  final String patientId;
  final String patientName;

  const DoctorPatientDetailsScreen({
    super.key,
    this.patientId = 'P-45872',
    this.patientName = 'Ahmed Hassan',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = ref.watch(authProvider);
    final doctorName = auth.user?.name.isNotEmpty == true
        ? auth.user!.name
        : 'Dr. Omar Hassan';

    final textPrimary = isDark
        ? AppColors.textDarkPrimary
        : const Color(0xFF0B2848);
    final textMuted = isDark
        ? AppColors.textDarkSecondary
        : const Color(0xFF6B7F96);
    final cardBg = isDark ? Colors.white.withAlpha(10) : Colors.white;
    final cardBorder = isDark ? Colors.white12 : const Color(0xFFE2E8F0);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LiquidGlassBackground(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            context.isMobile ? 16 : 24,
            context.isMobile ? 16 : 24,
            context.isMobile ? 16 : 24,
            context.isMobile ? 160 : 40,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Top Bar: Back Button + Wave Logo + Doctor Portal
                  _buildTopBar(context, isAr: isAr),
                  const SizedBox(height: 18),

                  // 2. Title & Subtitle
                  _buildHeader(isAr: isAr, textPrimary: textPrimary, textMuted: textMuted),
                  const SizedBox(height: 18),

                  // 3. Patient Hero Card
                  _buildPatientHeroCard(
                    isAr: isAr,
                    isDark: isDark,
                    doctorName: doctorName,
                    cardBg: cardBg,
                    cardBorder: cardBorder,
                    textPrimary: textPrimary,
                    textMuted: textMuted,
                  ),
                  const SizedBox(height: 20),

                  // 4. Operational Journey Card
                  _buildOperationalJourneyCard(
                    context,
                    isAr: isAr,
                    isDark: isDark,
                    cardBg: cardBg,
                    cardBorder: cardBorder,
                    textPrimary: textPrimary,
                    textMuted: textMuted,
                  ),
                  const SizedBox(height: 20),

                  // 5. Action Buttons (Start, Transfer, Mark Completed)
                  _buildActionButtons(context, isAr: isAr),
                  const SizedBox(height: 20),

                  // 6. Operational Helper Card: "Keep the visit on track"
                  _buildHelperCard(
                    isAr: isAr,
                    isDark: isDark,
                    cardBg: cardBg,
                    cardBorder: cardBorder,
                    textPrimary: textPrimary,
                    textMuted: textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 1. Top Bar
  Widget _buildTopBar(BuildContext context, {required bool isAr}) {
    return Row(
      children: [
        IconButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/dashboard');
            }
          },
          icon: Icon(
            isAr ? LucideIcons.arrowRight : LucideIcons.arrowLeft,
            size: 20,
          ),
        ),
        const SizedBox(width: 8),
        PulseOpsLogo(
          showText: MediaQuery.sizeOf(context).width > 350,
          size: 26,
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
      ],
    );
  }

  // 2. Header
  Widget _buildHeader({
    required bool isAr,
    required Color textPrimary,
    required Color textMuted,
  }) {
    return PulsePageHeader(
      title: isAr ? 'مسار المريض' : 'Patient journey',
      subtitle: isAr
              ? 'التفاصيل التشغيلية للزيارة'
              : 'Operational visit details',
    );
  }

  // 3. Patient Hero Card
  Widget _buildPatientHeroCard({
    required bool isAr,
    required bool isDark,
    required String doctorName,
    required Color cardBg,
    required Color cardBorder,
    required Color textPrimary,
    required Color textMuted,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0A84FF), Color(0xFF0A84FF)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(
                    _getInitials(patientName),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      patientName,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isAr ? 'مريض مسجل • $patientId' : 'Patient • ID #$patientId',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            isAr
                ? 'اليوم 10:30 ص • قسم القلب • $doctorName'
                : 'Today 10:30 AM • Cardiology • $doctorName',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: textMuted,
            ),
          ),
          const Divider(height: 24),

          // 3 KPI Badges Row
          Row(
            children: [
              Expanded(
                child: _buildMetricTile(
                  label: isAr ? 'الانتظار' : 'Est. wait',
                  value: isAr ? '18 دقيقة' : '18 min',
                  icon: LucideIcons.clock,
                  color: const Color(0xFF0A84FF),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  label: isAr ? 'الدخول' : 'Check-in',
                  value: isAr ? 'تم' : 'Complete',
                  icon: LucideIcons.checkCircle2,
                  color: const Color(0xFF10B981),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMetricTile(
                  label: isAr ? 'الترتيب' : 'Position',
                  value: '#3',
                  icon: LucideIcons.listOrdered,
                  color: const Color(0xFFF59E0B),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: Color(0xFF6B7F96),
            ),
          ),
        ],
      ),
    );
  }

  // 4. Operational Journey Card
  Widget _buildOperationalJourneyCard(
    BuildContext context, {
    required bool isAr,
    required bool isDark,
    required Color cardBg,
    required Color cardBorder,
    required Color textPrimary,
    required Color textMuted,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      isAr ? 'المسار التشغيلي' : 'Operational journey',
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isAr ? 'تطور الزيارة المباشر' : 'Real-time visit progress',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: textMuted,
                    ),
                  ),
                ],
                ),
              ),
              TextButton(
                onPressed: () {
                  DoctorJourneyUpdateSheet.show(
                    context,
                    patientName: patientName,
                    currentStepIndex: 1,
                  );
                },
                child: Text(
                  isAr ? 'تحديث' : 'Update',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0A84FF),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Journey steps list
          _buildJourneyStepRow(
            title: isAr ? 'تسجيل الدخول والاستقبال' : 'Check-in',
            subtitle: isAr ? 'تم تأكيد الدخول في الاستقبال' : 'Entrance check-in complete',
            time: isAr ? '10:05 ص' : '10:05 AM',
            isDone: true,
            isCurrent: false,
            isAr: isAr,
            textPrimary: textPrimary,
            textMuted: textMuted,
          ),
          _buildJourneyStepRow(
            title: isAr ? 'الانتظار في العيادة' : 'Waiting',
            subtitle: isAr ? 'منطقة انتظار قسم القلب' : 'Cardiology waiting area',
            time: isAr ? '10:05 ص - الآن' : '10:05 AM - now',
            isDone: false,
            isCurrent: true,
            isAr: isAr,
            textPrimary: textPrimary,
            textMuted: textMuted,
          ),
          _buildJourneyStepRow(
            title: isAr ? 'الكشف السريري' : 'Consultation',
            subtitle: isAr ? 'قيد الانتظار' : 'Pending',
            time: null,
            isDone: false,
            isCurrent: false,
            isAr: isAr,
            textPrimary: textPrimary,
            textMuted: textMuted,
          ),
          _buildJourneyStepRow(
            title: isAr ? 'فحوصات وتحاليل إن لزم' : 'Tests if needed',
            subtitle: isAr ? 'قيد الانتظار' : 'Pending',
            time: null,
            isDone: false,
            isCurrent: false,
            isAr: isAr,
            textPrimary: textPrimary,
            textMuted: textMuted,
          ),
          _buildJourneyStepRow(
            title: isAr ? 'الصيدلية / الخروج' : 'Pharmacy / Check-out',
            subtitle: isAr ? 'قيد الانتظار' : 'Pending',
            time: null,
            isDone: false,
            isCurrent: false,
            isAr: isAr,
            textPrimary: textPrimary,
            textMuted: textMuted,
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildJourneyStepRow({
    required String title,
    required String subtitle,
    required String? time,
    required bool isDone,
    required bool isCurrent,
    required bool isAr,
    required Color textPrimary,
    required Color textMuted,
    bool isLast = false,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 22,
                height: 22,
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
                      ? const Icon(LucideIcons.check, size: 12, color: Colors.white)
                      : isCurrent
                          ? Container(
                              width: 6,
                              height: 6,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                            )
                          : null,
                ),
              ),
              if (!isLast)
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
                          title,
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
                      if (time != null)
                        Flexible(
                          child: Text(
                            time,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: textMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: isCurrent ? const Color(0xFF0A84FF) : textMuted,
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

  // 5. Action Buttons (Start, Transfer, Complete)
  Widget _buildActionButtons(BuildContext context, {required bool isAr}) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton(
            onPressed: () {
              DoctorJourneyUpdateSheet.show(
                context,
                patientName: patientName,
                currentStepIndex: 1,
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0A84FF),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(LucideIcons.playCircle, size: 18),
                const SizedBox(width: 8),
                Text(
                  isAr ? 'بدء الكشف الطبي' : 'Start consultation',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {
                  _showTransferDialog(context, isAr);
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0A84FF),
                  side: const BorderSide(color: Color(0xFF0A84FF)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  isAr ? 'تحويل لقسم' : 'Transfer department',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.tonal(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isAr
                            ? 'تم وضع علامة اكتمال الزيارة'
                            : 'Visit marked as completed',
                      ),
                      backgroundColor: const Color(0xFF10B981),
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981).withValues(alpha: 0.15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  isAr ? 'تم الاكتمال' : 'Mark completed',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF10B981),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // 6. Operational Helper Card
  Widget _buildHelperCard({
    required bool isAr,
    required bool isDark,
    required Color cardBg,
    required Color cardBorder,
    required Color textPrimary,
    required Color textMuted,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withAlpha(8) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            LucideIcons.sparkles,
            size: 18,
            color: Color(0xFF0A84FF),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'حافظ على دقة مسار الزيارة' : 'Keep the visit on track',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isAr
                      ? 'حدّث مسار المريض خطوة بخطوة أثناء مراحل الرعاية للحفاظ على تدفق عمليات دقيق ومنسق في المستشفى.'
                      : 'Update the journey as you move through each step to keep the care flow accurate and efficient.',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showTransferDialog(BuildContext context, bool isAr) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(isAr ? 'تحويل المريض' : 'Transfer department'),
        content: Text(
          isAr
              ? 'يرجى اختيار القسم المطلوب التحويل إليه (المختبر، الأشعة، أو عيادة أخرى).'
              : 'Please choose target department (Laboratory, Radiology, or another clinic).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'تأكيد' : 'Confirm'),
          ),
        ],
      ),
    );
  }

  String _getInitials(String name) {
    if (name.isEmpty) return 'PT';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }
}
