import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../../core/widgets/pulseops_logo.dart';
import 'package:intl/intl.dart';
import '../../appointments/models/appointment_model.dart';
import '../../appointments/providers/appointments_provider.dart';
import '../../appointments/screens/checkin_pass_screen.dart';
import '../../appointments/widgets/reschedule_appointment_sheet.dart';
import '../../auth/providers/auth_provider.dart';
import '../../doctor/providers/doctor_queue_provider.dart';
import '../../engagement/providers/engagement_providers.dart';
import '../../engagement/widgets/cancel_refund_choice_sheet.dart';
import '../../queue/providers/patient_queue_provider.dart';

/// Doctor Dashboard Screen - 1:1 Pixel-Perfect Replica of
/// `C:\Users\Mohammed\Downloads\Project\Project\الدكتور\5 - Doctor Dashboard Showcase Mobile.png`
class DoctorDashboardScreen extends ConsumerWidget {
  const DoctorDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = ref.watch(authProvider);
    final queueState = ref.watch(doctorQueueProvider);
    final appointmentsState = ref.watch(appointmentsProvider);
    final mySelfBooking = appointmentsState.appointments.where((a) {
      final status = a.status.toLowerCase();
      return a.isUpcoming && status != 'cancelled' && status != 'completed' && status != 'no_show';
    }).firstOrNull;
    final doctorName = auth.user?.name.isNotEmpty == true
        ? auth.user!.name
        : 'Dr. Omar Hassan';

    final textPrimary = isDark
        ? AppColors.textDarkPrimary
        : const Color(0xFF0B2848);
    final textMuted = isDark
        ? AppColors.textDarkSecondary
        : const Color(0xFF6B7F96);
    final cardBg = isDark
        ? Colors.white.withAlpha(10)
        : Colors.white;
    final cardBorder = isDark
        ? Colors.white12
        : const Color(0xFFE2E8F0);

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
                constraints: const BoxConstraints(maxWidth: 1200),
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
                    const SizedBox(height: 20),

                    // 2. Greeting Section + Book for myself Action
                    _buildGreetingHeader(
                      context,
                      isAr: isAr,
                      doctorName: doctorName,
                      textPrimary: textPrimary,
                      textMuted: textMuted,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 20),

                    if (mySelfBooking != null) ...[
                      _buildMyStaffBookingCard(
                        context,
                        ref,
                        mySelfBooking,
                        isAr: isAr,
                        isDark: isDark,
                        textPrimary: textPrimary,
                        textMuted: textMuted,
                      ),
                    ],

                    // Desktop / Mobile Adaptive Layout
                    if (context.isDesktop)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 6,
                            child: Column(
                              children: [
                                _buildNowServingCard(
                                  context,
                                  ref: ref,
                                  isAr: isAr,
                                  isDark: isDark,
                                  queueState: queueState,
                                  cardBg: cardBg,
                                  cardBorder: cardBorder,
                                ),
                                const SizedBox(height: 18),
                                _buildTodayAtAGlanceGrid(
                                  isAr: isAr,
                                  isDark: isDark,
                                  queueState: queueState,
                                  cardBg: cardBg,
                                  cardBorder: cardBorder,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            flex: 5,
                            child: Column(
                              children: [
                                _buildUpNextSection(
                                  context,
                                  ref: ref,
                                  isAr: isAr,
                                  isDark: isDark,
                                  queueState: queueState,
                                  cardBg: cardBg,
                                  cardBorder: cardBorder,
                                ),
                                const SizedBox(height: 18),
                                _buildJourneyUpdatesSection(
                                  context,
                                  isAr: isAr,
                                  isDark: isDark,
                                  queueState: queueState,
                                  cardBg: cardBg,
                                  cardBorder: cardBorder,
                                ),
                                const SizedBox(height: 18),
                                _buildAskPulseOpsCard(
                                  context,
                                  isAr: isAr,
                                  isDark: isDark,
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    else ...[
                      // Mobile single-column sequence
                      _buildNowServingCard(
                        context,
                        ref: ref,
                        isAr: isAr,
                        isDark: isDark,
                        queueState: queueState,
                        cardBg: cardBg,
                        cardBorder: cardBorder,
                      ),
                      const SizedBox(height: 18),
                      _buildTodayAtAGlanceGrid(
                        isAr: isAr,
                        isDark: isDark,
                        queueState: queueState,
                        cardBg: cardBg,
                        cardBorder: cardBorder,
                      ),
                      const SizedBox(height: 18),
                      _buildUpNextSection(
                        context,
                        ref: ref,
                        isAr: isAr,
                        isDark: isDark,
                        queueState: queueState,
                        cardBg: cardBg,
                        cardBorder: cardBorder,
                      ),
                      const SizedBox(height: 18),
                      _buildJourneyUpdatesSection(
                        context,
                        isAr: isAr,
                        isDark: isDark,
                        queueState: queueState,
                        cardBg: cardBg,
                        cardBorder: cardBorder,
                      ),
                      const SizedBox(height: 18),
                      _buildAskPulseOpsCard(
                        context,
                        isAr: isAr,
                        isDark: isDark,
                      ),
                    ],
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
        // PulseOps Wave Logo
        PulseOpsLogo(
          showText: screenW > 480,
          size: 26,
        ),
        const SizedBox(width: 8),
        // Doctor Portal Badge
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
        // Doctor Profile Avatar
        GestureDetector(
          onTap: () => context.push('/profile'),
          child: Container(
            width: 36,
            height: 36,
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

  // 2. Greeting Header + Book for myself
  Widget _buildGreetingHeader(
    BuildContext context, {
    required bool isAr,
    required String doctorName,
    required Color textPrimary,
    required Color textMuted,
    required bool isDark,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAr ? 'صباح الخير،' : 'Good morning,',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: textMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                doctorName,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isAr
                    ? 'جاهز ليوم عمل رائع وخدمة متميزة.'
                    : 'Ready for another day of great care.',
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
        // Book for myself pill
        InkWell(
          onTap: () => context.push('/book?self=1'),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withAlpha(12) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFF0A84FF).withValues(alpha: 0.4),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0A84FF).withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  LucideIcons.calendarPlus,
                  size: 15,
                  color: Color(0xFF0A84FF),
                ),
                const SizedBox(width: 6),
                Text(
                  isAr ? 'احجز لنفسي' : 'Book for myself',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0A84FF),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // 3. "Now serving" Hero Card
  Widget _buildNowServingCard(
    BuildContext context, {
    required WidgetRef ref,
    required bool isAr,
    required bool isDark,
    required DoctorQueueState queueState,
    required Color cardBg,
    required Color cardBorder,
  }) {
    final current = queueState.currentPatient;
    if (current == null) {
      final hasWaiting = queueState.waitingQueue.isNotEmpty;
      final nextPatient = hasWaiting ? queueState.waitingQueue.first : null;
      return Container(
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
            width: 1.2,
          ),
        ),
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFF0A84FF).withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.stethoscope,
                size: 26,
                color: Color(0xFF0A84FF),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              isAr ? 'العيادة جاهزة لاستقبال المرضى' : 'Clinic Ready for Patients',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : const Color(0xFF0B2848),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              hasWaiting
                  ? (isAr
                      ? 'يوجد \${queueState.waitingQueue.length} مريض في قاعة الانتظار'
                      : '\${queueState.waitingQueue.length} patients waiting in queue')
                  : (isAr ? 'لا يوجد مريض قيد الكشف حالياً' : 'No patients currently in consultation'),
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B7F96)),
            ),
            const SizedBox(height: 16),
            if (hasWaiting && nextPatient != null)
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton.icon(
                  onPressed: () {
                    ref.read(doctorQueueProvider.notifier).performAction(nextPatient.id, 'call');
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0A84FF),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  icon: const Icon(LucideIcons.phoneCall, size: 17),
                  label: Text(
                    isAr ? 'نداء المريض: \${nextPatient.patientName}' : 'Call: \${nextPatient.patientName}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              )
            else
              OutlinedButton.icon(
                onPressed: () => ref.read(doctorQueueProvider.notifier).refresh(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0A84FF),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(LucideIcons.refreshCw, size: 15),
                label: Text(isAr ? 'تحديث حالة العيادة' : 'Refresh clinic status'),
              ),
          ],
        ),
      );
    }

    final patientName = current.patientName;
    final apptTime = current.appointmentTime;
    final waitMin = current.waitMinutes;

    return Container(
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
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Row with Glowing Live Pulse
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF0A84FF).withValues(alpha: 0.08),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                    color: Color(0xFF10B981),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isAr ? 'قيد الكشف الآن' : 'Now serving',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0A84FF),
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isAr ? 'العيادة مباشرة' : 'Clinic live',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF10B981),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Patient Initials Avatar
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF0A84FF), Color(0xFF0A84FF)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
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
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0B2848),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            isAr
                                ? 'أمراض القلب • $apptTime • غرفة الكشف A'
                                : 'Cardiology • $apptTime • Consultation room A',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: isDark
                                  ? Colors.white70
                                  : const Color(0xFF6B7F96),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Tags row
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _buildPillBadge(
                      icon: LucideIcons.checkCircle2,
                      label: isAr
                          ? 'تم الحضور • 10:28 ص'
                          : 'Checked in • 10:28 AM',
                      color: const Color(0xFF0A84FF),
                    ),
                    _buildPillBadge(
                      icon: LucideIcons.clock,
                      label: isAr
                          ? 'مدة الكشف: $waitMin دقيقة'
                          : '$waitMin min',
                      color: const Color(0xFF0A84FF),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Start consultation CTA
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: () {
                      if (current != null) {
                        ref
                            .read(doctorQueueProvider.notifier)
                            .performAction(current.id, 'start');
                      }
                      _openPatientDetails(context, patientName: patientName);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0A84FF),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(LucideIcons.playCircle, size: 18),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            isAr ? 'بدء الكشف الطبي' : 'Start consultation',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Next patient in 18 min footer
                Row(
                  children: [
                    const Icon(
                      LucideIcons.clock,
                      size: 14,
                      color: Color(0xFF6B7F96),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        isAr
                            ? 'المريض التالي خلال 18 دقيقة'
                            : 'Next patient in 18 min',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF6B7F96),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 4. "Today at a glance" Grid (4 metrics)
  Widget _buildTodayAtAGlanceGrid({
    required bool isAr,
    required bool isDark,
    required DoctorQueueState queueState,
    required Color cardBg,
    required Color cardBorder,
  }) {
    final waitingCount = queueState.waitingQueue.length;
    final inConsultCount = queueState.currentPatient != null ? 1 : 0;
    final completedCount = queueState.completedToday.length;
    final totalCount = waitingCount + inConsultCount + completedCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isAr ? 'نظرة سريعة على اليوم' : 'Today at a glance',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : const Color(0xFF0B2848),
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.18,
          children: [
            _buildStatCard(
              title: isAr ? 'إجمالي المواعيد' : 'Appointments',
              value: '$totalCount',
              trend: 'Today total',
              trendAr: 'إجمالي اليوم',
              icon: LucideIcons.calendar,
              accentColor: const Color(0xFF0A84FF),
              cardBg: cardBg,
              cardBorder: cardBorder,
              isDark: isDark,
              isAr: isAr,
            ),
            _buildStatCard(
              title: isAr ? 'في الانتظار' : 'Waiting',
              value: '$waitingCount',
              trend: '$waitingCount waiting',
              trendAr: '$waitingCount في الانتظار',
              icon: LucideIcons.clock,
              accentColor: const Color(0xFFF59E0B),
              cardBg: cardBg,
              cardBorder: cardBorder,
              isDark: isDark,
              isAr: isAr,
            ),
            _buildStatCard(
              title: isAr ? 'قيد الكشف' : 'In consultation',
              value: '$inConsultCount',
              trend: 'In progress',
              trendAr: 'قيد الفحص الآن',
              icon: LucideIcons.stethoscope,
              accentColor: const Color(0xFF0A84FF),
              cardBg: cardBg,
              cardBorder: cardBorder,
              isDark: isDark,
              isAr: isAr,
            ),
            _buildStatCard(
              title: isAr ? 'المكتملة' : 'Completed',
              value: '$completedCount',
              trend: '$completedCount completed',
              trendAr: '$completedCount تم فحصهم',
              icon: LucideIcons.checkCircle2,
              accentColor: const Color(0xFF10B981),
              cardBg: cardBg,
              cardBorder: cardBorder,
              isDark: isDark,
              isAr: isAr,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required String trend,
    required String trendAr,
    required IconData icon,
    required Color accentColor,
    required Color cardBg,
    required Color cardBorder,
    required bool isDark,
    required bool isAr,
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : const Color(0xFF0B2848),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 16, color: accentColor),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white70 : const Color(0xFF0B2848),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isAr ? trendAr : trend,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF10B981),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 5. "Up next" Queue Preview
  Widget _buildUpNextSection(
    BuildContext context, {
    required WidgetRef ref,
    required bool isAr,
    required bool isDark,
    required DoctorQueueState queueState,
    required Color cardBg,
    required Color cardBorder,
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
                child: Text(
                  isAr ? 'التالي في القائمة' : 'Up next',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF0B2848),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => context.push('/doctor/queue'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Row(
                  children: [
                    Text(
                      isAr ? 'عرض الكل' : 'View all',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0A84FF),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      LucideIcons.chevronRight,
                      size: 14,
                      color: Color(0xFF0A84FF),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (queueState.waitingQueue.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Column(
                  children: [
                    const Icon(LucideIcons.checkCircle2, size: 28, color: Color(0xFF10B981)),
                    const SizedBox(height: 8),
                    Text(
                      isAr ? 'قائمة الانتظار فارغة حالياً' : 'No patients waiting in queue',
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B7F96)),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            for (int i = 0; i < queueState.waitingQueue.take(3).length; i++) ...[
              if (i > 0) const Divider(height: 18),
              Builder(builder: (ctx) {
                final item = queueState.waitingQueue[i];
                return _buildQueuePreviewItem(
                  context,
                  name: item.patientName,
                  type: isAr ? 'كشف بالعيادة' : 'Consultation',
                  time: item.appointmentTime,
                  status: item.status == 'CALLED'
                      ? (isAr ? 'تم النداء' : 'Called')
                      : (isAr ? 'انتظار' : 'Waiting'),
                  statusColor: item.status == 'CALLED'
                      ? const Color(0xFF0A84FF)
                      : const Color(0xFFF59E0B),
                  actionLabel: isAr ? 'بدء' : 'Start',
                  isDark: isDark,
                  isAr: isAr,
                  onAction: () {
                    ref.read(doctorQueueProvider.notifier).performAction(item.id, 'start');
                    _openPatientDetails(context, patientName: item.patientName);
                  },
                );
              }),
            ],
          ]
        ],
      ),
    );
  }

  Widget _buildQueuePreviewItem(
    BuildContext context, {
    required String name,
    required String type,
    required String time,
    required String status,
    required Color statusColor,
    required String actionLabel,
    required bool isDark,
    required bool isAr,
    required VoidCallback onAction,
  }) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFF0A84FF).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              _getInitials(name),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF0A84FF),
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
                name,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF0B2848),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$type • $time',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white70 : const Color(0xFF6B7F96),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            status,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: statusColor,
            ),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton.tonal(
          onPressed: onAction,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            actionLabel,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  // 6. "Journey updates" Section
  Widget _buildJourneyUpdatesSection(
    BuildContext context, {
    required bool isAr,
    required bool isDark,
    required DoctorQueueState queueState,
    required Color cardBg,
    required Color cardBorder,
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
                child: Text(
                  isAr ? 'تحديثات الرحلة العلاجية' : 'Journey updates',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF0B2848),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => context.push('/journey'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Row(
                  children: [
                    Text(
                      isAr ? 'عرض الكل' : 'View all',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0A84FF),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      LucideIcons.chevronRight,
                      size: 14,
                      color: Color(0xFF0A84FF),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (queueState.completedToday.isEmpty && queueState.waitingQueue.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  isAr ? 'لا توجد تحديثات سريرية جديدة اليوم' : 'No clinical journey updates today',
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B7F96)),
                ),
              ),
            )
          else ...[
            for (final item in queueState.completedToday.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildJourneyUpdateItem(
                  time: item.appointmentTime,
                  title: isAr ? '${item.patientName} • اكتمل الكشف' : '${item.patientName} • Completed',
                  subtitle: isAr ? 'تم إنهاء الفحص السريري' : 'Consultation finished',
                  icon: LucideIcons.checkCircle2,
                  color: const Color(0xFF10B981),
                  isDark: isDark,
                ),
              ),
          ]
        ],
      ),
    );
  }

  Widget _buildJourneyUpdateItem({
    required String time,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool isDark,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 14, color: color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : const Color(0xFF0B2848),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white70 : const Color(0xFF6B7F96),
                ),
              ),
            ],
          ),
        ),
        Text(
          time,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Color(0xFF6B7F96),
          ),
        ),
      ],
    );
  }

  // 7. Operational AI Assistant Card
  Widget _buildMyStaffBookingCard(
    BuildContext context,
    WidgetRef ref,
    AppointmentModel appt, {
    required bool isAr,
    required bool isDark,
    required Color textPrimary,
    required Color textMuted,
  }) {
    final paidAmount = appt.isPaid ? (appt.paymentAmount ?? appt.fee) : 0.0;
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF0F2B3E), const Color(0xFF0D2233)]
              : [const Color(0xFFEBF8FA), const Color(0xFFF0FDF4)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF0A84FF).withAlpha(120),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A84FF).withAlpha(30),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A84FF).withAlpha(40),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  LucideIcons.ticket,
                  color: Color(0xFF0A84FF),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr
                          ? 'حجزك الشخصي ككادر طبي • تتبع دورك'
                          : 'My Staff Appointment • Live Queue',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    Text(
                      isAr
                          ? 'كشف طبي شخصي بخصم الكادر 50%'
                          : 'Personal visit with 50% staff discount',
                      style: TextStyle(
                        fontSize: 11,
                        color: textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.teal.withAlpha(30),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.teal),
                ),
                child: Text(
                  isAr ? 'خصم كادر 50%' : '50% Staff',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.teal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? Colors.black26 : Colors.white.withAlpha(200),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appt.getLocalizedDoctorName(isAr),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${appt.getLocalizedDepartment(isAr)} • ${appt.getLocalizedHospitalName(isAr)}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: textMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(LucideIcons.clock, size: 12, color: Color(0xFF0A84FF)),
                          const SizedBox(width: 4),
                          Text(
                            DateFormat('EEEE d MMM • h:mm a', isAr ? 'ar' : 'en').format(appt.dateTime),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0A84FF),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => showCheckInPassSheet(context, appointment: appt),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0A84FF),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(LucideIcons.qrCode, size: 16),
                label: Text(
                  isAr ? 'تذكرة الدخول والباركود' : 'Check-in Pass & QR',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => context.push('/journey'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDark ? Colors.white : const Color(0xFF0B2848),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(LucideIcons.navigation, size: 16),
                label: Text(
                  isAr ? 'تتبع مسار دورك' : 'Track Queue',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final ok = await showRescheduleAppointmentSheet(
                    context,
                    appointment: appt,
                  );
                  if (ok == true) {
                    await ref.read(appointmentsProvider.notifier).fetchAppointmentsFromBackend();
                  }
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0A84FF),
                  side: const BorderSide(color: Color(0xFF0A84FF)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(LucideIcons.calendarClock, size: 16),
                label: Text(
                  isAr ? 'تعديل الموعد' : 'Reschedule',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  final decision = await showCancelRefundChoiceSheet(
                    context,
                    isAr: isAr,
                    doctorName: appt.getLocalizedDoctorName(isAr),
                    paidAmount: paidAmount,
                    isPaid: appt.isPaid,
                    departmentName: appt.getLocalizedDepartment(isAr),
                  );
                  if (decision != null) {
                    await ref
                        .read(appointmentsProvider.notifier)
                        .cancelAppointment(appt.id, refundTo: decision.refundTo);
                    ref.invalidate(patientQueueProvider);
                    ref.invalidate(walletProvider);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isAr ? 'تم إلغاء الحجز بنجاح.' : 'Appointment cancelled successfully.',
                          ),
                          backgroundColor: AppColors.success,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  }
                },
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.rose,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                ),
                icon: const Icon(LucideIcons.trash2, size: 15, color: AppColors.rose),
                label: Text(
                  isAr ? 'إلغاء الحجز' : 'Cancel',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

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
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B2848).withValues(alpha: 0.2),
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
                ? 'احصل على معلومات فورية وسريعة عن جدولك، مرضاك، والمهام التشغيلية اليومية.'
                : '+ Get quick information about your schedule, patients, and daily tasks.',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
              color: Color(0xFFB0C4DE),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: () => context.push('/ai-assistant'),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.search,
                    size: 16,
                    color: Color(0xFF0A84FF),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isAr
                          ? 'اسأل سؤالاً عن مرضاك، جدولك، أو مجريات اليوم...'
                          : 'Ask a question about your patients, schedule, or day...',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFCBD5E1),
                      ),
                    ),
                  ),
                  const Icon(
                    LucideIcons.arrowRight,
                    size: 14,
                    color: Color(0xFF0A84FF),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPillBadge({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  void _openPatientDetails(BuildContext context, {required String patientName}) {
    context.push('/doctor/patient-details/1?name=${Uri.encodeComponent(patientName)}');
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
