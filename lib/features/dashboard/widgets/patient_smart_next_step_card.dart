import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../appointments/models/appointment_model.dart';
import '../../queue/providers/patient_queue_provider.dart';

/// Smart Contextual Next Step Card:
/// Calculates the patient's current state and presents a singular, clear,
/// high-impact call to action (Check-in, Prepare papers, Turn is approaching, Rate visit).
class PatientSmartNextStepCard extends StatelessWidget {
  final AppointmentModel? appointment;
  final PatientQueueStatus? queue;
  final bool isAr;
  final bool isDark;

  const PatientSmartNextStepCard({
    super.key,
    required this.appointment,
    required this.queue,
    required this.isAr,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final status = appointment?.status.toLowerCase() ?? '';
    final isCheckedIn = const {'arrived', 'waiting', 'serving', 'in_consultation'}.contains(status);
    final isServing = status == 'serving' || status == 'in_consultation';
    final isToday = appointment != null && DateUtils.isSameDay(appointment!.dateTime, DateTime.now());

    // State 1: In Consultation / Serving Now
    if (isServing) {
      return _buildCard(
        context,
        icon: LucideIcons.stethoscope,
        accentColor: AppColors.primaryLight,
        badgeText: isAr ? 'دورك الآن • ادخل العيادة' : 'YOUR TURN NOW',
        title: isAr
            ? 'الطبيب بانتظارك في ${appointment?.clinicRoom ?? "العيادة"}'
            : 'Doctor is waiting in ${appointment?.clinicRoom ?? "Clinic"}',
        subtitle: isAr
            ? 'يرجى الدخول مباشرة وتجهيز بطاقتك وتاريخك المرضي.'
            : 'Please enter directly and have your medical records ready.',
        actionText: isAr ? 'عرض التذكرة' : 'View Pass',
        onTap: () {
          HapticFeedback.lightImpact();
          context.push('/checkin-pass', extra: appointment);
        },
      );
    }

    // State 2: Checked In & Waiting in Queue
    if (isCheckedIn && queue != null && queue!.isActive) {
      final waitMins = queue?.estimatedWaitMinutes ?? 15;
      final ahead = queue?.peopleAhead ?? 0;
      return _buildCard(
        context,
        icon: LucideIcons.hourglass,
        accentColor: AppColors.amber,
        badgeText: isAr ? 'في الانتظار • $ahead قبلك' : 'WAITING • $ahead AHEAD',
        title: isAr
            ? 'الوقت التقديري المتبقي: $waitMins دقيقة'
            : 'Estimated wait: $waitMins mins',
        subtitle: isAr
            ? 'اجلس في استراحة ${appointment?.clinicRoom ?? "العيادة"}، سننبهك فور استدعاء دورك.'
            : 'Relax in the waiting area, we will alert you when called.',
        actionText: isAr ? 'متابعة الدور' : 'Track Queue',
        onTap: () {
          HapticFeedback.lightImpact();
          context.push('/checkin-pass', extra: appointment);
        },
      );
    }

    // State 3: Today's Visit - Ready to Check In
    if (isToday) {
      return _buildCard(
        context,
        icon: LucideIcons.qrCode,
        accentColor: AppColors.teal,
        badgeText: isAr ? 'موعدك اليوم 📍' : 'TODAY\'S VISIT 📍',
        title: isAr
            ? 'وصلت المستشفى؟ سجّل حضورك الآن'
            : 'Arrived? Check in now with QR',
        subtitle: isAr
            ? 'امسح رمز الباركود عند شباك الاستقبال أو جهاز الخدمة الذاتية لبدء دورك.'
            : 'Scan your barcode at the kiosk or reception desk to join the queue.',
        actionText: isAr ? 'فتح الباركود السريع' : 'Open Fast QR',
        onTap: () {
          HapticFeedback.lightImpact();
          context.push('/checkin-pass', extra: appointment);
        },
      );
    }

    // State 4: Upcoming Future Visit
    if (appointment != null) {
      final daysDiff = appointment!.dateTime.difference(DateTime.now()).inDays;
      final daysText = daysDiff <= 1
          ? (isAr ? 'غداً' : 'Tomorrow')
          : (isAr ? 'خلال $daysDiff أيام' : 'In $daysDiff days');

      return _buildCard(
        context,
        icon: LucideIcons.calendarCheck,
        accentColor: AppColors.pulseBlue,
        badgeText: isAr ? 'الموعد القادم • $daysText' : 'UPCOMING • $daysText',
        title: isAr
            ? 'مع ${appointment?.doctorName ?? "طبيبك"}'
            : 'With ${appointment?.doctorName ?? "Doctor"}',
        subtitle: isAr
            ? 'تأكد من إحضار نتائج الفحوصات والأدوية الحالية لتشخيص أسرع.'
            : 'Remember to bring previous lab tests and current medications.',
        actionText: isAr ? 'تفاصيل الموعد' : 'Appointment Details',
        onTap: () {
          HapticFeedback.lightImpact();
          context.push('/my-appointments');
        },
      );
    }

    // State 5: No Active Appointments -> Suggest Booking
    return _buildCard(
      context,
      icon: LucideIcons.sparkles,
      accentColor: AppColors.electricCyan,
      badgeText: isAr ? 'صحتك تهمنا ✨' : 'WELLNESS ✨',
      title: isAr ? 'احجز استشارتك القادمة بكل سهولة' : 'Schedule your next consultation',
      subtitle: isAr
          ? 'استكشف نخبة الاستشاريين في مختلف الأقسام واحجز موعدك فورياً.'
          : 'Explore leading medical consultants and secure your slot in seconds.',
      actionText: isAr ? 'احجز الآن' : 'Book Now',
      onTap: () {
        HapticFeedback.lightImpact();
        context.push('/book');
      },
    );
  }

  Widget _buildCard(
    BuildContext context, {
    required IconData icon,
    required Color accentColor,
    required String badgeText,
    required String title,
    required String subtitle,
    required String actionText,
    required VoidCallback onTap,
  }) {
    return PulseLiquidGlass(
      level: GlassLevel.strong,
      borderRadius: AppTokens.radiusCard,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 8),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withAlpha(isDark ? 36 : 28),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: accentColor.withAlpha(80), width: 1),
                ),
                child: Icon(icon, size: 18, color: accentColor),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accentColor.withAlpha(isDark ? 30 : 20),
                  borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: AppTokens.weightHeading,
                    color: accentColor,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const Spacer(),
              Icon(
                isAr ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
                size: 16,
                color: isDark ? Colors.white38 : AppColors.textLightSecondary,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: AppTokens.weightHeading,
              color: isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: AppTokens.weightBody,
              height: 1.35,
              color: isDark ? AppColors.textDarkSecondary : AppColors.textLightSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: isAr ? Alignment.centerLeft : Alignment.centerRight,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      actionText,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: AppTokens.weightHeading,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      isAr ? LucideIcons.arrowLeft : LucideIcons.arrowRight,
                      size: 14,
                      color: accentColor,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
