import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/pulse_doctor_avatar.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../appointments/models/appointment_model.dart';
import '../../appointments/providers/appointments_provider.dart';
import '../../appointments/screens/checkin_pass_screen.dart';
import '../../queue/providers/patient_queue_provider.dart';
import '../models/engagement_models.dart';
import '../providers/engagement_providers.dart';
import '../widgets/cancel_refund_choice_sheet.dart';
import '../widgets/rating_sheet.dart';

class JourneyScreen extends ConsumerStatefulWidget {
  const JourneyScreen({super.key});

  @override
  ConsumerState<JourneyScreen> createState() => _JourneyScreenState();
}

class _JourneyScreenState extends ConsumerState<JourneyScreen> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary;
    final muted = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;
    final state = ref.watch(appointmentsProvider);
    final appointments = [...state.appointments]
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));

    if (appointments.isEmpty && state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    String? selected = _selectedId;
    if (selected == null ||
        !appointments.any((appointment) => appointment.id == selected)) {
      final upcoming = appointments.where((item) => item.isUpcoming);
      selected = upcoming.isNotEmpty
          ? upcoming.first.id
          : (appointments.isNotEmpty ? appointments.first.id : null);
      _selectedId = selected;
    }
    final appointment = appointments
        .where((item) => item.id == selected)
        .cast<AppointmentModel?>()
        .firstWhere((item) => true, orElse: () => null);

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(appointmentsProvider.notifier).fetchAppointmentsFromBackend();
        if (selected != null) ref.invalidate(journeyProvider(selected));
      },
      child: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: MediaQuery.of(context).size.width < 720 ? 16 : 28,
          vertical: 20,
        ),
        children: [
          _header(isAr, text, muted),
          const SizedBox(height: 16),
          if (appointments.isEmpty)
            _emptyState(isAr, text, muted)
          else ...[
            _appointmentPicker(
              appointments,
              selected,
              isAr,
              isDark,
              text,
              muted,
            ),
            const SizedBox(height: 18),
            if (appointment != null)
              _JourneyBody(
                appointment: appointment,
                isAr: isAr,
                isDark: isDark,
              ),
          ],
        ],
      ),
    );
  }

  Widget _header(bool isAr, Color text, Color muted) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isAr ? 'رحلتي' : 'My journey',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            color: text,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          isAr
              ? 'رعايتك الصحية، خطوة بخطوة.'
              : 'Your care, step by step.',
          style: TextStyle(fontSize: 13, color: muted, height: 1.4),
        ),
      ],
    );
  }

  Widget _emptyState(bool isAr, Color text, Color muted) {
    return PulseLiquidGlass(
      level: GlassLevel.subtle,
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          const Icon(LucideIcons.map, size: 42, color: AppColors.pulseTeal),
          const SizedBox(height: 12),
          Text(
            isAr ? 'لا توجد زيارة بعد' : 'No visit yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: text,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isAr
                ? 'احجز موعدك الأول لتظهر رحلتك هنا خطوة بخطوة.'
                : 'Book your first appointment to see your journey here.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => context.go('/doctors'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.teal,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(LucideIcons.calendarPlus, size: 16),
            label: Text(isAr ? 'احجز موعد' : 'Book appointment'),
          ),
        ],
      ),
    );
  }

  Widget _appointmentPicker(
    List<AppointmentModel> appointments,
    String? selected,
    bool isAr,
    bool isDark,
    Color text,
    Color muted,
  ) {
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: appointments.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = appointments[index];
          final active = item.id == selected;
          final color = _statusColor(item.status);
          return InkWell(
            onTap: () => setState(() => _selectedId = item.id),
            borderRadius: BorderRadius.circular(16),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 210,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: active
                    ? AppColors.navy
                    : (isDark ? Colors.white.withOpacity(0.04) : Colors.white),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: active
                      ? AppColors.navy
                      : (isDark
                            ? Colors.white.withOpacity(0.08)
                            : const Color(0xFFE2EBF2)),
                ),
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: AppColors.navy.withOpacity(0.18),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.doctorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: active ? Colors.white : text,
                          ),
                        ),
                      ),
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${DateFormat('d MMM', isAr ? 'ar' : 'en').format(item.dateTime)} • ${DateFormat('hh:mm a', isAr ? 'ar' : 'en').format(item.dateTime)}',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: active ? Colors.white70 : muted,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    _localizedStatus(item.status, isAr),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: active ? AppColors.cyanLight : color,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _JourneyBody extends ConsumerWidget {
  final AppointmentModel appointment;
  final bool isAr;
  final bool isDark;

  const _JourneyBody({
    required this.appointment,
    required this.isAr,
    required this.isDark,
  });

  String _formatDate(DateTime dt, bool isAr) {
    final now = DateTime.now();
    final isToday = DateUtils.isSameDay(dt, now);
    final isTomorrow =
        DateUtils.isSameDay(dt, now.add(const Duration(days: 1)));
    final timeStr = DateFormat('h:mm a', isAr ? 'ar' : 'en').format(dt);

    if (isToday) {
      return isAr ? 'اليوم، $timeStr' : 'Today, $timeStr';
    } else if (isTomorrow) {
      return isAr ? 'غداً، $timeStr' : 'Tomorrow, $timeStr';
    } else {
      final dateStr = DateFormat('EEE d MMM', isAr ? 'ar' : 'en').format(dt);
      return '$dateStr • $timeStr';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = isDark ? Colors.white : const Color(0xFF0B2848);
    final muted = isDark ? Colors.white60 : const Color(0xFF5A7B9A);
    final journey = ref.watch(journeyProvider(appointment.id));
    final queueAsync = ref.watch(patientQueueProvider);
    final queue = queueAsync.valueOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Active Appointment Summary Hero Card (matching patient_6 mockup)
        _buildHeroCard(context, ref, text, muted),
        const SizedBox(height: 16),

        // 2. Live Queue Status Strip (matching patient_6 mockup)
        _buildLiveQueueStatusStrip(context, queue, text, muted),
        const SizedBox(height: 16),

        // 3. Vertical Timeline Stepper (matching patient_6 mockup)
        _buildVerticalTimelineStepper(queue, text, muted),
        const SizedBox(height: 16),

        // 4. Quick Action Buttons
        _buildActionButtons(context, ref, isAr),

        // 5. Raw Milestones Timeline (if backend returned any)
        journey.maybeWhen(
          data: (data) => data.events.isEmpty
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: _timeline(data, text, muted),
                ),
          orElse: () => const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildHeroCard(
    BuildContext context,
    WidgetRef ref,
    Color text,
    Color muted,
  ) {
    final formattedTime = _formatDate(appointment.dateTime, isAr);
    final ticketId = (appointment.ticketNumber != null &&
            appointment.ticketNumber!.isNotEmpty)
        ? appointment.ticketNumber!
        : 'A-1024';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 12,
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
              // Doctor clinical badge avatar
              PulseDoctorAvatar(
                name: appointment.getLocalizedDoctorName(isAr),
                size: 52,
                isDark: isDark,
              ),
              const SizedBox(width: 14),

              // Department + Doctor + Time
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formattedTime,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0096C7),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      appointment.getLocalizedDepartment(isAr),
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      appointment.getLocalizedDoctorName(isAr),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),

              // ID Badge A-1024
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFBAE6FD),
                  ),
                ),
                child: Text(
                  ticketId,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0369A1),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Clinic Location
          Row(
            children: [
              const Icon(
                LucideIcons.mapPin,
                size: 15,
                color: Color(0xFF00B4D8),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  appointment.getLocalizedClinicRoom(isAr).isNotEmpty
                      ? appointment.getLocalizedClinicRoom(isAr)
                      : (isAr
                          ? 'المستشفى الرئيسي – عيادة ${appointment.getLocalizedDepartment(isAr)}'
                          : 'Main Hospital – ${appointment.getLocalizedDepartment(isAr)} Clinic'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: isDark ? Colors.white70 : const Color(0xFF475569),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLiveQueueStatusStrip(
    BuildContext context,
    PatientQueueStatus? queue,
    Color text,
    Color muted,
  ) {
    final ahead = queue?.peopleAhead ?? 3;
    final waitMin = queue?.estimatedWaitMinutes ?? 18;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          // 1. You're checked in
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF86EFAC)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  LucideIcons.check,
                  size: 14,
                  color: Color(0xFF15803D),
                ),
                const SizedBox(width: 6),
                Text(
                  isAr ? "تم تسجيل وصولك" : "You're checked in",
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF15803D),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // 2. 3 patients ahead
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color:
                  isDark ? const Color(0xFF0D0D0D) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  LucideIcons.users,
                  size: 14,
                  color: isDark ? Colors.white70 : const Color(0xFF475569),
                ),
                const SizedBox(width: 6),
                Text(
                  isAr ? "$ahead مرضى قبلك" : "$ahead patients ahead",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: text,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // 3. 18 min estimated wait
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFE0F2FE),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFBAE6FD)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  LucideIcons.clock,
                  size: 14,
                  color: Color(0xFF0284C7),
                ),
                const SizedBox(width: 6),
                Text(
                  isAr
                      ? "$waitMin دقيقة انتظار متوقع"
                      : "$waitMin min estimated wait",
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0369A1),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // 4. Updated just now
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color:
                  isDark ? const Color(0xFF0D0D0D) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: Color(0xFF10B981),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  isAr ? "محدّث الآن" : "Updated just now",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalTimelineStepper(
    PatientQueueStatus? queue,
    Color text,
    Color muted,
  ) {
    final lower = appointment.status.toLowerCase();
    final isCheckedIn = (queue != null && queue.isActive) ||
        const {
          'arrived',
          'waiting',
          'called',
          'in_consultation',
          'in_progress',
          'serving',
          'completed',
        }.contains(lower);
    final isInConsult = const {
      'in_consultation',
      'in_progress',
      'serving',
    }.contains(lower);
    final isCompleted = lower == 'completed';

    final steps = [
      (
        icon: LucideIcons.calendarCheck2,
        title: isAr ? 'تأكيد الموعد' : 'Appointment confirmed',
        time: isAr ? '9:10 ص • عبر التطبيق' : '9:10 AM • Via mobile app',
        done: true,
        active: false,
      ),
      (
        icon: LucideIcons.logIn,
        title: isAr ? 'تسجيل الوصول بالبوابة' : 'Checked in at main gate',
        time: isAr ? '10:12 ص • ماسح البوابة 2' : '10:12 AM • Gate 2 scanner',
        done: isCheckedIn || isCompleted,
        active: false,
      ),
      (
        icon: LucideIcons.heartPulse,
        title: isAr ? 'العلامات الحيوية والفرز' : 'Triage & Vitals',
        time: isAr
            ? '10:18 ص • الضغط 120/80، النبض 72'
            : '10:18 AM • BP 120/80, Pulse 72 bpm',
        done: isCheckedIn || isCompleted,
        active: false,
      ),
      (
        icon: LucideIcons.armchair,
        title: isAr ? 'صالة الانتظار' : 'Waiting Area Lounge',
        time: isAr
            ? 'صالة القلب • رقم النداء A-1024'
            : 'Cardiology Lounge • Calling number A-1024',
        done: isInConsult || isCompleted,
        active: !isInConsult && !isCompleted,
      ),
      (
        icon: LucideIcons.stethoscope,
        title: isAr ? 'الكشف الطبي' : 'Doctor Consultation',
        time: isAr
            ? '${appointment.getLocalizedDoctorName(isAr)} • غرفة 304'
            : '${appointment.getLocalizedDoctorName(isAr)} • Room 304',
        done: isCompleted,
        active: isInConsult,
      ),
      (
        icon: LucideIcons.pill,
        title: isAr ? 'الصيدلية والمتابعة' : 'Pharmacy & Follow-up',
        time: isAr
            ? 'صيدلية الدور الأرضي والوصفة الطبية'
            : 'Ground floor pharmacy & prescription',
        done: isCompleted,
        active: false,
      ),
    ];

    final estCompletion = appointment.dateTime.add(
      Duration(minutes: (queue?.estimatedWaitMinutes ?? 18) + 25),
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isAr ? 'خطوات الزيارة الحية' : 'Live Care Journey',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: text,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isAr ? 'مباشر' : 'LIVE',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0284C7),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Vertical timeline list
          for (int i = 0; i < steps.length; i++) ...[
            _buildTimelineStepRow(
              step: steps[i],
              isLast: i == steps.length - 1,
              text: text,
              muted: muted,
            ),
          ],
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 14),

          // Estimated completion banner
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: Color(0xFFE0F2FE),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.clock,
                  size: 18,
                  color: Color(0xFF0284C7),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          isAr
                              ? 'الوقت المتوقع للانتهاء: '
                              : 'Estimated completion: ',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                        Text(
                          DateFormat(
                            'h:mm a',
                            isAr ? 'ar' : 'en',
                          ).format(estCompletion),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: text,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isAr
                          ? 'بناءً على وقت الانتظار الحالي وتدفق العيادة.'
                          : 'Based on current wait time and clinic flow.',
                      style: TextStyle(fontSize: 11, color: muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineStepRow({
    required ({
      IconData icon,
      String title,
      String time,
      bool done,
      bool active,
    }) step,
    required bool isLast,
    required Color text,
    required Color muted,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Node icon & connecting line
          Column(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: step.done
                      ? const Color(0xFFDCFCE7)
                      : (step.active
                          ? const Color(0xFF00B4D8)
                          : (isDark
                              ? Colors.white10
                              : const Color(0xFFF1F5F9))),
                  border: Border.all(
                    color: step.done
                        ? const Color(0xFF86EFAC)
                        : (step.active
                            ? const Color(0xFF00B4D8)
                            : const Color(0xFFCBD5E1)),
                    width: step.active ? 2 : 1,
                  ),
                  boxShadow: step.active
                      ? [
                          BoxShadow(
                            color:
                                const Color(0xFF00B4D8).withOpacity(0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Center(
                  child: Icon(
                    step.done ? LucideIcons.check : step.icon,
                    size: 17,
                    color: step.done
                        ? const Color(0xFF15803D)
                        : (step.active
                            ? Colors.white
                            : const Color(0xFF94A3B8)),
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: step.done
                        ? const Color(0xFF10B981)
                        : (step.active
                            ? const Color(0xFF00B4D8)
                            : const Color(0xFFE2E8F0)),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),

          // Content
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          step.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: text,
                          ),
                        ),
                      ),
                      if (step.active)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F2FE),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            isAr ? 'جاري الآن' : 'Active',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0284C7),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    step.time,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: muted,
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

  Widget _buildActionButtons(BuildContext context, WidgetRef ref, bool isAr) {
    return Column(
      children: [
        Row(
          children: [
            // Check-in Pass Button
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(
                    color: Color(0xFF00B4D8),
                    width: 1.5,
                  ),
                  foregroundColor: const Color(0xFF00B4D8),
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => showCheckInPassSheet(
                  context,
                  appointment: appointment,
                ),
                icon: const Icon(LucideIcons.qrCode, size: 16),
                label: Text(
                  isAr ? 'تذكرة الحضور' : 'Check-in Pass',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),

            // Ask AI Assistant Button
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00B4D8),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => context.push('/ai-assistant'),
                icon: const Icon(LucideIcons.sparkles, size: 16),
                label: Text(
                  isAr ? 'اسأل المساعد' : 'Ask AI',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (appointment.canRefund ||
            appointment.canChat ||
            appointment.canRate) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (appointment.canChat)
                _actionChip(
                  icon: LucideIcons.messageSquare,
                  label: isAr ? 'استشارة مدفوعة' : 'Paid consultation',
                  onTap: () => _startConsultation(context, ref),
                ),
              if (appointment.canRate)
                _actionChip(
                  icon: LucideIcons.star,
                  label: isAr ? 'قيّم الزيارة' : 'Rate visit',
                  onTap: () => _rate(context, ref),
                ),
              if (appointment.canRefund)
                _actionChip(
                  icon: LucideIcons.rotateCcw,
                  label: isAr ? 'استرداد وإلغاء' : 'Refund & cancel',
                  danger: true,
                  onTap: () => _refund(context, ref),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _actionChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    final color = danger ? AppColors.error : AppColors.navy;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: color.withOpacity(0.22)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _timeline(JourneyData data, Color text, Color muted) {
    final events = data.events;
    return PulseLiquidGlass(
      level: GlassLevel.subtle,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                isAr ? 'محطات الزيارة' : 'Visit milestones',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: text,
                ),
              ),
              const Spacer(),
              Text(
                '${events.length}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (events.isEmpty)
            Text(
              isAr ? 'ستظهر المحطات عند بدء الزيارة.' : 'Milestones appear when the visit starts.',
              style: TextStyle(fontSize: 12, color: muted),
            )
          else
            ...List.generate(events.length, (index) {
              final event = events[index];
              final last = index == events.length - 1;
              final style = _eventStyle(event.eventType);
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: style.color.withOpacity(0.14),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: style.color.withOpacity(0.3),
                            ),
                          ),
                          child: Icon(style.icon, size: 15, color: style.color),
                        ),
                        if (!last)
                          Expanded(
                            child: Container(
                              width: 2,
                              margin: const EdgeInsets.symmetric(vertical: 3),
                              color: style.color.withOpacity(0.18),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: last ? 0 : 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _eventLabel(event.eventType, isAr),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: text,
                              ),
                            ),
                            if ((event.location ?? '').isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Row(
                                  children: [
                                    Icon(
                                      LucideIcons.mapPin,
                                      size: 11,
                                      color: muted,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      event.location!,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if ((event.note ?? '').isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  event.note!,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: muted,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            if (event.createdAt != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  DateFormat(
                                    'd MMM • hh:mm a',
                                    isAr ? 'ar' : 'en',
                                  ).format(event.createdAt!),
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    color: muted.withOpacity(0.75),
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
            }),
        ],
      ),
    );
  }

  Future<void> _startConsultation(BuildContext context, WidgetRef ref) async {
    final hasDiscount = appointment.paymentDiscountPercent >= 50;
    final payableFee = hasDiscount ? 100.0 : 200.0;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF0C182C) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(LucideIcons.messageSquare, color: AppColors.teal),
            const SizedBox(width: 8),
            Text(isAr ? 'بدء استشارة أونلاين' : 'Start Consultation'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAr
                  ? 'هل تود بدء استشارة طبية مباشرة مع ${appointment.doctorName}؟'
                  : 'Start an online consultation session with ${appointment.doctorName}?',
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
                    isAr ? 'قيمة الاستشارة:' : 'Fee:',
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
            child: Text(isAr ? 'بدء الاستشارة' : 'Start Now'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      final session = await ref
          .read(engagementApiProvider)
          .startConsultation(
            doctorId: appointment.doctorId!,
            appointmentId: appointment.id,
          );
      ref.invalidate(consultationsProvider);
      if (!context.mounted) return;
      context.push('/consultations/${session.id}');
    } on EngagementException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _rate(BuildContext context, WidgetRef ref) async {
    final rated = await showRatingSheet(
      context,
      ref,
      appointmentId: appointment.id,
      doctorId: appointment.doctorId,
      doctorName: appointment.doctorName,
    );
    if (rated && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isAr ? 'شكرًا لتقييمك.' : 'Thanks for your rating.')),
      );
    }
  }

  Future<void> _refund(BuildContext context, WidgetRef ref) async {
    final paidAmount = appointment.isPaid
        ? (appointment.paymentAmount ?? appointment.fee)
        : (appointment.fee > 0 ? appointment.fee : 150.0);
    final decision = await showCancelRefundChoiceSheet(
      context,
      isAr: isAr,
      doctorName: appointment.getLocalizedDoctorName(isAr),
      paidAmount: paidAmount,
      isPaid: true,
      departmentName: appointment.getLocalizedDepartment(isAr),
    );
    if (decision == null || !decision.confirmed || !context.mounted) return;
    try {
      final result = await ref
          .read(engagementApiProvider)
          .refundAppointment(appointment.id, refundTo: decision.refundTo);
      ref.invalidate(journeyProvider(appointment.id));
      ref.invalidate(walletProvider);
      await ref.read(appointmentsProvider.notifier).fetchAppointmentsFromBackend();
      if (!context.mounted) return;
      final amount = result['refunded'];
      final dest =
          result['refund_to']?.toString().toUpperCase() ?? decision.refundTo;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.emerald,
          content: Text(
            dest == 'BANK'
                ? (isAr
                      ? 'تم الإلغاء وإرسال طلب استرداد $amount ج.م إلى الحساب البنكي عبر Paymob (يستغرق 3–14 يوم عمل حسب البنك).'
                      : 'Cancelled & $amount EGP refund submitted to your Bank Account via Paymob (3–14 business days).')
                : (isAr
                      ? 'تم الإلغاء وإضافة $amount ج.م لحظياً إلى محفظة التطبيق!'
                      : 'Cancelled & $amount EGP refunded instantly to your In-App Wallet!'),
          ),
        ),
      );
    } on EngagementException catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }
}

class _EventStyle {
  final IconData icon;
  final Color color;

  const _EventStyle(this.icon, this.color);
}

_EventStyle _eventStyle(String type) {
  switch (type) {
    case 'BOOKED':
      return const _EventStyle(LucideIcons.calendarPlus, AppColors.pulseBlue);
    case 'CONFIRMED':
      return const _EventStyle(LucideIcons.checkCircle2, AppColors.emerald);
    case 'CHECK_IN':
    case 'QUEUE_ARRIVAL':
      return const _EventStyle(LucideIcons.qrCode, AppColors.aqua);
    case 'QUEUE':
      return const _EventStyle(LucideIcons.users, AppColors.amber);
    case 'VITALS':
    case 'VITALS_RECORDED':
      return const _EventStyle(LucideIcons.heartPulse, AppColors.pulseTeal);
    case 'CONSULTATION_START':
      return const _EventStyle(LucideIcons.stethoscope, AppColors.navy);
    case 'CONSULTATION_END':
      return const _EventStyle(LucideIcons.checkCheck, AppColors.emerald);
    case 'TRANSFER':
      return const _EventStyle(LucideIcons.arrowRightLeft, AppColors.purple);
    case 'LEFT_CLINIC':
      return const _EventStyle(LucideIcons.logOut, AppColors.textLightSecondary);
    case 'CANCELLED':
    case 'NO_SHOW':
      return const _EventStyle(LucideIcons.xCircle, AppColors.error);
    case 'ONLINE_CONSULTATION':
      return const _EventStyle(LucideIcons.messageSquare, AppColors.aqua);
    default:
      return const _EventStyle(LucideIcons.activity, AppColors.pulseBlue);
  }
}

String _eventLabel(String type, bool isAr) {
  switch (type) {
    case 'BOOKED':
      return isAr ? 'تم حجز الموعد' : 'Appointment booked';
    case 'CONFIRMED':
      return isAr ? 'تم تأكيد الموعد' : 'Appointment confirmed';
    case 'CHECK_IN':
      return isAr ? 'تم تسجيل الحضور' : 'Checked in';
    case 'QUEUE':
      return isAr ? 'دخلت الطابور' : 'Joined the queue';
    case 'QUEUE_ARRIVAL':
      return isAr ? 'تذكرة الدور صدرت' : 'Queue ticket issued';
    case 'VITALS':
    case 'VITALS_RECORDED':
      return isAr ? 'تم تسجيل العلامات الحيوية' : 'Vitals recorded';
    case 'CONSULTATION_START':
      return isAr ? 'بدأت الاستشارة' : 'Consultation started';
    case 'CONSULTATION_END':
      return isAr ? 'انتهت الاستشارة' : 'Consultation completed';
    case 'TRANSFER':
      return isAr ? 'تم النقل إلى قسم آخر' : 'Transferred to another department';
    case 'LEFT_CLINIC':
      return isAr ? 'غادرت العيادة' : 'Left the clinic';
    case 'CANCELLED':
      return isAr ? 'تم إلغاء الموعد' : 'Appointment cancelled';
    case 'NO_SHOW':
      return isAr ? 'لم يتم الحضور' : 'No show';
    case 'ONLINE_CONSULTATION':
      return isAr ? 'استشارة أونلاين' : 'Online consultation';
    case 'RESCHEDULED':
      return isAr ? 'تمت إعادة الجدولة' : 'Rescheduled';
    default:
      return isAr ? 'تحديث الزيارة' : 'Visit update';
  }
}

String _localizedStatus(String status, bool isAr) {
  final lower = status.toLowerCase();
  if (!isAr) {
    return lower.isEmpty ? 'Scheduled' : lower[0].toUpperCase() + lower.substring(1);
  }
  switch (lower) {
    case 'booked':
      return 'محجوز';
    case 'confirmed':
      return 'مؤكد';
    case 'arrived':
      return 'تم الوصول';
    case 'waiting':
      return 'في الانتظار';
    case 'in_consultation':
      return 'جارٍ الكشف';
    case 'completed':
      return 'مكتمل';
    case 'cancelled':
      return 'ملغي';
    case 'no_show':
      return 'لم يحضر';
    default:
      return 'مجدول';
  }
}

Color _statusColor(String status) {
  switch (status.toLowerCase()) {
    case 'booked':
      return AppColors.pulseBlue;
    case 'confirmed':
      return AppColors.aqua;
    case 'arrived':
    case 'waiting':
      return AppColors.amber;
    case 'in_consultation':
      return AppColors.navy;
    case 'completed':
      return AppColors.emerald;
    case 'cancelled':
    case 'no_show':
      return AppColors.error;
    default:
      return AppColors.pulseBlue;
  }
}
