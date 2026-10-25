import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../core/localization/locale_provider.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../appointments/models/appointment_model.dart';
import '../../appointments/providers/appointments_provider.dart';
import '../widgets/patient_ref_dashboard_widgets.dart';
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
      if (mounted) ref.invalidate(patientQueueProvider);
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

    final activeAppointments = appointmentsState.appointments.where((appt) {
      final status = appt.status.toLowerCase();
      return appt.isUpcoming &&
          status != 'cancelled' &&
          status != 'completed' &&
          status != 'no_show';
    }).toList();

    // Use only genuine appointments booked by the patient
    final effectiveAppointments = activeAppointments;

    final selectedAppt = effectiveAppointments.isNotEmpty
        ? effectiveAppointments[_selectedTicketIndex.clamp(0, effectiveAppointments.length - 1)]
        : null;

    final estimatedWait = selectedAppt != null
        ? selectedAppt.dateTime.difference(DateTime.now()).inMinutes.clamp(1, 300)
        : (queue?.estimatedWaitMinutes ?? 0);

    return LiquidGlassBackground(
      child: RefreshIndicator(
        onRefresh: () async {
          await ref
              .read(appointmentsProvider.notifier)
              .fetchAppointmentsFromBackend();
          ref.invalidate(patientQueueProvider);
        },
        child: Center(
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

                  // 2. Dual Side-by-Side Metric Cards: 1 appointment today & estimated wait
                  PatientRefMetricsCards(
                    appointmentsCount: effectiveAppointments.length,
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
                  ),
                  const SizedBox(height: 6),

                  // 4. Live Queue Card synced with selected ticket
                  PatientRefLiveQueueCard(
                    queue: queue,
                    appointment: selectedAppt,
                    isAr: isAr,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 6),

                  // 5. Your Journey Today Horizontal Stepper synced with selected ticket
                  PatientRefJourneyTodayCard(
                    queue: queue,
                    appointment: selectedAppt,
                    isAr: isAr,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 6),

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
