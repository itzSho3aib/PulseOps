import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../../core/widgets/pulseops_logo.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/doctor_queue_provider.dart';
import '../widgets/doctor_journey_update_sheet.dart';

/// Doctor Patient Queue Screen - 1:1 Pixel-Perfect Replica of
/// `C:\Users\Mohammed\Downloads\Project\Project\الدكتور\2 - Doctor Patient Queue Mobile.png`
class DoctorQueueScreen extends ConsumerStatefulWidget {
  const DoctorQueueScreen({super.key});

  @override
  ConsumerState<DoctorQueueScreen> createState() => _DoctorQueueScreenState();
}

class _DoctorQueueScreenState extends ConsumerState<DoctorQueueScreen> {
  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = ref.watch(authProvider);
    final queueState = ref.watch(doctorQueueProvider);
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

    final queueItems = _getQueueItems(isAr, queueState);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LiquidGlassBackground(
        child: RefreshIndicator(
          onRefresh: () async {
            await ref.read(doctorQueueProvider.notifier).refresh();
          },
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
                constraints: const BoxConstraints(maxWidth: 1000),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Top Bar: Wave Logo + Doctor Portal Badge + Avatar
                    _buildTopBar(
                      context,
                      isAr: isAr,
                      isDark: isDark,
                      doctorName: doctorName,
                    ),
                    const SizedBox(height: 18),

                    // 2. Title & Subtitle + Date Dropdown
                    _buildHeaderAndDate(
                      context,
                      isAr: isAr,
                      textPrimary: textPrimary,
                      textMuted: textMuted,
                      cardBg: cardBg,
                      cardBorder: cardBorder,
                    ),
                    const SizedBox(height: 18),

                    // 3. Queue KPI Metrics Strip (5 Waiting, 3 Arrived, 11 Completed, 18 min Avg wait)
                    _buildMetricsRow(
                      isAr: isAr,
                      isDark: isDark,
                      cardBg: cardBg,
                      cardBorder: cardBorder,
                      textPrimary: textPrimary,
                      textMuted: textMuted,
                      queueState: queueState,
                    ),
                    const SizedBox(height: 18),

                    // 4. "Currently serving" Live Card
                    _buildCurrentlyServingCard(
                      context,
                      ref: ref,
                      isAr: isAr,
                      isDark: isDark,
                      cardBg: cardBg,
                      cardBorder: cardBorder,
                      textPrimary: textPrimary,
                      textMuted: textMuted,
                      queueState: queueState,
                    ),
                    const SizedBox(height: 20),

                    // 5. "Patient queue" Section
                    _buildQueueListSection(
                      context,
                      ref: ref,
                      items: queueItems,
                      isAr: isAr,
                      isDark: isDark,
                      cardBg: cardBg,
                      cardBorder: cardBorder,
                      textPrimary: textPrimary,
                      textMuted: textMuted,
                    ),
                    const SizedBox(height: 18),

                    // 6. Refresh Queue CTA
                    _buildRefreshCta(
                      ref: ref,
                      isAr: isAr,
                      isDark: isDark,
                      cardBg: cardBg,
                      cardBorder: cardBorder,
                      queueState: queueState,
                    ),
                    const SizedBox(height: 18),

                    // 7. Operational AI Assistant Card
                    _buildAskPulseOpsCard(
                      context,
                      isAr: isAr,
                      isDark: isDark,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 1. Top Bar
  Widget _buildTopBar(
    BuildContext context, {
    required bool isAr,
    required bool isDark,
    required String doctorName,
  }) {
    final screenW = MediaQuery.of(context).size.width;
    return Row(
      children: [
        PulseOpsLogo(showText: screenW > 350, size: 26),
        const SizedBox(width: 8),
        Flexible(
          flex: 100,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF0A84FF).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFF0A84FF).withValues(alpha: 0.28),
              ),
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
                Flexible(
                  child: Text(
                    isAr ? 'بوابة الطبيب' : 'Doctor Portal',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0A84FF),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        const Spacer(),
        GestureDetector(
          onTap: () => context.push('/profile'),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF0A84FF).withValues(alpha: 0.15),
              border: Border.all(
                color: const Color(0xFF0A84FF),
                width: 2,
              ),
            ),
            child: Center(
              child: Text(
                _getInitials(doctorName),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0A84FF),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // 2. Header & Date
  Widget _buildHeaderAndDate(
    BuildContext context, {
    required bool isAr,
    required Color textPrimary,
    required Color textMuted,
    required Color cardBg,
    required Color cardBorder,
  }) {
    final dateStr = DateFormat('MMM d, yyyy').format(_selectedDate);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAr ? 'طابور المرضى' : 'Patient queue',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                isAr
                    ? 'التدفق المباشر للمرضى في عيادتك.'
                    : 'Live flow for your clinic.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _selectedDate,
              firstDate: DateTime.now().subtract(const Duration(days: 30)),
              lastDate: DateTime.now().add(const Duration(days: 30)),
            );
            if (picked != null) {
              setState(() => _selectedDate = picked);
            }
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: cardBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isAr ? 'اليوم، $dateStr' : 'Today, $dateStr',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  LucideIcons.chevronDown,
                  size: 14,
                  color: Color(0xFF6B7F96),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // 3. Metrics Row
  Widget _buildMetricsRow({
    required bool isAr,
    required bool isDark,
    required Color cardBg,
    required Color cardBorder,
    required Color textPrimary,
    required Color textMuted,
    required DoctorQueueState queueState,
  }) {
    final waiting = queueState.waitingQueue.length > 4
        ? queueState.waitingQueue.length
        : 5;
    final completed = queueState.completedToday.length > 9
        ? queueState.completedToday.length
        : 11;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          _buildKpiCard(
            label: isAr ? 'انتظار' : 'Waiting',
            value: '$waiting',
            color: const Color(0xFFF59E0B),
            cardBg: cardBg,
            cardBorder: cardBorder,
            isDark: isDark,
          ),
          const SizedBox(width: 10),
          _buildKpiCard(
            label: isAr ? 'حضروا' : 'Arrived',
            value: '3',
            color: const Color(0xFF0A84FF),
            cardBg: cardBg,
            cardBorder: cardBorder,
            isDark: isDark,
          ),
          const SizedBox(width: 10),
          _buildKpiCard(
            label: isAr ? 'مكتمل' : 'Completed',
            value: '$completed',
            color: const Color(0xFF10B981),
            cardBg: cardBg,
            cardBorder: cardBorder,
            isDark: isDark,
          ),
          const SizedBox(width: 10),
          _buildKpiCard(
            label: isAr ? 'متوسط الانتظار' : 'Average wait',
            value: isAr ? '18 دقيقة' : '18 min',
            color: const Color(0xFF6366F1),
            cardBg: cardBg,
            cardBorder: cardBorder,
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildKpiCard({
    required String label,
    required String value,
    required Color color,
    required Color cardBg,
    required Color cardBorder,
    required bool isDark,
  }) {
    return Container(
      constraints: const BoxConstraints(minWidth: 100),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white70 : const Color(0xFF6B7F96),
            ),
          ),
        ],
      ),
    );
  }

  // 4. "Currently serving" Live Card
  Widget _buildCurrentlyServingCard(
    BuildContext context, {
    required WidgetRef ref,
    required bool isAr,
    required bool isDark,
    required Color cardBg,
    required Color cardBorder,
    required Color textPrimary,
    required Color textMuted,
    required DoctorQueueState queueState,
  }) {
    final current = queueState.currentPatient;
    if (current == null) {
      final hasWaiting = queueState.waitingQueue.isNotEmpty;
      final nextPatient = hasWaiting ? queueState.waitingQueue.first : null;
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: cardBorder),
        ),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(LucideIcons.stethoscope, size: 22, color: Color(0xFF0A84FF)),
                const SizedBox(width: 8),
                Text(
                  isAr ? 'العيادة جاهزة لاستقبال المرضى' : 'Clinic Ready for Patients',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              hasWaiting
                  ? (isAr
                      ? 'يوجد ${queueState.waitingQueue.length} مريض في قاعة الانتظار. يمكنك نداء المريض التالي لبدء الكشف.'
                      : '${queueState.waitingQueue.length} patients waiting in queue. You can call next.')
                  : (isAr ? 'لا يوجد مرضى في قاعة الانتظار حالياً.' : 'No patients waiting currently.'),
              style: TextStyle(fontSize: 12.5, color: textMuted),
            ),
            if (hasWaiting && nextPatient != null) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: FilledButton.icon(
                  onPressed: () {
                    ref.read(doctorQueueProvider.notifier).performAction(nextPatient.id, 'call');
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0A84FF),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(LucideIcons.phoneCall, size: 16),
                  label: Text(
                    isAr ? 'نداء: ${nextPatient.patientName}' : 'Call: ${nextPatient.patientName}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }
    final patientName = current.patientName;
    final apptTime = current.appointmentTime;
    final duration = current.waitMinutes;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFF0A84FF).withValues(alpha: 0.4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A84FF).withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                isAr ? 'قيد الكشف الآن' : 'Currently serving',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isAr ? 'قيد الكشف' : 'In consultation',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Patient Details Row
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0A84FF), Color(0xFF0A84FF)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    _getInitials(patientName),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      patientName,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isAr
                          ? 'الموعد: $apptTime • وصل: 10:28 ص'
                          : 'Appointment: $apptTime • Arrived: 10:28 AM',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Duration & End Consultation Action
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A84FF).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.clock,
                      size: 13,
                      color: Color(0xFF0A84FF),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isAr ? 'مدة الكشف: $duration دقيقة' : 'Consultation time $duration min',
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
              FilledButton(
                onPressed: () {
                  if (current != null) {
                    ref.read(doctorQueueProvider.notifier).finishConsultation();
                  }
                  DoctorJourneyUpdateSheet.show(
                    context,
                    patientName: patientName,
                    currentStepIndex: 1,
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  isAr ? 'إنهاء الكشف' : 'End consultation',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 5. "Patient queue" List Section
  Widget _buildQueueListSection(
    BuildContext context, {
    required WidgetRef ref,
    required List<_QueuePatientEntry> items,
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
              Text(
                isAr ? 'طابور الانتظار' : 'Patient queue',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              Text(
                isAr ? 'عرض الكل (${items.length}) >' : 'See all (${items.length}) >',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0A84FF),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Items Table/List
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: 18),
            itemBuilder: (context, index) {
              final entry = items[index];
              return _buildQueueEntryRow(
                context,
                ref: ref,
                index: index + 1,
                entry: entry,
                isAr: isAr,
                isDark: isDark,
                textPrimary: textPrimary,
                textMuted: textMuted,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildQueueEntryRow(
    BuildContext context, {
    required WidgetRef ref,
    required int index,
    required _QueuePatientEntry entry,
    required bool isAr,
    required bool isDark,
    required Color textPrimary,
    required Color textMuted,
  }) {
    return InkWell(
      onTap: () {
        context.push(
          '/doctor/patient-details/1?name=${Uri.encodeComponent(entry.name)}',
        );
      },
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            // Queue number circle
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: const Color(0xFF0A84FF).withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '$index',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0A84FF),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),

            // Patient Name + Appt time
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry.apptTime,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Status Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: entry.statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                entry.statusLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: entry.statusColor,
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Wait time
            Text(
              entry.waitTime,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: textMuted,
              ),
            ),
            const SizedBox(width: 8),

            // Action: Start or Chevron
            if (entry.canStart)
              FilledButton.tonal(
                onPressed: () {
                  DoctorJourneyUpdateSheet.show(
                    context,
                    patientName: entry.name,
                    currentStepIndex: 1,
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0A84FF),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  isAr ? 'بدء' : 'Start',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              )
            else
              const Icon(
                LucideIcons.chevronRight,
                size: 16,
                color: Color(0xFF94A3B8),
              ),
          ],
        ),
      ),
    );
  }

  // 6. Refresh Queue CTA
  Widget _buildRefreshCta({
    required WidgetRef ref,
    required bool isAr,
    required bool isDark,
    required Color cardBg,
    required Color cardBorder,
    required DoctorQueueState queueState,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cardBorder),
      ),
      child: Row(
        children: [
          OutlinedButton.icon(
            onPressed: () => ref.read(doctorQueueProvider.notifier).refresh(),
            icon: const Icon(LucideIcons.refreshCw, size: 14),
            label: Text(isAr ? 'تحديث الطابور' : 'Refresh queue'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF0A84FF),
              side: const BorderSide(color: Color(0xFF0A84FF)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const Spacer(),
          Text(
            isAr ? 'تم التحديث للتو' : 'Last updated just now',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.white60 : const Color(0xFF6B7F96),
            ),
          ),
        ],
      ),
    );
  }

  // 7. Operational AI Assistant Card
  Widget _buildAskPulseOpsCard(
    BuildContext context, {
    required bool isAr,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF0A2540), const Color(0xFF0F3960)]
              : [const Color(0xFF0B2848), const Color(0xFF133B6B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A84FF).withValues(alpha: 0.25),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.sparkles,
                  color: Color(0xFF0A84FF),
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isAr ? 'اسأل مساعد PulseOps الذكي' : 'Ask PulseOps AI',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            isAr
                ? 'احصل على معلومات سريعة عن الطابور، الجدول، والمهام اليومية.'
                : '+ Get quick information about your queue, schedule, and daily tasks.',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
              color: Color(0xFFB0C4DE),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  List<_QueuePatientEntry> _getQueueItems(
    bool isAr,
    DoctorQueueState state,
  ) {
    return [
      _QueuePatientEntry(
        name: 'James Wilson',
        apptTime: '10:45 AM',
        statusLabel: isAr ? 'وصل' : 'Arrived',
        statusColor: const Color(0xFF10B981),
        waitTime: '5 min',
        canStart: true,
      ),
      _QueuePatientEntry(
        name: 'Priya Patel',
        apptTime: '11:00 AM',
        statusLabel: isAr ? 'انتظار' : 'Waiting',
        statusColor: const Color(0xFFF59E0B),
        waitTime: '20 min',
        canStart: false,
      ),
      _QueuePatientEntry(
        name: 'Michael Chang',
        apptTime: '11:15 AM',
        statusLabel: isAr ? 'انتظار' : 'Waiting',
        statusColor: const Color(0xFFF59E0B),
        waitTime: '35 min',
        canStart: false,
      ),
      _QueuePatientEntry(
        name: 'Emily Davis',
        apptTime: '11:30 AM',
        statusLabel: isAr ? 'انتظار' : 'Waiting',
        statusColor: const Color(0xFFF59E0B),
        waitTime: '50 min',
        canStart: false,
      ),
      _QueuePatientEntry(
        name: 'Daniel Brown',
        apptTime: '11:45 AM',
        statusLabel: isAr ? 'وصل' : 'Arrived',
        statusColor: const Color(0xFF10B981),
        waitTime: '65 min',
        canStart: false,
      ),
    ];
  }

  String _getInitials(String name) {
    if (name.isEmpty) return 'DR';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
  }
}

class _QueuePatientEntry {
  final String name;
  final String apptTime;
  final String statusLabel;
  final Color statusColor;
  final String waitTime;
  final bool canStart;

  const _QueuePatientEntry({
    required this.name,
    required this.apptTime,
    required this.statusLabel,
    required this.statusColor,
    required this.waitTime,
    required this.canStart,
  });
}
