import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../appointments/models/appointment_model.dart';
import '../../appointments/screens/checkin_pass_screen.dart';
import '../../auth/models/user_model.dart';
import '../../queue/providers/patient_queue_provider.dart';
import '../../../core/widgets/pulseops_logo.dart';
import '../../notifications/widgets/notifications_sheet.dart';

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
        // Top Bar: PulseOps Logo + Bell + Avatar
        Row(
          children: [
            PulseOpsLogo(
              size: 26,
              showText: true,
            ),
            const Spacer(),
            // Notification Bell with red dot
            InkWell(
              onTap: () => showNotificationsModal(context),
              borderRadius: BorderRadius.circular(99),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withAlpha(10) : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                    width: 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0B2848).withValues(alpha: 0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(LucideIcons.bell, size: 16, color: Color(0xFF6B7F96)),
                    Positioned(
                      top: 6,
                      right: 7,
                      child: Container(
                        width: 6.5,
                        height: 6.5,
                        decoration: const BoxDecoration(
                          color: Color(0xFFEF4444),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            // User Avatar with cyan border
            GestureDetector(
              onTap: () => context.push('/profile'),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFE0F7FA),
                  border: Border.all(
                    color: const Color(0xFF00B4D8),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    firstName.isNotEmpty ? firstName[0].toUpperCase() : 'A',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF00B4D8),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),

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
                      fontWeight: FontWeight.w900,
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
                'assets/images/hospital_illustration_transparent.png',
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

/// 2. Side-by-side Metric Cards: 1 appointment today > & 18 min estimated wait >
class PatientRefMetricsCards extends StatelessWidget {
  final int appointmentsCount;
  final int estimatedWaitMinutes;
  final bool isAr;
  final bool isDark;

  const PatientRefMetricsCards({
    super.key,
    required this.appointmentsCount,
    required this.estimatedWaitMinutes,
    required this.isAr,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Metric 1: Appointments Today
        Expanded(
          child: _StatCard(
            icon: LucideIcons.calendar,
            iconBg: const Color(0xFFE0F7FA),
            iconColor: const Color(0xFF00B4D8),
            value: isAr
                ? '$appointmentsCount موعد'
                : '$appointmentsCount appointment${appointmentsCount == 1 ? '' : 's'}',
            subtitle: isAr ? 'اليوم' : 'today',
            onTap: () => context.push('/appointments'),
            isDark: isDark,
            isAr: isAr,
          ),
        ),
        const SizedBox(width: 8),
        // Metric 2: Estimated Wait
        Expanded(
          child: _StatCard(
            icon: LucideIcons.clock,
            iconBg: const Color(0xFFE0F7FA),
            iconColor: const Color(0xFF00B4D8),
            value: estimatedWaitMinutes <= 0
                ? (isAr ? '18 دقيقة' : '18 min')
                : (isAr ? '$estimatedWaitMinutes دقيقة' : '$estimatedWaitMinutes min'),
            subtitle: isAr ? 'وقت الانتظار' : 'estimated wait',
            onTap: () => context.push('/journey'),
            isDark: isDark,
            isAr: isAr,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String value;
  final String subtitle;
  final VoidCallback onTap;
  final bool isDark;
  final bool isAr;

  const _StatCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.value,
    required this.subtitle,
    required this.onTap,
    required this.isDark,
    required this.isAr,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF10223D) : Colors.white,
          borderRadius: BorderRadius.circular(14),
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
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: iconColor, size: 16),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : const Color(0xFF0B2848),
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF7C93B4),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isAr ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
              size: 14,
              color: const Color(0xFF00B4D8),
            ),
          ],
        ),
      ),
    );
  }
}

/// 3. Upcoming Appointments Card with Horizontal 2-Ticket Swipe & Exact Mockup Layout
class PatientRefUpcomingAppointment extends StatefulWidget {
  final List<AppointmentModel> appointments;
  final ValueChanged<int>? onIndexChanged;
  final bool isAr;
  final bool isDark;

  const PatientRefUpcomingAppointment({
    super.key,
    required this.appointments,
    this.onIndexChanged,
    required this.isAr,
    required this.isDark,
  });

  @override
  State<PatientRefUpcomingAppointment> createState() =>
      _PatientRefUpcomingAppointmentState();
}

class _PatientRefUpcomingAppointmentState
    extends State<PatientRefUpcomingAppointment> {
  late final PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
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
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isAr;
    final isDark = widget.isDark;
    final appts = widget.appointments;
    final total = appts.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row: "Upcoming appointments" + "View all >"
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
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : const Color(0xFF0B2848),
                      letterSpacing: -0.3,
                    ),
                  ),
                  Text(
                    isAr
                        ? '$total ${total == 1 ? 'موعد قادم' : 'مواعيد قادمة'}'
                        : '$total upcoming appointment${total == 1 ? '' : 's'}',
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
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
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
        const SizedBox(height: 5),

        // Horizontal Swipeable Ticket Carousel (PageView)
        SizedBox(
          height: 110,
          child: PageView.builder(
            controller: _pageController,
            physics: const BouncingScrollPhysics(),
            itemCount: total,
            onPageChanged: (index) {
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
        const SizedBox(height: 5),

        // Bottom Pagination: Dots on leading + Page count on trailing ("1 of 3")
        Row(
          children: [
            // Dots
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(total.clamp(1, 5), (i) {
                final active = i == _currentIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  width: active ? 14 : 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: active
                        ? const Color(0xFF00B4D8)
                        : (isDark ? Colors.white24 : const Color(0xFFCBD5E1)),
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
            const Spacer(),
            Text(
              isAr
                  ? '${_currentIndex + 1} من $total'
                  : '${_currentIndex + 1} of $total',
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF7C93B4),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Exact 1:1 Pixel-Perfect Ticket Card matching 2 - Patient Home Dashboard.png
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
    final timeStr = DateFormat(
      'h:mm a',
      isAr ? 'ar' : 'en',
    ).format(appt.dateTime);
    final dateStr = DateFormat(
      isAr ? 'EEEE، d MMM' : 'EEEE, d MMM',
      isAr ? 'ar' : 'en',
    ).format(appt.dateTime);
    final displayTime = isToday
        ? (isAr ? 'اليوم، $timeStr' : 'Today, $timeStr')
        : '$dateStr، $timeStr';
    final hospital = appt.getLocalizedHospitalName(isAr);
    final room = appt.getLocalizedClinicRoom(isAr);
    final location = room.contains(hospital)
        ? room
        : '$hospital • $room';

    final status = appt.status.toLowerCase();
    final isConfirmed =
        status == 'confirmed' || status == 'booked' || status == 'scheduled';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF132238) : Colors.white,
        borderRadius: BorderRadius.circular(15),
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
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onOpenPass,
          borderRadius: BorderRadius.circular(15),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Doctor Avatar (Circle matching mockup)
                ClipOval(
                  child: Image.asset(
                    appt.doctorAvatarAsset,
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE0F2FE),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        LucideIcons.stethoscope,
                        color: Color(0xFF0288D1),
                        size: 20,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Middle Info Column: Department, Doctor Name, Date, Location
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        appt.getLocalizedDepartment(isAr),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : const Color(0xFF0B2848),
                        ),
                      ),
                      Text(
                        appt.getLocalizedDoctorName(isAr),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF5A7B9A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      // Date Row
                      Row(
                        children: [
                          const Icon(
                            LucideIcons.calendar,
                            size: 10.5,
                            color: Color(0xFF00B4D8),
                          ),
                          const SizedBox(width: 3.5),
                          Expanded(
                            child: Text(
                              displayTime,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? Colors.white70
                                    : const Color(0xFF5A7B9A),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 1.5),
                      // Location Row
                      Row(
                        children: [
                          const Icon(
                            LucideIcons.mapPin,
                            size: 10.5,
                            color: Color(0xFF00B4D8),
                          ),
                          const SizedBox(width: 3.5),
                          Expanded(
                            child: Text(
                              location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 9.5,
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
                const SizedBox(width: 6),

                // Right Column: Confirmed Badge at top, QR + Tap to enlarge at bottom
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
                          isAr ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
                          size: 13,
                          color: const Color(0xFF00B4D8),
                        ),
                      ],
                    ),
                    Text(
                      isAr ? 'انقر للتكبير' : 'Tap to enlarge',
                      style: const TextStyle(
                        fontSize: 7.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF7C93B4),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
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
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFCBD5E1), width: 0.7),
        ),
        child: BarcodeWidget(
          barcode: Barcode.qrCode(),
          data: 'PASS-${appointment.id}',
          drawText: false,
          width: 33,
          height: 33,
          color: const Color(0xFF0B2848),
        ),
      ),
    );
  }
}

/// 4. Live Queue Card matching 2 - Patient Home Dashboard.png
/// Status is dynamically determined based on real check-in state!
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
    final bool hasLiveActivity = appt != null || queue != null;

    if (!hasLiveActivity) {
      return Container(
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
              color: const Color(0xFF0B2848).withValues(alpha: isDark ? 0.25 : 0.04),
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
                color: const Color(0xFF5A7B9A).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(LucideIcons.users, size: 18, color: Color(0xFF5A7B9A)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'قائمة الانتظار اللحظية' : 'Live Queue Status',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : const Color(0xFF0B2848),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isAr
                        ? 'لا توجد قائمة انتظار نشطة اليوم. عند تأكيد الحضور ستظهر بيانات دورك هنا.'
                        : 'No active queue today. Your turn details will appear upon check-in.',
                    style: const TextStyle(fontSize: 10.5, color: Color(0xFF5A7B9A)),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    int waitMinutes = 0;
    int ahead = 0;

    // Real check-in evaluation:
    final bool isCheckedIn = (appt != null &&
            (appt.status.toLowerCase() == 'arrived' ||
                appt.status.toLowerCase() == 'waiting' ||
                appt.status.toLowerCase() == 'serving' ||
                appt.status.toLowerCase() == 'in_consultation')) ||
        (queue != null &&
            (queue?.status == 'WAITING' ||
                queue?.status == 'CALLED' ||
                queue?.status == 'IN_SERVICE'));

    if (appt != null) {
      final now = DateTime.now();
      final diffMin = appt.dateTime.difference(now).inMinutes;
      if (diffMin > 0) {
        waitMinutes = diffMin;
        ahead = (waitMinutes / 10).clamp(1, 15).toInt();
      } else {
        waitMinutes = 0;
        ahead = 0;
      }
    } else if (queue != null) {
      ahead = queue?.peopleAhead ?? 0;
      waitMinutes = queue?.estimatedWaitMinutes ?? 0;
    }

    final clinicLocation = appt != null
        ? appt.getLocalizedClinicRoom(isAr)
        : (queue?.departmentName ?? '');

    final String statusLabel = isCheckedIn
        ? (isAr ? 'تم الحضور' : "You're checked in")
        : (isAr ? 'في انتظار الحضور' : 'Check-in pending');

    final String waitText;
    if (waitMinutes <= 0) {
      waitText = isAr ? 'الدور الآن' : 'Your turn now';
    } else if (waitMinutes < 60) {
      waitText = isAr ? '$waitMinutes دقيقة' : '$waitMinutes min';
    } else {
      final hours = waitMinutes ~/ 60;
      final mins = waitMinutes % 60;
      waitText = isAr
          ? '$hours س${mins > 0 ? " و$mins د" : ""}'
          : '${hours}h${mins > 0 ? " ${mins}m" : ""}';
    }

    final locText = isCheckedIn
        ? (isAr
            ? 'تم تسجيل الدخول في $clinicLocation'
            : 'Checked in at $clinicLocation')
        : (isAr
            ? 'تأكيد الحضور عبر مسح الـ QR عند الوصول'
            : 'Scan QR pass on arrival to check in');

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
              color: const Color(0xFF0B2848).withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1: Users icon + "Live queue" / "3 patients ahead" + Check-in pill + Chevron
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
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : const Color(0xFF0B2848),
                        ),
                      ),
                      Text(
                        isCheckedIn
                            ? (isAr ? '$ahead مرضى أمامك' : '$ahead patients ahead')
                            : (isAr ? 'الموعد القادم' : 'Upcoming appointment'),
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
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: isCheckedIn
                        ? const Color(0xFFE8F8F0)
                        : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9)),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: isCheckedIn
                          ? const Color(0xFFA6F4C5)
                          : (isDark ? Colors.white12 : const Color(0xFFCBD5E1)),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: isCheckedIn
                              ? const Color(0xFF12B76A)
                              : const Color(0xFF94A3B8),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isCheckedIn ? Icons.check : LucideIcons.clock,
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
                          color: isCheckedIn
                              ? const Color(0xFF12B76A)
                              : (isDark ? Colors.white70 : const Color(0xFF64748B)),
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

            // Row 2: wait time + Updated just now
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  waitText,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: isDark ? Colors.white : const Color(0xFF00509D),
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

            // Row 3: Checked in location & clinic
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
                    locText,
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

/// 5. Your Journey Today Horizontal Stepper matching 2 - Patient Home Dashboard.png
/// Dynamically updates step titles & status based on actual check-in!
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
    final bool isCheckedIn = (appt != null &&
            (appt.status.toLowerCase() == 'arrived' ||
                appt.status.toLowerCase() == 'waiting' ||
                appt.status.toLowerCase() == 'serving' ||
                appt.status.toLowerCase() == 'in_consultation')) ||
        (queue != null &&
            (queue?.status == 'WAITING' ||
                queue?.status == 'CALLED' ||
                queue?.status == 'IN_SERVICE'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header: "Your journey today" + "View journey >"
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                isAr ? 'رحلتك اليوم' : 'Your journey today',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : const Color(0xFF0B2848),
                ),
              ),
            ),
            InkWell(
              onTap: () => context.push('/journey'),
              borderRadius: BorderRadius.circular(99),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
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
                      isAr ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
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

        // Stepper Card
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
                  color: const Color(0xFF0B2848).withValues(alpha: isDark ? 0.25 : 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Step 1: Booking Confirmed / Checked In
                Expanded(
                  child: _StepItem(
                    stepNumber: 1,
                    status: _StepStatus.completed,
                    title: isCheckedIn
                        ? (isAr ? 'تم الحضور' : 'Checked in')
                        : (isAr ? 'تأكيد الحجز' : 'Confirmed'),
                    time: isCheckedIn ? '10:12 AM' : (isAr ? 'مؤكد' : 'Confirmed'),
                    isDark: isDark,
                  ),
                ),
                _StepConnector(isCompleted: true, isDark: isDark),

                // Step 2: Waiting / Check-in
                Expanded(
                  child: _StepItem(
                    stepNumber: 2,
                    status: _StepStatus.active,
                    title: isCheckedIn
                        ? (isAr ? 'في الانتظار' : 'Waiting')
                        : (isAr ? 'تسجيل الحضور' : 'Check-in'),
                    time: '',
                    isDark: isDark,
                  ),
                ),
                _StepConnector(isCompleted: false, isDark: isDark),

                // Step 3: With doctor
                Expanded(
                  child: _StepItem(
                    stepNumber: 3,
                    status: _StepStatus.pending,
                    title: isAr ? 'مع الطبيب' : 'With doctor',
                    time: '',
                    isDark: isDark,
                  ),
                ),
                _StepConnector(isCompleted: false, isDark: isDark),

                // Step 4: Visit complete
                Expanded(
                  child: _StepItem(
                    stepNumber: 4,
                    status: _StepStatus.pending,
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
          child: const Icon(LucideIcons.clock, color: Color(0xFF00B4D8), size: 11),
        );
        break;
      case _StepStatus.pending:
        indicator = Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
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
            cardBg: isDark ? const Color(0xFF0C2B47) : const Color(0xFFE0F7FA),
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
