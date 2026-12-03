import 'package:barcode_widget/barcode_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:screen_brightness/screen_brightness.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/pulse_doctor_avatar.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/widgets/pulseops_logo.dart';
import '../../appointments/models/appointment_model.dart';
import '../../appointments/providers/appointments_provider.dart';
import '../../engagement/providers/engagement_providers.dart';
import '../../engagement/widgets/cancel_refund_choice_sheet.dart';
import '../widgets/reschedule_appointment_sheet.dart';
import '../../patient_identity/providers/patient_identity_provider.dart';
import '../../queue/providers/patient_queue_provider.dart';

/// Pixel-accurate Check-in Pass screen/modal matching patient_5___Appointment_Check_in_Pass.png
class CheckInPassScreen extends ConsumerStatefulWidget {
  final AppointmentModel? appointment;

  const CheckInPassScreen({super.key, this.appointment});

  @override
  ConsumerState<CheckInPassScreen> createState() => _CheckInPassScreenState();
}

class _CheckInPassScreenState extends ConsumerState<CheckInPassScreen> {
  double? _previousBrightness;

  @override
  void initState() {
    super.initState();
    _maximizeBrightnessForScanner();
  }

  Future<void> _maximizeBrightnessForScanner() async {
    try {
      _previousBrightness = await ScreenBrightness.instance.application;
      await ScreenBrightness.instance.setApplicationScreenBrightness(1.0);
    } catch (_) {
      // Ignored if platform does not support hardware brightness
    }
  }

  @override
  void dispose() {
    try {
      if (_previousBrightness != null) {
        ScreenBrightness.instance.setApplicationScreenBrightness(_previousBrightness!);
      } else {
        ScreenBrightness.instance.resetApplicationScreenBrightness();
      }
    } catch (_) {
      // Ignored
    }
    super.dispose();
  }

  Future<void> _handleCancel(AppointmentModel appt) async {
    final isAr = ref.read(isArabicProvider);
    final paidAmount = appt.isPaid ? (appt.paymentAmount ?? appt.fee) : 0.0;

    final decision = await showCancelRefundChoiceSheet(
      context,
      isAr: isAr,
      doctorName: appt.getLocalizedDoctorName(isAr),
      paidAmount: paidAmount,
      isPaid: appt.isPaid,
      departmentName: appt.getLocalizedDepartment(isAr),
    );

    if (decision == null || !decision.confirmed || !mounted) return;

    try {
      final refundInfo = await ref
          .read(appointmentsProvider.notifier)
          .cancelAppointment(appt.id, refundTo: decision.refundTo);
      if (!mounted) return;

      ref.invalidate(patientQueueProvider);
      ref.invalidate(walletProvider);

      final refundedAmt = (refundInfo['refunded'] as num?)?.toDouble() ?? 0.0;
      final dest =
          refundInfo['refund_to']?.toString().toUpperCase() ?? decision.refundTo;

      final msg = refundedAmt > 0
          ? (dest == 'BANK'
              ? (isAr
                  ? 'تم إلغاء الموعد وإرسال طلب استرداد ${refundedAmt.toStringAsFixed(0)} ج.م إلى الحساب البنكي.'
                  : 'Cancelled & ${refundedAmt.toStringAsFixed(0)} EGP refund submitted to your Bank Account.')
              : (isAr
                  ? 'تم إلغاء الموعد وإضافة ${refundedAmt.toStringAsFixed(0)} ج.م لحظياً إلى محفظتك!'
                  : 'Cancelled & ${refundedAmt.toStringAsFixed(0)} EGP refunded instantly to your In-App Wallet!'))
          : (isAr ? 'تم إلغاء الموعد بنجاح.' : 'Appointment cancelled successfully.');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.success),
      );

      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/dashboard');
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString()), backgroundColor: AppColors.error),
      );
    }
  }

  void _handleGetDirections(AppointmentModel appt, bool isAr) {
    final room = appt.clinicRoom.isNotEmpty ? appt.clinicRoom : 'Room 304';
    final dept = appt.getLocalizedDepartment(isAr);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isAr
            ? 'التوجه إلى: $dept - $room (الطابق الثالث، مبنى العيادات)'
            : 'Directions to: $dept - $room (3rd Floor, Outpatient Building)',
        ),
        backgroundColor: AppColors.teal,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barcodeAsync = ref.watch(patientBarcodeProvider);
    final barcode = barcodeAsync.valueOrNull;

    // Pick active appointment or first upcoming
    final appointmentsState = ref.watch(appointmentsProvider);
    final appt = widget.appointment ??
        appointmentsState.appointments
            .where((a) => a.isUpcoming && a.status.toLowerCase() != 'cancelled')
            .firstOrNull;

    final apptCode = appt != null
        ? 'A-${appt.id.replaceAll(RegExp(r'[^0-9]'), '').padLeft(4, '0').substring(0, 4)}'
        : (barcode?.patientIdentifier ?? 'A-1024');

    final validUntilTime = appt != null
        ? DateFormat('hh:mm a', isAr ? 'ar' : 'en').format(appt.dateTime.add(const Duration(minutes: 45)))
        : (isAr ? '١٠:٤٥ ص' : '10:45 AM');

    final minutesLeft = appt != null
        ? appt.dateTime.add(const Duration(minutes: 45)).difference(DateTime.now()).inMinutes
        : 28;
    final safeMinutesLeft = minutesLeft > 0 ? minutesLeft : 28;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF000000) : const Color(0xFFF4F9FD),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(
            LucideIcons.arrowLeft,
            color: isDark ? Colors.white : AppColors.navy,
          ),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/dashboard');
            }
          },
        ),
        centerTitle: true,
        title: PulseOpsLogo(
          size: 26,
          showText: true,
          isDark: isDark,
          subtitle: '',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Screen Title & Subtitle
              Text(
                isAr ? 'تذكرة الحضور السريع' : 'Check-in pass',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : const Color(0xFF0B2848),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isAr
                    ? 'أظهر هذه التذكرة عند مدخل المستشفى أو لموظف الاستقبال.'
                    : 'Show this pass at the hospital entrance or reception.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.white70 : const Color(0xFF5A7B9A),
                ),
              ),
              const SizedBox(height: 20),

              // QR Code Card with Cyan Corner Brackets
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isDark ? Colors.white12 : const Color(0xFFE2EBF5),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0B2848).withOpacity(isDark ? 0.35 : 0.06),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Framed QR Code with 4 Cyan Corner Brackets
                    SizedBox(
                      width: 220,
                      height: 220,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // 4 Cyan Corner Brackets
                          const _CornerBrackets(
                            size: 220,
                            bracketSize: 24,
                            strokeWidth: 3.5,
                            color: Color(0xFF0A84FF),
                          ),
                          // The actual QR code inside
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Builder(
                              builder: (context) {
                                final rawVal = (barcode?.barcodeValue ?? '').trim();
                                final qrPayload = rawVal.isNotEmpty
                                    ? rawVal
                                    : 'PULSEOPS-PASS-$apptCode-${appt?.id ?? "VERIFIED"}';
                                return BarcodeWidget(
                                  barcode: Barcode.qrCode(),
                                  data: qrPayload,
                                  drawText: false,
                                  width: 170,
                                  height: 170,
                                  color: isDark ? Colors.white : const Color(0xFF0B2848),
                                  backgroundColor: Colors.transparent,
                                  errorBuilder: (context, error) => Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          LucideIcons.qrCode,
                                          size: 52,
                                          color: Color(0xFF0A84FF),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          apptCode,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800,
                                            color: isDark ? Colors.white : const Color(0xFF0B2848),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Validity & Countdown row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          LucideIcons.clock,
                          size: 15,
                          color: isDark ? const Color(0xFF9CCBFF) : const Color(0xFF0284C7),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isAr ? 'صالحة حتى $validUntilTime' : 'Valid until $validUntilTime',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : const Color(0xFF0B2848),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE5F1FF),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: const Color(0xFF9CCBFF)),
                          ),
                          child: Text(
                            isAr
                                ? 'تنتهي خلال $safeMinutesLeft دقيقة'
                                : 'Expires in $safeMinutesLeft min',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0066D6),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // Doctor & Appointment Details Card
              if (appt != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark ? Colors.white12 : const Color(0xFFE2EBF5),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0B2848).withOpacity(isDark ? 0.30 : 0.05),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Doctor Info Row
                      Row(
                        children: [
                          PulseDoctorAvatar(
                            name: appt.getLocalizedDoctorName(isAr),
                            size: 48,
                            isDark: isDark,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  appt.getLocalizedDoctorName(isAr),
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? Colors.white : const Color(0xFF0B2848),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  appt.getLocalizedDepartment(isAr),
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF5A7B9A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF0A84FF),
                              side: const BorderSide(color: Color(0xFF0A84FF), width: 1.2),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(99),
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () {
                              context.push('/book?dept=${appt.department}');
                            },
                            child: Text(
                              isAr ? 'تعديل الموعد' : 'Edit appointment',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Divider(
                        color: isDark ? Colors.white10 : const Color(0xFFEEF2F6),
                        height: 1,
                      ),
                      const SizedBox(height: 14),

                      // Meta attributes row (Time, Room, ID)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _MetaItem(
                            icon: LucideIcons.calendar,
                            label: DateFormat('MMM dd, hh:mm a', isAr ? 'ar' : 'en').format(appt.dateTime),
                            isDark: isDark,
                          ),
                          _MetaItem(
                            icon: LucideIcons.mapPin,
                            label: appt.clinicRoom.isNotEmpty ? appt.clinicRoom : 'Room 304, 3F',
                            isDark: isDark,
                          ),
                          _MetaItem(
                            icon: LucideIcons.ticket,
                            label: apptCode,
                            isDark: isDark,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 26),

              if (appt != null) ...[
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0A84FF),
                    side: const BorderSide(color: Color(0xFF0A84FF)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () async {
                    final ok = await showRescheduleAppointmentSheet(
                      context,
                      appointment: appt,
                    );
                    if (ok == true && context.mounted) {
                      Navigator.of(context).pop();
                    }
                  },
                  icon: const Icon(LucideIcons.calendarClock, size: 16),
                  label: Text(
                    isAr ? 'تعديل موعد الزيارة' : 'Reschedule visit',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              // Dual Action Buttons: Cancel & Refund + Get Directions
              Row(
                children: [
                  // Cancel & Refund
                  if (appt != null)
                    Expanded(
                      flex: 4,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFEE2E2),
                          foregroundColor: const Color(0xFFDC2626),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () => _handleCancel(appt),
                        child: Text(
                          isAr ? 'إلغاء واسترداد' : 'Cancel & Refund',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  if (appt != null) const SizedBox(width: 12),

                  // Get directions
                  Expanded(
                    flex: 5,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0A84FF),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        if (appt != null) {
                          _handleGetDirections(appt, isAr);
                        }
                      },
                      icon: const Icon(LucideIcons.navigation, size: 16),
                      label: Text(
                        isAr ? 'الاتجاهات للعيادة' : 'Get directions',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDark;

  const _MetaItem({
    required this.icon,
    required this.label,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14,
          color: const Color(0xFF0A84FF),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white70 : const Color(0xFF0B2848),
          ),
        ),
      ],
    );
  }
}

/// Custom painter for the 4 cyan corner framing brackets around the QR code
class _CornerBrackets extends StatelessWidget {
  final double size;
  final double bracketSize;
  final double strokeWidth;
  final Color color;

  const _CornerBrackets({
    required this.size,
    required this.bracketSize,
    required this.strokeWidth,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _CornerBracketPainter(
        bracketSize: bracketSize,
        strokeWidth: strokeWidth,
        color: color,
      ),
    );
  }
}

class _CornerBracketPainter extends CustomPainter {
  final double bracketSize;
  final double strokeWidth;
  final Color color;

  _CornerBracketPainter({
    required this.bracketSize,
    required this.strokeWidth,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final w = size.width;
    final h = size.height;
    final b = bracketSize;

    // Top-Left ┌
    canvas.drawLine(Offset(0, b), const Offset(0, 0), paint);
    canvas.drawLine(const Offset(0, 0), Offset(b, 0), paint);

    // Top-Right ┐
    canvas.drawLine(Offset(w - b, 0), Offset(w, 0), paint);
    canvas.drawLine(Offset(w, 0), Offset(w, b), paint);

    // Bottom-Left └
    canvas.drawLine(Offset(0, h - b), Offset(0, h), paint);
    canvas.drawLine(Offset(0, h), Offset(b, h), paint);

    // Bottom-Right ┘
    canvas.drawLine(Offset(w - b, h), Offset(w, h), paint);
    canvas.drawLine(Offset(w, h), Offset(w, h - b), paint);
  }

  @override
  bool shouldRepaint(covariant _CornerBracketPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.bracketSize != bracketSize ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Helper function to show check-in pass modal sheet anywhere
void showCheckInPassSheet(
  BuildContext context, {
  AppointmentModel? appointment,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => FractionallySizedBox(
      heightFactor: 0.92,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: CheckInPassScreen(appointment: appointment),
      ),
    ),
  );
}
