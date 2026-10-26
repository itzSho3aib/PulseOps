import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../core/localization/locale_provider.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../appointments/providers/appointments_provider.dart';
import '../widgets/patient_ref_dashboard_widgets.dart';
import '../widgets/patient_smart_next_step_card.dart';
import '../../auth/providers/auth_provider.dart';
import '../../queue/providers/patient_queue_provider.dart';
import '../../settings/widgets/update_prompt_dialog.dart';
import '../../../core/services/update_service.dart';


/// Patient Home Dashboard screen pixel-accurately matching
/// 2 - Patient Home Dashboard.png from C:\Users\Mohammed\Downloads\Project\Project\المريض\
/// Includes greeting header with 3D hospital artwork, dual metric cards,
/// upcoming appointment card with 2-ticket horizontal swipe and dynamic remaining time,
/// live queue card, today's journey stepper, and quick action tiles.
class PatientDashboardScreen extends ConsumerStatefulWidget {
  const PatientDashboardScreen({super.key});

  @override
  ConsumerState<PatientDashboardScreen> createState() =>
      _PatientDashboardScreenState();
}

class _PatientDashboardScreenState
    extends ConsumerState<PatientDashboardScreen> {
  Timer? _queueTimer;
  int _selectedTicketIndex = 0;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('ar', null);
    initializeDateFormatting('en', null);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      ref.read(appointmentsProvider.notifier).fetchAppointmentsFromBackend();
      ref.invalidate(patientQueueProvider);
      await ref.read(updateProvider.notifier).checkForUpdates();
      if (!mounted) return;
      await maybeShowUpdatePrompt(context, ref);
    });
    _queueTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!mounted) return;
      // Keep the per-ticket countdown and the live queue label fresh even when
      // the backend value has not changed.
      setState(() {});
      ref.invalidate(patientQueueProvider);
    });
  }

  @override
  void dispose() {
    _queueTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = ref.watch(authProvider).user;
    final appointmentsState = ref.watch(appointmentsProvider);
    final queueAsync = ref.watch(patientQueueProvider);
    final queue = queueAsync.valueOrNull;
    final isMobile = context.isMobile;

    final now = DateTime.now();
    final activeAppointments = appointmentsState.appointments.where((appt) {
      final status = appt.status.toLowerCase();
      return appt.isUpcoming &&
          status != 'cancelled' &&
          status != 'completed' &&
          status != 'no_show';
    }).toList();

    // Use only genuine appointments booked by the patient.
    final effectiveAppointments = activeAppointments;
    final todayAppointments = effectiveAppointments
        .where((appt) => DateUtils.isSameDay(appt.dateTime, now))
        .toList();

    final selectedAppt = effectiveAppointments.isNotEmpty
        ? effectiveAppointments[_selectedTicketIndex.clamp(0, effectiveAppointments.length - 1)]
        : null;

    // The metric is the real clinic queue estimate, not the time left until
    // the appointment. If the patient has not checked in there is no honest
    // queue estimate yet, so show 0 (rendered as an em dash).
    final queueIsActive = queue?.isActive == true;

    // The queue payload is a single active visit. When the patient has more
    // than one ticket, make sure the live queue / journey only follow the
    // selected ticket instead of showing another appointment's queue.
    final selectedIsCheckedIn =
        selectedAppt != null &&
        const {
          'arrived',
          'waiting',
          'serving',
          'in_consultation',
        }.contains(selectedAppt.status.toLowerCase());
    var queueMatchesSelected = false;
    if (queue != null && selectedAppt != null) {
      final appt = selectedAppt;
      final queueDate = queue.appointmentDate ?? '';
      final queueTime = queue.appointmentTime ?? '';
      final apptDate =
          '${appt.dateTime.year.toString().padLeft(4, '0')}-'
          '${appt.dateTime.month.toString().padLeft(2, '0')}-'
          '${appt.dateTime.day.toString().padLeft(2, '0')}';
      final apptTime =
          '${appt.dateTime.hour.toString().padLeft(2, '0')}:'
          '${appt.dateTime.minute.toString().padLeft(2, '0')}';
      final queueTimeNorm = queueTime.length >= 5
          ? queueTime.substring(0, 5)
          : queueTime;
      final queueTicket = queue.ticketNumber.trim();
      final apptTicket = appt.ticketNumber?.trim() ?? '';
      queueMatchesSelected =
          (queueDate.isNotEmpty &&
              queueDate.startsWith(apptDate) &&
              queueTimeNorm == apptTime) ||
          (queueTicket.isNotEmpty &&
              apptTicket.isNotEmpty &&
              queueTicket == apptTicket);
    }

    final queueForSelected =
        queueIsActive &&
            (selectedAppt == null ||
                selectedIsCheckedIn ||
                queueMatchesSelected)
        ? queue
        : null;
    final estimatedWait = queueForSelected != null
        ? (queueForSelected.estimatedWaitMinutes ?? 0)
        : 0;

    return LiquidGlassBackground(
      child: RefreshIndicator(
        onRefresh: () async {
          await ref
              .read(appointmentsProvider.notifier)
              .fetchAppointmentsFromBackend();
          ref.invalidate(patientQueueProvider);
        },
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1320),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(
                left: isMobile ? 12 : 24,
                right: isMobile ? 12 : 24,
                top: isMobile ? 8 : 16,
                bottom: isMobile ? 70 : 90,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Greeting Header with 3D hospital artwork
                  PatientRefGreetingHeader(
                    user: user,
                    isAr: isAr,
                    isDark: isDark,
                    isMobile: isMobile,
                  ),
                  const SizedBox(height: 6),

                  // 1.5 Smart Contextual Next Step Card
                  PatientSmartNextStepCard(
                    appointment: selectedAppt,
                    queue: queueForSelected,
                    isAr: isAr,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 6),

                  // 2. Dual side-by-side metric cards: today's/upcoming visits
                  // and the live wait or time until the next appointment.
                  PatientRefMetricsCards(
                    todayCount: todayAppointments.length,
                    upcomingCount: effectiveAppointments.length,
                    nextAppointment: effectiveAppointments.isEmpty
                        ? null
                        : effectiveAppointments
                              .map((a) => a.dateTime)
                              .reduce((a, b) => a.isBefore(b) ? a : b),
                    estimatedWaitMinutes: estimatedWait,
                    isAr: isAr,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 6),

                  // 3. Upcoming Appointments Card with Horizontal 2-Ticket Swipe & Remaining Time
                  PatientRefUpcomingAppointment(
                    appointments: effectiveAppointments,
                    onIndexChanged: (idx) {
                      setState(() => _selectedTicketIndex = idx);
                    },
                    isAr: isAr,
                    isDark: isDark,
                    isMobile: isMobile,
                  ),
                  const SizedBox(height: 6),

                  // 4. Live Queue Card: only when the selected ticket is the
                  // one actually in the live queue. A reserved/not-checked-in
                  // booking belongs in the ticket + journey, not in a fake
                  // "live" card.
                  if (queueForSelected != null) ...[
                    PatientRefLiveQueueCard(
                      queue: queueForSelected,
                      appointment: selectedAppt,
                      isAr: isAr,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 6),
                  ],

                  // 5. Your Journey Today: only when there is a real visit to
                  // follow. This also prevents a second empty-state card when
                  // the upcoming section already says there are no visits.
                  if (selectedAppt != null || queueForSelected != null) ...[
                    PatientRefJourneyTodayCard(
                      queue: queueForSelected,
                      appointment: selectedAppt,
                      isAr: isAr,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 6),
                  ],

                  // 6. Quick Action Tiles: Book appointment, My appointments, Online Consultation
                  PatientRefQuickActions(
                    isAr: isAr,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
