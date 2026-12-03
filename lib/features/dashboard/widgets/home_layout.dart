import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/pulse_doctor_avatar.dart';
import '../../../core/widgets/pulse_surface.dart';
import '../../appointments/models/appointment_model.dart';
import '../../appointments/screens/checkin_pass_screen.dart';
import '../../auth/models/user_model.dart';
import 'patient_ref_dashboard_widgets.dart';

const _ink = Color(0xFF0B2848);
Color _text(bool dark) => dark ? Colors.white : _ink;
Color _muted(bool dark) => dark ? Colors.white60 : const Color(0xFF5A7B9A);

/// Large-title greeting with the (blue) hospital illustration on the side.
class HomeGreeting extends StatelessWidget {
  const HomeGreeting({
    super.key,
    required this.user,
    required this.isAr,
    required this.isDark,
  });
  final UserModel? user;
  final bool isAr;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final name = (user?.name ?? '').trim();
    final first = name.isEmpty ? (isAr ? 'أحمد' : 'Ahmed') : name.split(' ').first;
    final h = DateTime.now().hour;
    final hello = h < 12
        ? (isAr ? 'صباح الخير' : 'Good morning')
        : (isAr ? 'مساء الخير' : (h < 17 ? 'Good afternoon' : 'Good evening'));
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                hello,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: _muted(isDark),
                ),
              ),
              Text(
                first,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 32,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                  color: _text(isDark),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isAr ? 'رحلتك الصحية بنظرة واحدة.' : 'Your healthcare journey at a glance.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: _muted(isDark)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 96,
          height: 60,
          child: Image.asset(
            isDark
                ? 'assets/images/hospital_illustration_dark.png'
                : 'assets/images/hospital_illustration_transparent.png',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

String _whenLabel(AppointmentModel a, bool isAr) {
  final now = DateTime.now();
  final lang = isAr ? 'ar' : 'en';
  final time = DateFormat('h:mm a', lang).format(a.dateTime);
  if (DateUtils.isSameDay(a.dateTime, now)) return isAr ? 'اليوم، $time' : 'Today, $time';
  if (DateUtils.isSameDay(a.dateTime, now.add(const Duration(days: 1)))) {
    return isAr ? 'غدًا، $time' : 'Tomorrow, $time';
  }
  return '${DateFormat('EEE d MMM', lang).format(a.dateTime)}، $time';
}

String _placeLabel(AppointmentModel a, bool isAr) {
  final hospital = a.getLocalizedHospitalName(isAr);
  final room = a.getLocalizedClinicRoom(isAr);
  if (room.contains(hospital)) return room;
  if (hospital.isEmpty) return room;
  return room.isEmpty ? hospital : '$hospital • $room';
}

/// The next appointment as one hero card (swipe for the others). Opens the
/// check-in pass. With no appointments it becomes a "book your visit" card.
class HomeHero extends StatefulWidget {
  const HomeHero({
    super.key,
    required this.appointments,
    required this.isAr,
    required this.isDark,
    this.onIndexChanged,
  });
  final List<AppointmentModel> appointments;
  final bool isAr;
  final bool isDark;
  final ValueChanged<int>? onIndexChanged;

  @override
  State<HomeHero> createState() => _HomeHeroState();
}

class _HomeHeroState extends State<HomeHero> {
  final _page = PageController();
  Timer? _clock;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isAr;
    final dark = widget.isDark;
    final appts = widget.appointments;
    final total = appts.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                isAr ? 'موعدك القادم' : 'Next appointment',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _text(dark)),
              ),
            ),
            TextButton(
              onPressed: () => context.push('/appointments'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                isAr ? 'عرض الكل' : 'View all',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (total == 0)
          _EmptyHero(isAr: isAr, isDark: dark)
        else ...[
          SizedBox(
            height: 216,
            child: PageView.builder(
              controller: _page,
              itemCount: total,
              onPageChanged: (i) {
                HapticFeedback.selectionClick();
                setState(() => _index = i);
                widget.onIndexChanged?.call(i);
              },
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: _HeroCard(
                  appt: appts[i],
                  isAr: isAr,
                  isDark: dark,
                  position: total > 1 ? '${i + 1}/$total' : null,
                ),
              ),
            ),
          ),
          if (total > 1) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < total.clamp(1, 5); i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    width: i == _index ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _index
                          ? AppColors.primary
                          : (dark ? Colors.white24 : const Color(0xFFCBD5E1)),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.appt, required this.isAr, required this.isDark, this.position});
  final AppointmentModel appt;
  final bool isAr;
  final bool isDark;
  final String? position;

  @override
  Widget build(BuildContext context) {
    final remaining = remainingTimeInfo(appt, isAr, isDark);
    final place = _placeLabel(appt, isAr);
    void open() => showCheckInPassSheet(context, appointment: appt);
    const white = Colors.white;
    final soft = white.withValues(alpha: 0.78);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: open,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? const [Color(0xFF0A6FE0), Color(0xFF0A3A8F)]
                  : const [Color(0xFF3AA0FF), Color(0xFF0A6FE8)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0A84FF).withValues(alpha: isDark ? 0.25 : 0.35),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(remaining.icon, size: 12, color: white),
                        const SizedBox(width: 5),
                        Text(
                          remaining.label,
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: white),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (position != null)
                    Text(position!, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: soft)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  PulseDoctorAvatar(name: appt.getLocalizedDoctorName(isAr), size: 50, isDark: false),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appt.getLocalizedSpecialty(isAr),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: white),
                        ),
                        Text(
                          appt.getLocalizedDoctorName(isAr),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: soft),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _line(LucideIcons.calendar, _whenLabel(appt, isAr), white, 13.5, FontWeight.w700),
              const SizedBox(height: 4),
              _line(LucideIcons.mapPin, place.isEmpty ? '—' : place, soft, 12, FontWeight.w500),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: FilledButton.icon(
                        onPressed: open,
                        icon: const Icon(LucideIcons.qrCode, size: 16),
                        label: Text(isAr ? 'بطاقة الدخول' : 'Check-in pass'),
                        style: FilledButton.styleFrom(
                          backgroundColor: white,
                          foregroundColor: const Color(0xFF0A6FE8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  QrThumb(appointment: appt, onTap: open),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(IconData icon, String text, Color color, double size, FontWeight w) => Row(
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: size, fontWeight: w, color: color),
            ),
          ),
        ],
      );
}

class _EmptyHero extends StatelessWidget {
  const _EmptyHero({required this.isAr, required this.isDark});
  final bool isAr;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return PulseSurface(
      radius: 24,
      highlight: true,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const PulseIconTile(icon: LucideIcons.calendarPlus, size: 52, iconSize: 25, circle: true),
          const SizedBox(height: 12),
          Text(
            isAr ? 'احجز زيارتك القادمة' : 'Book your next visit',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _text(isDark)),
          ),
          const SizedBox(height: 4),
          Text(
            isAr ? 'اختر طبيبك واحجز موعدك في ثوانٍ.' : 'Pick your doctor and book in seconds.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: _muted(isDark)),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => context.push('/book'),
            icon: const Icon(LucideIcons.plus, size: 16),
            label: Text(isAr ? 'حجز موعد' : 'Book appointment'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      ),
    );
  }
}

/// One slim card: visits count on one side, live wait (or time to the next
/// visit) on the other. Same numbers and tap targets as the old two cards.
class HomeStatusStrip extends StatelessWidget {
  const HomeStatusStrip({
    super.key,
    required this.todayCount,
    required this.upcomingCount,
    required this.nextAppointment,
    required this.estimatedWaitMinutes,
    required this.isAr,
    required this.isDark,
  });
  final int todayCount;
  final int upcomingCount;
  final DateTime? nextAppointment;
  final int estimatedWaitMinutes;
  final bool isAr;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final showToday = todayCount > 0;
    final count = showToday ? todayCount : upcomingCount;
    final countValue = isAr ? '$count ${count == 1 ? 'موعد' : 'مواعيد'}' : '$count appointment${count == 1 ? '' : 's'}';
    final countSub = showToday ? (isAr ? 'اليوم' : 'today') : (isAr ? 'قادمة' : 'upcoming');
    final hasWait = estimatedWaitMinutes > 0;
    final next = nextAppointment == null ? null : compactRemaining(nextAppointment!, isAr);
    final waitValue = hasWait
        ? (isAr ? '$estimatedWaitMinutes دقيقة' : '$estimatedWaitMinutes min')
        : (next ?? (isAr ? 'لا يوجد' : '—'));
    final waitSub = hasWait
        ? (isAr ? 'وقت الانتظار' : 'estimated wait')
        : (next != null ? (isAr ? 'الموعد القادم' : 'next appointment') : (isAr ? 'وقت الانتظار' : 'estimated wait'));
    return PulseSurface(
      radius: 18,
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _cell(context, LucideIcons.calendar, AppColors.primary, countValue, countSub, '/appointments'),
            ),
            VerticalDivider(width: 1, thickness: 1, color: isDark ? Colors.white12 : const Color(0xFFE2EBF5)),
            Expanded(
              child: _cell(context, LucideIcons.clock, const Color(0xFF12B76A), waitValue, waitSub, '/journey'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cell(BuildContext c, IconData icon, Color color, String value, String sub, String route) => InkWell(
        onTap: () => c.push(route),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              PulseIconTile(icon: icon, size: 36, iconSize: 17, color: color, circle: true),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _text(isDark))),
                    Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: _muted(isDark))),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class HomeSectionTitle extends StatelessWidget {
  const HomeSectionTitle(this.text, {super.key, required this.isDark});
  final String text;
  final bool isDark;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 2),
        child: Text(text, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _text(isDark))),
      );
}
