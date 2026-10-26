import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/widgets/pulse_button.dart';
import '../providers/appointments_provider.dart';

/// Landing page for Stripe's success/cancel redirect on the web build.
///
/// The native apps poll the payment endpoint instead; this screen is still
/// reachable from the browser and keeps the web flow complete without relying
/// on a webhook being configured.
class PaymentResultScreen extends ConsumerStatefulWidget {
  final String sessionId;
  final String appointmentId;
  final String status;

  const PaymentResultScreen({
    super.key,
    required this.sessionId,
    required this.appointmentId,
    required this.status,
  });

  @override
  ConsumerState<PaymentResultScreen> createState() =>
      _PaymentResultScreenState();
}

class _PaymentResultScreenState extends ConsumerState<PaymentResultScreen> {
  bool _loading = false;
  bool _paid = false;
  String? _error;

  bool get _cancelled => widget.status.toLowerCase() == 'cancelled';

  @override
  void initState() {
    super.initState();
    if (!_cancelled && widget.sessionId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _verify());
    }
  }

  Future<void> _verify() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final payment = await ref
          .read(appointmentsProvider.notifier)
          .verifyStripeSession(widget.sessionId);
      if (!mounted) return;
      setState(() {
        _paid = payment['status']?.toString().toUpperCase() == 'PAID';
        _loading = false;
      });
      if (!_paid && widget.appointmentId.isNotEmpty) {
        final latest = await ref
            .read(appointmentsProvider.notifier)
            .appointmentPaymentStatus(widget.appointmentId);
        if (!mounted) return;
        setState(
          () => _paid = latest['status']?.toString().toUpperCase() == 'PAID',
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;
    final text = isDark
        ? AppColors.textDarkPrimary
        : AppColors.textLightPrimary;

    final IconData icon;
    final Color color;
    final String title;
    final String message;
    if (_cancelled) {
      icon = LucideIcons.creditCard;
      color = AppColors.amber;
      title = isAr ? 'لم يكتمل الدفع' : 'Payment not completed';
      message = isAr
          ? 'لم يتم خصم أي مبلغ. الحجز محفوظ ويمكنك إكمال الدفع عند الاستقبال أو المحاولة أونلاين من صفحة المواعيد.'
          : 'No amount was charged. Your booking is saved; you can pay at reception or try online again from the appointments page.';
    } else if (_paid) {
      icon = LucideIcons.badgeCheck;
      color = AppColors.success;
      title = isAr ? 'تم الدفع بنجاح' : 'Payment successful';
      message = isAr
          ? 'تم تأكيد دفع الموعد. سيظهر الموعد كمدفوع في قائمة مواعيدك.'
          : 'Your appointment payment is confirmed and the booking now shows as paid.';
    } else if (_loading) {
      icon = LucideIcons.creditCard;
      color = AppColors.electricCyan;
      title = isAr ? 'جاري تأكيد الدفع' : 'Confirming payment';
      message = isAr
          ? 'نتحقق من عملية الدفع مع Stripe. لحظات من فضلك.'
          : 'We are verifying the payment with Stripe. One moment please.';
    } else {
      icon = LucideIcons.clock;
      color = AppColors.amber;
      title = isAr ? 'بانتظار تأكيد الدفع' : 'Payment awaiting confirmation';
      message = isAr
          ? 'لم يصل تأكيد الدفع بعد. إذا أكملت الدفع، اضغط "تحقق مرة أخرى".'
          : 'Payment confirmation has not arrived yet. If you completed the payment, tap "Check again".';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'نتيجة الدفع' : 'Payment result'),
        leading: IconButton(
          tooltip: isAr ? 'الرئيسية' : 'Home',
          onPressed: () => context.go('/dashboard'),
          icon: const Icon(LucideIcons.home),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withAlpha(22),
                    shape: BoxShape.circle,
                    border: Border.all(color: color.withAlpha(80)),
                  ),
                  child: _loading && !_paid
                      ? const SizedBox(
                          width: 30,
                          height: 30,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : Icon(icon, size: 38, color: color),
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: text,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, height: 1.6, color: muted),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.rose.withAlpha(18),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.rose.withAlpha(60)),
                    ),
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.rose,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: PulseButton(
                    text: isAr ? 'مواعيدي' : 'My appointments',
                    icon: LucideIcons.calendarDays,
                    onPressed: () => context.go('/appointments'),
                  ),
                ),
                if (!_cancelled && !_paid) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _loading ? null : _verify,
                    icon: const Icon(LucideIcons.refreshCw, size: 16),
                    label: Text(isAr ? 'تحقق مرة أخرى' : 'Check again'),
                  ),
                ],
                if (widget.appointmentId.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    isAr
                        ? 'مرجع الحجز: ${widget.appointmentId.substring(0, widget.appointmentId.length > 8 ? 8 : widget.appointmentId.length)}'
                        : 'Booking ref: ${widget.appointmentId.substring(0, widget.appointmentId.length > 8 ? 8 : widget.appointmentId.length)}',
                    style: TextStyle(fontSize: 10.5, color: muted),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
