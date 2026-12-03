import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_gradients.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/widgets/pulse_button.dart';
import '../../../core/widgets/pulse_glass_container.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../../core/widgets/pulse_text_field.dart';
import '../providers/auth_provider.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  final _codeController = TextEditingController();
  int _secondsRemaining = 59;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsRemaining = 59);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _handleVerify() async {
    final code = _codeController.text.trim();
    if (code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى إدخال كود التحقق المكون من 6 أرقام'),
        ),
      );
      return;
    }

    final success = await ref.read(authProvider.notifier).verifyEmailCode(code);
    if (success && mounted) {
      // Step 1 done -> Step 2: SMS Verification
      context.pushReplacement('/verify-sms');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final authState = ref.watch(authProvider);
    final targetEmail = authState.pendingEmail ?? 'pulseops.verify@gmail.com';

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(AppStrings.step1EmailTitle(isAr)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: LiquidGlassBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: PulseGlassContainer(
                borderRadius: 24,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 40,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Step Indicator Badge
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.cyan.withAlpha(30),
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(
                            color: AppColors.cyan.withAlpha(70),
                          ),
                        ),
                        child: Text(
                          isAr
                              ? 'الخطوة 1 من 2: التحقق من البريد'
                              : 'Step 1 of 2: Email Verification',
                          style: const TextStyle(
                            color: AppColors.cyanLight,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          gradient: AppGradients.primaryHeader,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withAlpha(80),
                              blurRadius: 18,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Icon(
                            LucideIcons.mail,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),

                    Text(
                      isAr ? 'تأكيد البريد الإلكتروني' : 'Verify Email Address',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      AppStrings.verifyEmailDesc(isAr),
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Colors.grey,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      targetEmail,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.cyanLight,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 30),

                    if (authState.errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withAlpha(25),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.error.withAlpha(80),
                          ),
                        ),
                        child: Text(
                          authState.errorMessage!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 13,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // 6 Digit Code input
                    PulseTextField(
                      controller: _codeController,
                      label: AppStrings.enter6DigitCode(isAr),
                      hint: '123456',
                      prefixIcon: LucideIcons.keyRound,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _handleVerify(),
                    ),
                    const SizedBox(height: 24),

                    // Submit Button
                    PulseButton(
                      text: AppStrings.verifyAndContinue(isAr),
                      isLoading: authState.isLoading,
                      onPressed: _handleVerify,
                      height: 52,
                    ),
                    const SizedBox(height: 20),

                    // Resend countdown
                    Center(
                      child: _secondsRemaining > 0
                          ? Text(
                              AppStrings.resendIn(isAr, _secondsRemaining),
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.grey,
                              ),
                            )
                          : TextButton.icon(
                              onPressed: () {
                                _startTimer();
                                ref
                                    .read(authProvider.notifier)
                                    .resendEmailCode();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: AppColors.pulseBlue,
                                    content: Text(
                                      isAr
                                          ? 'تم إعادة إرسال كود التحقق إلى بريدك الإلكتروني'
                                          : 'Verification code resent to your email',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(LucideIcons.refreshCw, size: 15),
                              label: Text(
                                AppStrings.resendCode(isAr),
                                style: const TextStyle(
                                  color: AppColors.cyanLight,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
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
}
