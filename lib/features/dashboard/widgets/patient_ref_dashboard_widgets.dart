import 'dart:async';

import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../appointments/models/appointment_model.dart';
import '../../appointments/screens/checkin_pass_screen.dart';
import '../../auth/models/user_model.dart';
import '../../queue/providers/patient_queue_provider.dart';

/// 1. Top Greeting Header with 3D Hospital Graphic matching 2 - Patient Home Dashboard.png
class PatientRefGreetingHeader extends StatelessWidget {
  final UserModel? user;
  final bool isAr;
  final bool isDark;
  final bool isMobile;

  const PatientRefGreetingHeader({
    super.key,
    required this.user,
    required this.isAr,
    required this.isDark,
    required this.isMobile,
  });

  @override
  Widget build(BuildContext context) {
    final name = (user?.name ?? '').trim();
    final firstName = name.isEmpty
        ? (isAr ? 'أحمد' : 'Ahmed')
        : name.split(' ').first;

    final hour = DateTime.now().hour;
    final String greetingLabel;
    if (hour < 12) {
      greetingLabel = isAr ? 'صباح الخير،' : 'GOOD MORNING,';
    } else if (hour < 17) {
      greetingLabel = isAr ? 'مساء الخير،' : 'GOOD AFTERNOON,';
    } else {
      greetingLabel = isAr ? 'مساء الخير،' : 'GOOD EVENING,';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Greeting Row + 3D Hospital Graphic
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    greetingLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: isDark ? const Color(0xFF67E8F9) : const Color(0xFF7C93B4),
                    ),
                  ),
                  Text(
                    firstName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: isMobile ? 19 : 22,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : const Color(0xFF0B2848),
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    isAr ? 'رحلتك الصحية بنظرة واحدة.' : 'Your healthcare journey at a glance.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white70 : const Color(0xFF5A7B9A),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            // 3D Isometric Hospital Graphic
            SizedBox(
              width: isMobile ? 88 : 110,
              height: isMobile ? 54 : 70,
              child: Image.asset(
                isDark
                    ? 'assets/images/hospital_illustration_dark.png'
                    : 'assets/images/hospital_illustration_transparent.png',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// 2. Side-by-side metric cards.
///
/// The reference shows "1 appointment today" and "18 min estimated wait".
/// When the patient has no visit today, the first card honestly becomes the
/// upcoming-visits count instead of a misleading "0 today". When there is no
/// live queue, the second card shows the real time left until the next booking
/// instead of an unexplained em dash.
class PatientRefMetricsCards extends StatelessWidget {
  final int todayCount;
  final int upcomingCount;
  final DateTime? nextAppointment;
  final int estimatedWaitMinutes;
  final bool isAr;
  final bool isDark;

  const PatientRefMetricsCards({
    super.key,
    required this.todayCount,
    required this.upcomingCount,
    this.nextAppointment,
    required this.estimatedWaitMinutes,
    required this.isAr,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 600;
    final isVeryWide = width >= 1100;

    final showToday = todayCount > 0;
    final count = showToday ? todayCount : upcomingCount;
    final countValue = isAr
        ? '$count ${count == 1 ? 'موعد' : 'مواعيد'}'
        : '$count appointment${count == 1 ? '' : 's'}';
    final countSubtitle = showToday
        ? (isAr ? 'اليوم' : 'today')
        : (isAr ? 'قادمة' : 'upcoming');

    final hasWait = estimatedWaitMinutes > 0;
    final nextLabel = nextAppointment == null
        ? null
        : _compactRemaining(nextAppointment!, isAr);
    final waitValue = hasWait
        ? (isAr ? '$estimatedWaitMinutes دقيقة' : '$estimatedWaitMinutes min')
        : (nextLabel ?? '—');
    final waitSubtitle = hasWait
        ? (isAr ? 'وقت الانتظار' : 'estimated wait')
        : (nextLabel != null
              ? (isAr ? 'الموعد القادم' : 'next appointment')
              : (isAr ? 'وقت الانتظار' : 'estimated wait'));

    return Row(
      children: [
        // Metric 1: today's visits, or the upcoming-visits count when there
        // is nothing scheduled today.
        Expanded(
          child: _StatCard(
            icon: LucideIcons.calendar,
            iconBg: const Color(0xFFE0F7FA),
            iconColor: const Color(0xFF00B4D8),
            darkIconColor: const Color(0xFF67E8F9),
            value: countValue,
            subtitle: countSubtitle,
            onTap: () => context.push('/appointments'),
            isDark: isDark,
            isAr: isAr,
            isWide: isWide,
            isVeryWide: isVeryWide,
          ),
        ),
        const SizedBox(width: 8),
        // Metric 2: real live-queue wait, otherwise the real remaining time
        // until the next appointment.
        Expanded(
          child: _StatCard(
            icon: LucideIcons.clock,
            iconBg: const Color(0xFFE6FBF4),
            iconColor: const Color(0xFF0E9F6E),
            darkIconColor: const Color(0xFF6EE7B7),
            value: waitValue,
            subtitle: waitSubtitle,
            onTap: () => context.push('/journey'),
            isDark: isDark,
            isAr: isAr,
            isWide: isWide,
            isVeryWide: isVeryWide,
          ),
        ),
      ],
    );
  }
}

/// Compact, real remaining-time label used by the second metric card.
String _compactRemaining(DateTime start, bool isAr) {
  final diff = start.difference(DateTime.now());
  if (diff.isNegative) return isAr ? 'الآن' : 'Now';
  final minutes = diff.inMinutes;
  if (minutes < 1) return isAr ? 'أقل من دقيقة' : '<1 min';
  if (minutes < 60) return isAr ? '$minutes دقيقة' : '$minutes min';
  if (diff.inHours < 24) {
    final hours = diff.inHours;
    final mins = diff.inMinutes % 60;
    return isAr
        ? '$hours س${mins > 0 ? ' و$mins د' : ''}'
        : '${hours}h${mins > 0 ? ' ${mins}m' : ''}';
  }
  final days = diff.inDays;
  return isAr ? '$days يوم' : '$days days';
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final Color darkIconColor;
  final String value;
  final String subtitle;
  final VoidCallback onTap;
  final bool isDark;
  final bool isAr;
  final bool isWide;
  final bool isVeryWide;

  const _StatCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.darkIconColor,
    required this.value,
    required this.subtitle,
    required this.onTap,
    required this.isDark,
    required this.isAr,
    required this.isWide,
    required this.isVeryWide,
  });

  @override
  Widget build(BuildContext context) {
    final iconSize = isVeryWide ? 46.0 : isWide ? 42.0 : 32.0;
    final iconGlyph = isVeryWide ? 22.0 : isWide ? 20.0 : 16.0;
    final horizontalPadding = isVeryWide ? 18.0 : isWide ? 14.0 : 8.0;
    final verticalPadding = isVeryWide ? 12.0 : isWide ? 10.0 : 7.0;
    final valueSize = isVeryWide ? 18.0 : isWide ? 16.5 : 13.5;
    final subtitleSize = isVeryWide ? 12.5 : isWide ? 12.0 : 10.5;
    final gap = isVeryWide ? 14.0 : isWide ? 11.0 : 7.0;
    final chevronSize = isVeryWide ? 18.0 : isWide ? 16.0 : 14.0;
    final radius = isVeryWide ? 18.0 : isWide ? 16.0 : 14.0;
    final effectiveIconColor = isDark ? darkIconColor : iconColor;
    final effectiveIconBg = isDark
        ? iconColor.withValues(alpha: 0.16)
        : iconBg;

    final textBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: valueSize,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : const Color(0xFF0B2848),
            letterSpacing: -0.2,
          ),
        ),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: subtitleSize,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white60 : const Color(0xFF7C93B4),
          ),
        ),
      ],
    );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: verticalPadding,
        ),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF10223D) : Colors.white,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: isDark ? Colors.white12 : const Color(0xFFE2EBF5),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0B2848).withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          // On phones the icon sits at the start and the chevron at the end,
          // like the reference. On wider cards the content is grouped in the
          // middle so the chevron never looks like it is floating alone at the
          // far edge of a mostly empty pill.
          mainAxisAlignment: isWide
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          children: [
            Container(
              width: iconSize,
              height: iconSize,
              decoration: BoxDecoration(
                color: effectiveIconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: effectiveIconColor, size: iconGlyph),
            ),
            SizedBox(width: gap),
            if (isWide)
              Flexible(child: textBlock)
            else
              Expanded(child: textBlock),
            if (isWide) const SizedBox(width: 6),
            Icon(
              isAr ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
              size: chevronSize,
              color: isDark
                  ? const Color(0xFF67E8F9)
                  : const Color(0xFF00B4D8),
            ),
          ],
        ),
      ),
    );
  }
}

/// 3. Upcoming Appointments card matching 2 - Patient Home Dashboard.png.
///
/// The reference uses one calm white surface that owns the section title, the
/// swipeable ticket, its remaining-time pill and the pagination. Keeping those
/// pieces inside one card avoids the duplicated header/card/pager stack.
class PatientRefUpcomingAppointment extends StatefulWidget {
  final List<AppointmentModel> appointments;
  final ValueChanged<int>? onIndexChanged;
  final bool isAr;
  final bool isDark;
  final bool isMobile;

  const PatientRefUpcomingAppointment({
    super.key,
    required this.appointments,
    this.onIndexChanged,
    required this.isAr,
    required this.isDark,
    this.isMobile = false,
  });

  @override
  State<PatientRefUpcomingAppointment> createState() =>
      _PatientRefUpcomingAppointmentState();
}

class _PatientRefUpcomingAppointmentState
    extends State<PatientRefUpcomingAppointment> {
  late final PageController _pageController;
  Timer? _clockTimer;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    // The ticket countdown is real data; refresh it even when the backend
    // payload has not changed so "18 min" never becomes stale.
    _clockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant PatientRefUpcomingAppointment oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.appointments.isEmpty) {
      _currentIndex = 0;
      return;
    }
    final maxIndex = widget.appointments.length - 1;
    if (_currentIndex > maxIndex) {
      _currentIndex = maxIndex;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(_currentIndex);
      }
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isAr;
    final isDark = widget.isDark;
    final appts = widget.appointments;
    final total = appts.length;
    final borderColor = isDark ? Colors.white12 : const Color(0xFFE2EBF5);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(widget.isMobile ? 12 : 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF10223D) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B2848).withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The title lives inside the same surface as the ticket, exactly
          // like the reference. There is no second section header outside.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'المواعيد القادمة' : 'Upcoming appointments',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF0B2848),
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      total == 0
                          ? (isAr
                                ? 'احجز موعدك القادم بسهولة'
                                : 'Book your next visit in seconds')
                          : (isAr
                                ? '$total ${total == 1 ? 'موعد قادم' : 'مواعيد قادمة'}'
                                : '$total upcoming appointment${total == 1 ? '' : 's'}'),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF5A7B9A),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => context.push('/appointments'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF00B4D8),
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isAr ? 'عرض الكل' : 'View all',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      isAr ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
                      size: 13,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (total == 0)
            _UpcomingEmptyState(isAr: isAr, isDark: isDark)
          else
            SizedBox(
              height: widget.isMobile ? 136 : 142,
              child: PageView.builder(
                controller: _pageController,
                physics: const BouncingScrollPhysics(),
                itemCount: total,
                onPageChanged: (index) {
                  HapticFeedback.selectionClick();
                  setState(() => _currentIndex = index);
                  widget.onIndexChanged?.call(index);
                },
                itemBuilder: (context, index) {
                  final appt = appts[index];
                  return _UpcomingTicketCard(
                    appointment: appt,
                    isAr: isAr,
                    isDark: isDark,
                    index: index,
                    total: total,
                    onOpenPass: () =>
                        showCheckInPassSheet(context, appointment: appt),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _UpcomingEmptyState extends StatelessWidget {
  final bool isAr;
  final bool isDark;

  const _UpcomingEmptyState({required this.isAr, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D0D0D) : const Color(0xFFF8FBFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE2EBF5),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Color(0xFFE0F7FA),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              LucideIcons.calendarPlus,
              size: 21,
              color: Color(0xFF00B4D8),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            isAr ? 'لا توجد مواعيد قادمة' : 'No upcoming appointments',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : const Color(0xFF0B2848),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            isAr
                ? 'اختر طبيبك واحجز موعدك في ثوانٍ.'
                : 'Pick your doctor and book in seconds.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF5A7B9A),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => context.push('/book'),
            icon: const Icon(LucideIcons.plus, size: 15),
            label: Text(
              isAr ? 'حجز موعد' : 'Book appointment',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF00B4D8),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Exact 1:1 ticket matching the reference, including the per-ticket
/// remaining-time pill next to the date line and pagination inside the ticket.
class _UpcomingTicketCard extends StatelessWidget {
  final AppointmentModel appointment;
  final bool isAr;
  final bool isDark;
  final int index;
  final int total;
  final VoidCallback onOpenPass;

  const _UpcomingTicketCard({
    required this.appointment,
    required this.isAr,
    required this.isDark,
    required this.index,
    required this.total,
    required this.onOpenPass,
  });

  @override
  Widget build(BuildContext context) {
    final appt = appointment;
    final now = DateTime.now();
    final isToday = DateUtils.isSameDay(appt.dateTime, now);
    final isTomorrow = DateUtils.isSameDay(
      appt.dateTime,
      now.add(const Duration(days: 1)),
    );
    final timeStr = DateFormat(
      'h:mm a',
      isAr ? 'ar' : 'en',
    ).format(appt.dateTime);
    final dateStr = DateFormat(
      isAr ? 'd MMM' : 'd MMM',
      isAr ? 'ar' : 'en',
    ).format(appt.dateTime);
    final displayTime = isToday
        ? (isAr ? 'اليوم، $timeStr' : 'Today, $timeStr')
        : isTomorrow
        ? (isAr ? 'غدًا، $timeStr' : 'Tomorrow, $timeStr')
        : '$dateStr، $timeStr';

    final hospital = appt.getLocalizedHospitalName(isAr);
    final room = appt.getLocalizedClinicRoom(isAr);
    final location = room.contains(hospital)
        ? room
        : (hospital.isEmpty
              ? room
              : (room.isEmpty ? hospital : '$hospital • $room'));

    final status = appt.status.toLowerCase();
    final isConfirmed =
        status == 'confirmed' || status == 'booked' || status == 'scheduled';
    final remaining = _remainingTimeInfo(appt, isAr, isDark);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D0D0D) : const Color(0xFFF8FBFF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE2EBF5),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onOpenPass,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ClipOval(
                      child: Image.asset(
                        appt.doctorAvatarAsset,
                        width: 46,
                        height: 46,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          width: 46,
                          height: 46,
                          decoration: const BoxDecoration(
                            color: Color(0xFFE0F2FE),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            LucideIcons.stethoscope,
                            color: Color(0xFF0288D1),
                            size: 21,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            appt.getLocalizedDepartment(isAr),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            appt.getLocalizedDoctorName(isAr),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? const Color(0xFF93C5FD)
                                  : const Color(0xFF1E5AA8),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(
                                LucideIcons.calendar,
                                size: 10.5,
                                color: Color(0xFF00B4D8),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  displayTime,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: isDark
                                        ? Colors.white70
                                        : const Color(0xFF5A7B9A),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          // The remaining time is its own compact chip directly
                          // under the date, so it never squeezes/overflows the
                          // date line on narrow phones.
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: _RemainingTimePill(info: remaining),
                          ),
                          const SizedBox(height: 1.5),
                          Row(
                            children: [
                              const Icon(
                                LucideIcons.mapPin,
                                size: 10.5,
                                color: Color(0xFF00B4D8),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  location.isEmpty ? '—' : location,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                    color: isDark
                                        ? Colors.white60
                                        : const Color(0xFF7C93B4),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (isConfirmed)
                          _ConfirmedBadge(isAr: isAr)
                        else
                          const SizedBox(height: 16),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _QrThumb(appointment: appt, onTap: onOpenPass),
                            const SizedBox(width: 2),
                            Icon(
                              isAr
                                  ? LucideIcons.chevronLeft
                                  : LucideIcons.chevronRight,
                              size: 13,
                              color: const Color(0xFF00B4D8),
                            ),
                          ],
                        ),
                        Text(
                          isAr ? 'انقر للتكبير' : 'Tap to enlarge',
                          style: const TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF7C93B4),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (total > 1) ...[
                const SizedBox(height: 4),
                SizedBox(
                  height: 16,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(total.clamp(1, 5), (i) {
                          final active = i == index;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            width: active ? 14 : 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: active
                                  ? const Color(0xFF00B4D8)
                                  : (isDark
                                        ? Colors.white24
                                        : const Color(0xFFCBD5E1)),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          );
                        }),
                      ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text(
                          isAr
                              ? '${index + 1} من $total'
                              : '${index + 1} of $total',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF7C93B4),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RemainingTimeInfo {
  final String label;
  final Color background;
  final Color border;
  final Color foreground;
  final IconData icon;

  const _RemainingTimeInfo({
    required this.label,
    required this.background,
    required this.border,
    required this.foreground,
    required this.icon,
  });
}

_RemainingTimeInfo _remainingTimeInfo(
  AppointmentModel appt,
  bool isAr,
  bool isDark,
) {
  final now = DateTime.now();
  final start = appt.dateTime;
  final end = appt.effectiveEndTime;
  final status = appt.status.toLowerCase();

  if (status == 'cancelled' || status == 'completed' || status == 'no_show') {
    return _RemainingTimeInfo(
      label: isAr ? 'منتهي' : 'Ended',
      background: isDark ? const Color(0xFF141414) : const Color(0xFFF1F5F9),
      border: isDark ? Colors.white12 : const Color(0xFFCBD5E1),
      foreground: isDark ? Colors.white60 : const Color(0xFF64748B),
      icon: LucideIcons.checkCircle,
    );
  }

  // A checked-in patient stays in the live journey even if the scheduled end
  // time has passed. Never label that ticket as "missed".
  if (const {
    'arrived',
    'waiting',
    'serving',
    'in_consultation',
  }.contains(status)) {
    return _RemainingTimeInfo(
      label: isAr ? 'الآن' : 'Now',
      background: isDark ? const Color(0xFF0E3A2E) : const Color(0xFFE6F9F0),
      border: isDark ? const Color(0xFF166534) : const Color(0xFFA6F4C5),
      foreground: isDark ? const Color(0xFF6EE7B7) : const Color(0xFF0E9F6E),
      icon: LucideIcons.playCircle,
    );
  }

  if (!now.isBefore(end)) {
    return _RemainingTimeInfo(
      label: isAr ? 'فات الموعد' : 'Missed',
      background: isDark ? const Color(0xFF3B2A12) : const Color(0xFFFFF7E6),
      border: isDark ? const Color(0xFF92400E) : const Color(0xFFFDE68A),
      foreground: isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309),
      icon: LucideIcons.alertCircle,
    );
  }

  if (!now.isBefore(start)) {
    return _RemainingTimeInfo(
      label: isAr ? 'الآن' : 'Now',
      background: isDark ? const Color(0xFF0E3A2E) : const Color(0xFFE6F9F0),
      border: isDark ? const Color(0xFF166534) : const Color(0xFFA6F4C5),
      foreground: isDark ? const Color(0xFF6EE7B7) : const Color(0xFF0E9F6E),
      icon: LucideIcons.playCircle,
    );
  }

  final diff = start.difference(now);
  final minutes = diff.inMinutes;
  final String label;
  if (minutes < 1) {
    label = isAr ? 'بعد أقل من دقيقة' : 'In <1 min';
  } else if (minutes < 60) {
    label = isAr ? 'متبقي $minutes دقيقة' : 'In $minutes min';
  } else if (diff.inHours < 24) {
    final hours = diff.inHours;
    final mins = diff.inMinutes % 60;
    label = isAr
        ? 'متبقي $hours س${mins > 0 ? ' و$mins د' : ''}'
        : 'In ${hours}h${mins > 0 ? ' ${mins}m' : ''}';
  } else {
    label = isAr ? 'بعد ${diff.inDays} يوم' : 'In ${diff.inDays} days';
  }

  return _RemainingTimeInfo(
    label: label,
    background: isDark ? const Color(0xFF0E3A4A) : const Color(0xFFE0F7FA),
    border: isDark ? const Color(0xFF155E75) : const Color(0xFFB2EBF2),
    foreground: isDark ? const Color(0xFF67E8F9) : const Color(0xFF00838F),
    icon: LucideIcons.clock,
  );
}

class _RemainingTimePill extends StatelessWidget {
  final _RemainingTimeInfo info;

  const _RemainingTimePill({required this.info});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: info.background,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: info.border, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(info.icon, size: 9.5, color: info.foreground),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              info.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                color: info.foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmedBadge extends StatelessWidget {
  final bool isAr;

  const _ConfirmedBadge({required this.isAr});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F8F0),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: const Color(0xFFA6F4C5), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 11,
            height: 11,
            decoration: const BoxDecoration(
              color: Color(0xFF12B76A),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check, size: 7, color: Colors.white),
          ),
          const SizedBox(width: 3),
          Text(
            isAr ? 'مؤكد' : 'Confirmed',
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: Color(0xFF12B76A),
            ),
          ),
        ],
      ),
    );
  }
}

class _QrThumb extends StatelessWidget {
  final AppointmentModel appointment;
  final VoidCallback onTap;

  const _QrThumb({required this.appointment, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: const Color(0xFFCBD5E1), width: 0.7),
        ),
        child: BarcodeWidget(
          barcode: Barcode.qrCode(),
          data: 'PASS-${appointment.id}',
          drawText: false,
          width: 38,
          height: 38,
          color: const Color(0xFF0B2848),
        ),
      ),
    );
  }
}


/// 4. Live Queue Card matching 2 - Patient Home Dashboard.png.
///
/// Every number here comes from the real queue payload (`people_ahead`,
/// `estimated_wait_minutes`, `time_until_appointment_minutes`). Nothing is
/// derived from the appointment clock, so a reserved/past ticket can never
/// pretend that the patient is currently being served.
class PatientRefLiveQueueCard extends StatelessWidget {
  final PatientQueueStatus? queue;
  final AppointmentModel? appointment;
  final bool isAr;
  final bool isDark;

  const PatientRefLiveQueueCard({
    super.key,
    required this.queue,
    this.appointment,
    required this.isAr,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final appt = appointment;
    final q = queue;
    final now = DateTime.now();

    if (appt == null && q == null) {
      return _LiveQueueShell(
        isAr: isAr,
        isDark: isDark,
        title: isAr ? 'قائمة الانتظار اللحظية' : 'Live queue',
        subtitle: isAr
            ? 'لا توجد قائمة انتظار نشطة اليوم. عند تأكيد الحضور ستظهر بيانات دورك هنا.'
            : 'No active queue today. Your turn details will appear upon check-in.',
        icon: LucideIcons.users,
        iconColor: const Color(0xFF5A7B9A),
        iconBackground: const Color(0xFF5A7B9A).withValues(alpha: 0.12),
        onTap: null,
      );
    }

    final apptStatus = appt?.status.toLowerCase() ?? '';
    final queueStatus = (q?.status ?? '').toUpperCase();
    final isCheckedIn =
        const {
          'arrived',
          'waiting',
          'serving',
          'in_consultation',
        }.contains(apptStatus) ||
        queueStatus == 'WAITING' ||
        queueStatus == 'CALLED' ||
        queueStatus == 'IN_SERVICE';

    final isFuture =
        q?.isFutureAppointment == true ||
        (q?.timeUntilAppointmentMinutes ?? 0) > 0 ||
        (appt != null && appt.dateTime.isAfter(now));

    final isReserved =
        !isCheckedIn &&
        (q?.isReserved == true ||
            queueStatus == 'RESERVED' ||
            queueStatus == 'BOOKED');

    final isMissed =
        !isCheckedIn &&
        !isFuture &&
        ((appt?.hasEnded ?? false) ||
            (isReserved && appt == null && (q?.timeUntilAppointmentMinutes ?? 0) <= 0));

    final int? ahead = q?.peopleAhead;
    final int? waitMinutes = q?.estimatedWaitMinutes;
    final int? untilMinutes = q?.timeUntilAppointmentMinutes;

    final String statusLabel;
    final String subtitle;
    final String waitText;
    final String locationText;
    final Color accent;
    final Color badgeBackground;
    final Color badgeBorder;
    final IconData badgeIcon;

    if (isCheckedIn) {
      statusLabel = isAr ? 'تم الحضور' : 'Checked in';
      subtitle = ahead == null
          ? (isAr ? 'دورك مؤكد' : 'Your turn is confirmed')
          : (ahead <= 0
                ? (isAr ? 'أنت التالي' : "You're next")
                : (isAr
                      ? '$ahead ${ahead == 1 ? 'مريض' : 'مرضى'} أمامك'
                      : '$ahead patient${ahead == 1 ? '' : 's'} ahead'));
      if (queueStatus == 'CALLED' || queueStatus == 'IN_SERVICE') {
        waitText = isAr ? 'الدور الآن' : 'Your turn now';
      } else if (waitMinutes != null && waitMinutes > 0) {
        waitText = _formatQueueMinutes(waitMinutes, isAr);
      } else if (waitMinutes == 0) {
        waitText = isAr ? 'قريبًا' : 'Soon';
      } else {
        waitText = '—';
      }
      final clinic = (q?.departmentName.trim().isNotEmpty ?? false)
          ? q!.departmentName.trim()
          : (appt?.getLocalizedClinicRoom(isAr).trim() ?? '');
      locationText = clinic.isEmpty
          ? (isAr ? 'تم تسجيل الحضور' : 'Checked in')
          : (isAr
                ? 'تم تسجيل الدخول في $clinic'
                : 'Checked in at $clinic');
      accent = const Color(0xFF12B76A);
      badgeBackground = const Color(0xFFE8F8F0);
      badgeBorder = const Color(0xFFA6F4C5);
      badgeIcon = Icons.check;
    } else if (isReserved && isFuture) {
      statusLabel = isAr ? 'دورك محجوز' : 'Reserved';
      subtitle = isAr ? 'دورك محجوز' : 'Your seat is reserved';
      waitText = untilMinutes != null && untilMinutes > 0
          ? (isAr
                ? 'بعد ${_formatQueueMinutes(untilMinutes, isAr)}'
                : 'In ${_formatQueueMinutes(untilMinutes, isAr)}')
          : (isAr ? 'لم يبدأ بعد' : 'Not started yet');
      locationText = isAr
          ? 'أكّد حضورك بمسح QR في الاستقبال'
          : 'Scan your QR pass at reception';
      accent = const Color(0xFF00B4D8);
      badgeBackground = const Color(0xFFE0F7FA);
      badgeBorder = const Color(0xFFB2EBF2);
      badgeIcon = LucideIcons.clock;
    } else if (isMissed) {
      statusLabel = isAr ? 'لم يتم الحضور' : 'Not checked in';
      subtitle = isAr ? 'انتهى الموعد' : 'Appointment ended';
      waitText = isAr ? 'انتهى الموعد' : 'Appointment ended';
      locationText = isAr
          ? 'تواصل مع الاستقبال لإعادة الحجز'
          : 'Contact reception to rebook';
      accent = const Color(0xFFB45309);
      badgeBackground = const Color(0xFFFFF7E6);
      badgeBorder = const Color(0xFFFDE68A);
      badgeIcon = LucideIcons.alertCircle;
    } else {
      // Booked but not checked in yet (or a queue row without an appointment).
      statusLabel = isAr ? 'بانتظار الحضور' : 'Check-in pending';
      subtitle = isAr ? 'الموعد القادم' : 'Upcoming appointment';
      waitText = isAr ? 'أكّد حضورك' : 'Check in';
      locationText = isAr
          ? 'امسح QR عند الوصول'
          : 'Scan your QR pass on arrival';
      accent = const Color(0xFF00B4D8);
      badgeBackground = isDark
          ? const Color(0xFF141414)
          : const Color(0xFFF1F5F9);
      badgeBorder = isDark ? Colors.white12 : const Color(0xFFCBD5E1);
      badgeIcon = LucideIcons.clock;
    }

    return InkWell(
      onTap: () => context.push('/journey'),
      borderRadius: BorderRadius.circular(15),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF10223D) : Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: isDark ? Colors.white12 : const Color(0xFFE2EBF5),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(
                0xFF0B2848,
              ).withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE0F7FA),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.users,
                    color: Color(0xFF00B4D8),
                    size: 15,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr ? 'الدور المباشر' : 'Live queue',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF0B2848),
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF5A7B9A),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2.5,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBackground,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: badgeBorder, width: 0.8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: accent,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          badgeIcon,
                          size: 6.5,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        statusLabel,
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  isAr ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
                  size: 13,
                  color: const Color(0xFF00B4D8),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  waitText,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: isMissed
                        ? (isDark
                              ? const Color(0xFFFCD34D)
                              : const Color(0xFFB45309))
                        : (isDark
                              ? Colors.white
                              : const Color(0xFF00509D)),
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isAr ? 'تم التحديث الآن' : 'Updated just now',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF7C93B4),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2.5),
            Row(
              children: [
                const Icon(
                  LucideIcons.mapPin,
                  size: 10.5,
                  color: Color(0xFF7C93B4),
                ),
                const SizedBox(width: 3.5),
                Expanded(
                  child: Text(
                    locationText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF5A7B9A),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _formatQueueMinutes(int minutes, bool isAr) {
  if (minutes < 60) {
    return isAr ? '$minutes دقيقة' : '$minutes min';
  }
  final hours = minutes ~/ 60;
  final remainder = minutes % 60;
  return isAr
      ? '$hours س${remainder > 0 ? ' و$remainder د' : ''}'
      : '${hours}h${remainder > 0 ? ' ${remainder}m' : ''}';
}

class _LiveQueueShell extends StatelessWidget {
  final bool isAr;
  final bool isDark;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final VoidCallback? onTap;

  const _LiveQueueShell({
    required this.isAr,
    required this.isDark,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF10223D) : Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: isDark ? Colors.white12 : const Color(0xFFE2EBF5),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(
                0xFF0B2848,
              ).withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? Colors.white
                          : const Color(0xFF0B2848),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF5A7B9A),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 5. Your Journey Today Horizontal Stepper matching 2 - Patient Home Dashboard.png.
///
/// The stepper is driven by the selected appointment + real queue status. It
/// never invents a "checked in at 10:12 AM" time: the arrival time is read from
/// the queue payload and falls back to the real state label.
class PatientRefJourneyTodayCard extends StatelessWidget {
  final PatientQueueStatus? queue;
  final AppointmentModel? appointment;
  final bool isAr;
  final bool isDark;

  const PatientRefJourneyTodayCard({
    super.key,
    this.queue,
    this.appointment,
    required this.isAr,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final appt = appointment;
    final q = queue;
    final now = DateTime.now();
    final apptStatus = appt?.status.toLowerCase() ?? '';
    final queueStatus = (q?.status ?? '').toUpperCase();

    final isCheckedIn =
        const {
          'arrived',
          'waiting',
          'serving',
          'in_consultation',
        }.contains(apptStatus) ||
        queueStatus == 'WAITING' ||
        queueStatus == 'CALLED' ||
        queueStatus == 'IN_SERVICE';

    final isFuture =
        q?.isFutureAppointment == true ||
        (q?.timeUntilAppointmentMinutes ?? 0) > 0 ||
        (appt != null && appt.dateTime.isAfter(now));

    final isMissed =
        !isCheckedIn &&
        !isFuture &&
        ((appt?.hasEnded ?? false) ||
            (q != null &&
                q.isReserved &&
                appt == null &&
                (q.timeUntilAppointmentMinutes ?? 0) <= 0));

    final isCalled = queueStatus == 'CALLED';
    final isInService = queueStatus == 'IN_SERVICE';
    final isCompleted = queueStatus == 'COMPLETED';

    // The reference card is a "today" journey. When the selected ticket is a
    // future booking, label it honestly instead of claiming it happens today.
    final isToday =
        appt != null && DateUtils.isSameDay(appt.dateTime, DateTime.now());
    final journeyTitle = isToday
        ? (isAr ? 'رحلتك اليوم' : 'Your journey today')
        : (isAr ? 'رحلتك القادمة' : 'Your upcoming journey');

    final arrival = q?.arrivalTime;
    final arrivalText = arrival != null
        ? DateFormat('h:mm a', isAr ? 'ar' : 'en').format(arrival)
        : (isAr ? 'تم الحضور' : 'Checked in');

    final step1Status = _StepStatus.completed;
    final step2Status = (isCalled || isInService || isCompleted)
        ? _StepStatus.completed
        : _StepStatus.pending;
    final step3Status = isCompleted
        ? _StepStatus.completed
        : ((isCalled || isInService)
              ? _StepStatus.active
              : _StepStatus.pending);
    final step4Status = isCompleted
        ? _StepStatus.completed
        : _StepStatus.pending;

    final connector1 = step2Status == _StepStatus.completed;
    final connector2 = step3Status != _StepStatus.pending;
    final connector3 = step4Status == _StepStatus.completed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                journeyTitle,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : const Color(0xFF0B2848),
                ),
              ),
            ),
            InkWell(
              onTap: () => context.push('/journey'),
              borderRadius: BorderRadius.circular(99),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isAr ? 'عرض الرحلة' : 'View journey',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF00B4D8),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      isAr
                          ? LucideIcons.chevronLeft
                          : LucideIcons.chevronRight,
                      size: 13,
                      color: const Color(0xFF00B4D8),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        if (isMissed)
          _JourneyMessageCard(
            isAr: isAr,
            isDark: isDark,
            icon: LucideIcons.calendarX,
            iconColor: const Color(0xFFB45309),
            iconBackground: const Color(0xFFFFF7E6),
            title: isAr ? 'انتهى موعد اليوم' : "Today's visit ended",
            subtitle: isAr
                ? 'لم يتم تسجيل الحضور. يمكنك حجز موعد جديد.'
                : 'You did not check in. You can book a new appointment.',
          )
        else if (appt == null && !isCheckedIn)
          _JourneyMessageCard(
            isAr: isAr,
            isDark: isDark,
            icon: LucideIcons.calendar,
            iconColor: const Color(0xFF00B4D8),
            iconBackground: const Color(0xFFE0F7FA),
            title: isAr ? 'لا توجد رحلة اليوم' : 'No journey today',
            subtitle: isAr
                ? 'احجز موعدًا لتبدأ رحلتك.'
                : 'Book an appointment to start your journey.',
          )
        else
          InkWell(
            onTap: () => context.push('/journey'),
            borderRadius: BorderRadius.circular(15),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF10223D) : Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: isDark ? Colors.white12 : const Color(0xFFE2EBF5),
                  width: 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(
                      0xFF0B2848,
                    ).withValues(alpha: isDark ? 0.25 : 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _StepItem(
                      stepNumber: 1,
                      status: step1Status,
                      title: isCheckedIn
                          ? (isAr ? 'تم الحضور' : 'Checked in')
                          : (isAr ? 'تأكيد الحجز' : 'Confirmed'),
                      time: isCheckedIn
                          ? arrivalText
                          : (isAr ? 'مؤكد' : 'Confirmed'),
                      isDark: isDark,
                    ),
                  ),
                  _StepConnector(isCompleted: connector1, isDark: isDark),
                  Expanded(
                    child: _StepItem(
                      stepNumber: 2,
                      status: step2Status,
                      title: isCheckedIn
                          ? (isAr ? 'في الانتظار' : 'Waiting')
                          : (isAr ? 'تسجيل الحضور' : 'Check-in'),
                      time: '',
                      isDark: isDark,
                    ),
                  ),
                  _StepConnector(isCompleted: connector2, isDark: isDark),
                  Expanded(
                    child: _StepItem(
                      stepNumber: 3,
                      status: step3Status,
                      title: isAr ? 'مع الطبيب' : 'With doctor',
                      time: '',
                      isDark: isDark,
                    ),
                  ),
                  _StepConnector(isCompleted: connector3, isDark: isDark),
                  Expanded(
                    child: _StepItem(
                      stepNumber: 4,
                      status: step4Status,
                      title: isAr ? 'اكتمال الزيارة' : 'Visit complete',
                      time: '',
                      isDark: isDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _JourneyMessageCard extends StatelessWidget {
  final bool isAr;
  final bool isDark;
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String subtitle;

  const _JourneyMessageCard({
    required this.isAr,
    required this.isDark,
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF10223D) : Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE2EBF5),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(
              0xFF0B2848,
            ).withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBackground,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 19, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : const Color(0xFF0B2848),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF5A7B9A),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: () => context.push('/book'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFF00B4D8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              isAr ? 'حجز موعد' : 'Book',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _StepStatus { completed, active, pending }

class _StepItem extends StatelessWidget {
  final int stepNumber;
  final _StepStatus status;
  final String title;
  final String time;
  final bool isDark;

  const _StepItem({
    required this.stepNumber,
    required this.status,
    required this.title,
    required this.time,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    Widget indicator;
    switch (status) {
      case _StepStatus.completed:
        indicator = Container(
          width: 22,
          height: 22,
          decoration: const BoxDecoration(
            color: Color(0xFF00B4D8),
            shape: BoxShape.circle,
          ),
          child: const Icon(LucideIcons.check, color: Colors.white, size: 13),
        );
        break;
      case _StepStatus.active:
        indicator = Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: const Color(0xFFE0F7FA),
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF00B4D8), width: 1.5),
          ),
          child: const Icon(
            LucideIcons.clock,
            color: Color(0xFF00B4D8),
            size: 11,
          ),
        );
        break;
      case _StepStatus.pending:
        indicator = Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF141414) : const Color(0xFFF1F5F9),
            shape: BoxShape.circle,
          ),
          child: Icon(
            stepNumber == 3 ? LucideIcons.user : LucideIcons.flag,
            color: isDark ? Colors.white38 : const Color(0xFF94A3B8),
            size: 11,
          ),
        );
        break;
    }

    final isCompleted = status == _StepStatus.completed;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        indicator,
        const SizedBox(height: 4),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 9,
            fontWeight: isCompleted ? FontWeight.w800 : FontWeight.w600,
            color: isCompleted
                ? const Color(0xFF00B4D8)
                : (isDark ? Colors.white60 : const Color(0xFF5A7B9A)),
          ),
        ),
        if (time.isNotEmpty) ...[
          const SizedBox(height: 1),
          Text(
            time,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.w500,
              color: isDark ? Colors.white38 : const Color(0xFF7C93B4),
            ),
          ),
        ],
      ],
    );
  }
}

class _StepConnector extends StatelessWidget {
  final bool isCompleted;
  final bool isDark;

  const _StepConnector({required this.isCompleted, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SizedBox(
        width: 12,
        child: Divider(
          height: 2,
          thickness: 1.5,
          color: isCompleted
              ? const Color(0xFF00B4D8)
              : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
        ),
      ),
    );
  }
}

/// 6. Quick Action Tiles: Book appointment, My appointments, Online Consultation
class PatientRefQuickActions extends StatelessWidget {
  final bool isAr;
  final bool isDark;

  const PatientRefQuickActions({
    super.key,
    required this.isAr,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // 1. Book appointment (Soft cyan card)
        Expanded(
          child: _ActionTile(
            icon: LucideIcons.calendarPlus,
            iconBg: const Color(0xFFE0F7FA),
            iconColor: const Color(0xFF00B4D8),
            cardBg: isDark ? const Color(0xFF0D0D0D) : const Color(0xFFE0F7FA),
            borderColor: isDark
                ? const Color(0xFF00B4D8).withValues(alpha: 0.3)
                : const Color(0xFFB2EBF2),
            label: isAr ? 'حجز موعد' : 'Book\nappointment',
            onTap: () => context.push('/book'),
            isDark: isDark,
            isAr: isAr,
          ),
        ),
        const SizedBox(width: 8),

        // 2. My appointments (White card)
        Expanded(
          child: _ActionTile(
            icon: LucideIcons.users,
            iconBg: const Color(0xFFE0F7FA),
            iconColor: const Color(0xFF00B4D8),
            cardBg: isDark ? const Color(0xFF10223D) : Colors.white,
            borderColor: isDark ? Colors.white12 : const Color(0xFFE2EBF5),
            label: isAr ? 'مواعيدي' : 'My\nappointments',
            onTap: () => context.push('/appointments'),
            isDark: isDark,
            isAr: isAr,
          ),
        ),
        const SizedBox(width: 8),

        // 3. Online Consultation (White card)
        Expanded(
          child: _ActionTile(
            icon: LucideIcons.messagesSquare,
            iconBg: const Color(0xFFE0F7FA),
            iconColor: const Color(0xFF00B4D8),
            cardBg: isDark ? const Color(0xFF10223D) : Colors.white,
            borderColor: isDark ? Colors.white12 : const Color(0xFFE2EBF5),
            label: isAr ? 'استشارة أونلاين' : 'Online\nConsultation',
            onTap: () => context.push('/consultations'),
            isDark: isDark,
            isAr: isAr,
          ),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final Color cardBg;
  final Color borderColor;
  final String label;
  final VoidCallback onTap;
  final bool isDark;
  final bool isAr;

  const _ActionTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.cardBg,
    required this.borderColor,
    required this.label,
    required this.onTap,
    required this.isDark,
    required this.isAr,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        height: 62,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: borderColor, width: 1.0),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0B2848).withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(icon, color: iconColor, size: 13),
                ),
                Icon(
                  isAr ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
                  size: 12,
                  color: const Color(0xFF00B4D8),
                ),
              ],
            ),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: isDark ? Colors.white : const Color(0xFF0B2848),
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
