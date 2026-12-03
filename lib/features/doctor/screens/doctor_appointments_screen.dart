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
import '../../appointments/models/appointment_model.dart';
import '../../appointments/providers/appointments_provider.dart';
import '../../appointments/screens/checkin_pass_screen.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/doctor_queue_provider.dart';
import '../../engagement/providers/engagement_providers.dart';
import '../../engagement/widgets/cancel_refund_choice_sheet.dart';
import '../../queue/providers/patient_queue_provider.dart';

/// Doctor Appointments Screen - 1:1 Pixel-Perfect Replica of
/// `C:\Users\Mohammed\Downloads\Project\Project\الدكتور\1 - Doctor My Appointments Mobile.png`
class DoctorAppointmentsScreen extends ConsumerStatefulWidget {
  const DoctorAppointmentsScreen({super.key});

  @override
  ConsumerState<DoctorAppointmentsScreen> createState() =>
      _DoctorAppointmentsScreenState();
}

class _DoctorAppointmentsScreenState
    extends ConsumerState<DoctorAppointmentsScreen> {
  String _selectedFilter = 'all';
  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = ref.watch(authProvider);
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
    final cardBg = isDark ? Colors.white.withAlpha(10) : Colors.white;
    final cardBorder = isDark ? Colors.white12 : const Color(0xFFE2E8F0);

    final queueState = ref.watch(doctorQueueProvider);
    // Real appointments dataset from backend & queue
    final doctorAppointments = _getDoctorScheduleItems(
      isAr,
      appointmentsState.appointments,
      queueState,
    );
    final filtered = _filterSchedule(doctorAppointments, _selectedFilter);

    final totalCount = doctorAppointments.length;
    final waitingCount = doctorAppointments
        .where((a) => a.statusKey == 'waiting' || a.statusKey == 'arrived')
        .length;
    final inConsultCount = doctorAppointments
        .where((a) => a.statusKey == 'in_consultation')
        .length;
    final completedCount = doctorAppointments
        .where((a) => a.statusKey == 'completed')
        .length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LiquidGlassBackground(
        child: RefreshIndicator(
          onRefresh: () async {
            await ref.read(doctorQueueProvider.notifier).refresh();
            await ref
                .read(appointmentsProvider.notifier)
                .fetchAppointmentsFromBackend();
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

                    // 2. Greeting & Title + Book for myself
                    _buildHeader(
                      context,
                      isAr: isAr,
                      textPrimary: textPrimary,
                      textMuted: textMuted,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 16),

                    if (mySelfBooking != null) ...[
                      _buildMyStaffBookingBanner(
                        context,
                        mySelfBooking,
                        isAr: isAr,
                        isDark: isDark,
                        textPrimary: textPrimary,
                        textMuted: textMuted,
                      ),
                      const SizedBox(height: 16),
                    ],

                    // 3. Date Selector Pill + Summary Count Pill
                    _buildDateAndCountStrip(
                      context,
                      isAr: isAr,
                      isDark: isDark,
                      totalCount: totalCount,
                      cardBg: cardBg,
                      cardBorder: cardBorder,
                      textPrimary: textPrimary,
                    ),
                    const SizedBox(height: 16),

                    // 4. Filter Tabs / Chips
                    _buildFilterChips(
                      isAr: isAr,
                      isDark: isDark,
                      totalCount: totalCount,
                      waitingCount: waitingCount,
                      inConsultCount: inConsultCount,
                      completedCount: completedCount,
                    ),
                    const SizedBox(height: 20),

                    // 5. Vertical Hourly Timeline Schedule
                    _buildTimelineSchedule(
                      context,
                      items: filtered,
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
      ),
    );
  }

  // Top Bar
  Widget _buildMyStaffBookingBanner(
    BuildContext context,
    AppointmentModel appt, {
    required bool isAr,
    required bool isDark,
    required Color textPrimary,
    required Color textMuted,
  }) {
    final paidAmount = appt.isPaid ? (appt.paymentAmount ?? appt.fee) : 0.0;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F2B3E) : const Color(0xFFEBF8FA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF0A84FF).withAlpha(100)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF0A84FF).withAlpha(40),
              shape: BoxShape.circle,
            ),
            child: const Icon(LucideIcons.ticket, size: 18, color: Color(0xFF0A84FF)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      isAr ? 'حجزك الشخصي ككادر' : 'Staff Self-Booking',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.teal.withAlpha(30),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isAr ? 'خصم 50%' : '50% Off',
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.teal,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${appt.getLocalizedDoctorName(isAr)} • ${DateFormat('h:mm a', isAr ? 'ar' : 'en').format(appt.dateTime)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: () => showCheckInPassSheet(context, appointment: appt),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0A84FF),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(LucideIcons.qrCode, size: 14),
            label: Text(
              isAr ? 'التذكرة' : 'Pass',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: isAr ? 'إلغاء الحجز' : 'Cancel booking',
            icon: const Icon(LucideIcons.trash2, size: 16, color: AppColors.rose),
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
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context, {
    required bool isAr,
    required bool isDark,
    required String doctorName,
  }) {
    return Row(
      children: [
        const PulseOpsLogo(showText: true, size: 28),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
        GestureDetector(
          onTap: () => context.push('/profile'),
          child: Container(
            width: 40,
            height: 40,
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

  // Header
  Widget _buildHeader(
    BuildContext context, {
    required bool isAr,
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
                isAr ? 'مواعيدي' : 'My appointments',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isAr
                    ? 'إدارة زيارات المرضى المجدولة اليوم.'
                    : 'Manage today\'s patient visits.',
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

  // Date strip + Count pill
  Widget _buildDateAndCountStrip(
    BuildContext context, {
    required bool isAr,
    required bool isDark,
    required int totalCount,
    required Color cardBg,
    required Color cardBorder,
    required Color textPrimary,
  }) {
    final dateStr = DateFormat('EEE d MMM yyyy').format(_selectedDate);

    return Row(
      children: [
        // Date Selector button
        Expanded(
          child: InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime.now().subtract(const Duration(days: 30)),
                lastDate: DateTime.now().add(const Duration(days: 60)),
              );
              if (picked != null) {
                setState(() => _selectedDate = picked);
              }
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cardBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.calendar,
                    size: 15,
                    color: Color(0xFF0A84FF),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      isAr ? 'اليوم، $dateStr' : 'Today, $dateStr',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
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
        ),
        const SizedBox(width: 8),
        // Total appointments pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFF0A84FF).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            isAr ? '$totalCount موعد' : '$totalCount appts',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0A84FF),
            ),
          ),
        ),
      ],
    );
  }

  // Filter chips
  Widget _buildFilterChips({
    required bool isAr,
    required bool isDark,
    required int totalCount,
    required int waitingCount,
    required int inConsultCount,
    required int completedCount,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          _buildFilterChip(
            id: 'all',
            label: isAr ? 'الكل ($totalCount)' : 'All ($totalCount)',
            isSelected: _selectedFilter == 'all',
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            id: 'waiting',
            label: isAr ? 'انتظار ($waitingCount)' : 'Waiting ($waitingCount)',
            isSelected: _selectedFilter == 'waiting',
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            id: 'in_consultation',
            label: isAr
                ? 'قيد الكشف ($inConsultCount)'
                : 'In consultation ($inConsultCount)',
            isSelected: _selectedFilter == 'in_consultation',
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            id: 'completed',
            label: isAr
                ? 'مكتملة ($completedCount)'
                : 'Completed ($completedCount)',
            isSelected: _selectedFilter == 'completed',
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String id,
    required String label,
    required bool isSelected,
  }) {
    return InkWell(
      onTap: () => setState(() => _selectedFilter = id),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF0A84FF)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF0A84FF)
                : const Color(0xFFCBD5E1),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? Colors.white : const Color(0xFF6B7F96),
          ),
        ),
      ),
    );
  }

  // Vertical timeline schedule
  Widget _buildTimelineSchedule(
    BuildContext context, {
    required List<_DoctorScheduleItem> items,
    required bool isAr,
    required bool isDark,
    required Color cardBg,
    required Color cardBorder,
    required Color textPrimary,
    required Color textMuted,
  }) {
    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cardBorder),
        ),
        child: Center(
          child: Text(
            isAr ? 'لا توجد مواعيد في هذا التصنيف' : 'No appointments in this category',
            style: TextStyle(fontSize: 14, color: textMuted),
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = items[index];
        return _buildTimelineRow(
          context,
          item: item,
          isAr: isAr,
          isDark: isDark,
          cardBg: cardBg,
          cardBorder: cardBorder,
          textPrimary: textPrimary,
          textMuted: textMuted,
        );
      },
    );
  }

  Widget _buildTimelineRow(
    BuildContext context, {
    required _DoctorScheduleItem item,
    required bool isAr,
    required bool isDark,
    required Color cardBg,
    required Color cardBorder,
    required Color textPrimary,
    required Color textMuted,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Column: Time Slot
        SizedBox(
          width: 60,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.time,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: textPrimary,
                ),
              ),
              Text(
                item.period,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),

        // Right Column: Patient Card
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: item.statusKey == 'in_consultation'
                    ? const Color(0xFF0A84FF).withValues(alpha: 0.5)
                    : cardBorder,
                width: item.statusKey == 'in_consultation' ? 1.5 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                // Initials Circle
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: item.badgeColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      item.initials,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: item.badgeColor,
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
                        item.patientName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: item.badgeColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.statusLabel,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: item.badgeColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Action Button
                FilledButton.tonal(
                  onPressed: () {
                    context.push(
                      '/doctor/patient-details/1?name=${Uri.encodeComponent(item.patientName)}',
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: item.actionBg,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    item.actionLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: item.actionTextColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<_DoctorScheduleItem> _filterSchedule(
    List<_DoctorScheduleItem> all,
    String filter,
  ) {
    if (filter == 'all') return all;
    if (filter == 'waiting') {
      return all
          .where((a) => a.statusKey == 'waiting' || a.statusKey == 'arrived')
          .toList();
    }
    return all.where((a) => a.statusKey == filter).toList();
  }

  List<_DoctorScheduleItem> _getDoctorScheduleItems(
    bool isAr,
    List<AppointmentModel> appointments,
    DoctorQueueState queueState,
  ) {
    final items = <_DoctorScheduleItem>[];

    // 1. Current active patient in consultation
    if (queueState.currentPatient != null) {
      final p = queueState.currentPatient!;
      final cleanTime = p.appointmentTime.replaceAll(RegExp(r'[^\d:]'), '').trim();
      final isPm = p.appointmentTime.toUpperCase().contains('PM') || p.appointmentTime.contains('م');
      items.add(_DoctorScheduleItem(
        time: cleanTime.isNotEmpty ? cleanTime : '10:00',
        period: isPm ? (isAr ? 'م' : 'PM') : (isAr ? 'ص' : 'AM'),
        patientName: p.patientName,
        initials: _getInitials(p.patientName),
        statusKey: 'in_consultation',
        statusLabel: isAr ? 'قيد الكشف' : 'In consultation',
        badgeColor: const Color(0xFF0A84FF),
        actionLabel: isAr ? 'متابعة' : 'Continue',
        actionBg: const Color(0xFF0A84FF),
        actionTextColor: Colors.white,
      ));
    }

    // 2. Waiting queue patients
    for (final p in queueState.waitingQueue) {
      final isArrived = p.status == 'CALLED' || p.waitMinutes > 0;
      final cleanTime = p.appointmentTime.replaceAll(RegExp(r'[^\d:]'), '').trim();
      final isPm = p.appointmentTime.toUpperCase().contains('PM') || p.appointmentTime.contains('م');
      items.add(_DoctorScheduleItem(
        time: cleanTime.isNotEmpty ? cleanTime : '10:30',
        period: isPm ? (isAr ? 'م' : 'PM') : (isAr ? 'ص' : 'AM'),
        patientName: p.patientName,
        initials: _getInitials(p.patientName),
        statusKey: isArrived ? 'arrived' : 'waiting',
        statusLabel: isArrived
            ? (isAr ? 'تم النداء' : 'Called')
            : (isAr ? 'انتظار' : 'Waiting'),
        badgeColor: isArrived ? const Color(0xFF0A84FF) : const Color(0xFFF59E0B),
        actionLabel: isAr ? 'بدء' : 'Start',
        actionBg: const Color(0xFF0A84FF),
        actionTextColor: Colors.white,
      ));
    }

    // 3. Real appointments from backend
    for (final apt in appointments) {
      if (items.any((x) => x.patientName == apt.patientName)) continue;
      final status = apt.status.toLowerCase();
      final isCompleted = status == 'completed';
      final isInConsult = status == 'in_consultation';
      final isWaiting = status == 'waiting' || status == 'arrived';
      final statusKey = isCompleted
          ? 'completed'
          : (isInConsult ? 'in_consultation' : (isWaiting ? 'waiting' : 'booked'));
      final color = isCompleted
          ? const Color(0xFF10B981)
          : (isInConsult
              ? const Color(0xFF0A84FF)
              : (isWaiting ? const Color(0xFFF59E0B) : const Color(0xFF6B7F96)));
      final label = isCompleted
          ? (isAr ? 'مكتمل' : 'Completed')
          : (isInConsult
              ? (isAr ? 'قيد الكشف' : 'In consultation')
              : (isWaiting
                  ? (isAr ? 'انتظار' : 'Waiting')
                  : (isAr ? 'مجدول' : 'Scheduled')));
      final h = apt.dateTime.hour;
      final m = apt.dateTime.minute.toString().padLeft(2, '0');
      final period = h >= 12 ? (isAr ? 'م' : 'PM') : (isAr ? 'ص' : 'AM');
      final displayH = h == 0 ? 12 : (h > 12 ? h - 12 : h);

      items.add(_DoctorScheduleItem(
        time: '$displayH:$m',
        period: period,
        patientName: (apt.patientName ?? '').isNotEmpty ? apt.patientName! : (isAr ? 'مريض مسجل' : 'Patient'),
        initials: _getInitials(apt.patientName ?? 'P'),
        statusKey: statusKey,
        statusLabel: label,
        badgeColor: color,
        actionLabel: isCompleted
            ? (isAr ? 'عرض' : 'View')
            : (isInConsult ? (isAr ? 'متابعة' : 'Continue') : (isAr ? 'بدء' : 'Start')),
        actionBg: color.withOpacity(0.12),
        actionTextColor: color,
      ));
    }

    return items;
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

class _DoctorScheduleItem {
  final String time;
  final String period;
  final String patientName;
  final String initials;
  final String statusKey;
  final String statusLabel;
  final Color badgeColor;
  final String actionLabel;
  final Color actionBg;
  final Color actionTextColor;

  const _DoctorScheduleItem({
    required this.time,
    required this.period,
    required this.patientName,
    required this.initials,
    required this.statusKey,
    required this.statusLabel,
    required this.badgeColor,
    required this.actionLabel,
    required this.actionBg,
    required this.actionTextColor,
  });
}
