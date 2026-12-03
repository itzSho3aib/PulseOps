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

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _identifierController = TextEditingController();
  final _codeController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _codeSent = false;
  String? _channel;
  String? _target;
  String? _errorMessage;

  @override
  void dispose() {
    _identifierController.dispose();
    _codeController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSendCode() async {
    final input = _identifierController.text.trim();
    if (input.isEmpty) {
      setState(() {
        _errorMessage = 'يرجى إدخال البريد الإلكتروني أو رقم الهاتف المحمول';
      });
      return;
    }

    setState(() => _errorMessage = null);

    final result = await ref
        .read(authProvider.notifier)
        .sendForgotPasswordCode(input);
    if (!result['success']) {
      setState(() {
        _errorMessage =
            result['message'] ??
            'هذا الحساب غير مسجل لدينا في قاعدة بيانات PulseOps';
      });
    } else {
      setState(() {
        _codeSent = true;
        _channel = result['channel'];
        _target = result['target'];
        _errorMessage = null;
      });
    }
  }

  Future<void> _handleResetPassword() async {
    final code = _codeController.text.trim();
    final newPass = _newPasswordController.text;
    final confirmPass = _confirmPasswordController.text;

    if (code.length != 6) {
      setState(() => _errorMessage = 'كود الاستعادة يجب أن يتكون من 6 أرقام');
      return;
    }

    if (newPass.length < 6) {
      setState(() => _errorMessage = 'كلمة المرور الجديدة 6 خانات على الأقل');
      return;
    }

    if (newPass != confirmPass) {
      setState(() => _errorMessage = 'كلمتا المرور غير متطابقتين');
      return;
    }

    setState(() => _errorMessage = null);

    final success = await ref
        .read(authProvider.notifier)
        .resetPasswordWithCode(
          code,
          newPass,
          target: _target ?? _identifierController.text.trim(),
        );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text(
            'تم تعيين كلمة المرور الجديدة بنجاح! يمكنك الآن تسجيل الدخول.',
          ),
        ),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(AppStrings.resetPassword(isAr)),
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
                            LucideIcons.key,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),

                    Text(
                      AppStrings.resetPassword(isAr),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _codeSent
                          ? (_channel == 'email'
                                ? 'أرسلنا كود استعادة كلمة المرور إلى بريدك: $_target'
                                : 'أرسلنا كود استعادة كلمة المرور عبر رسالة SMS إلى هاتفك: $_target')
                          : (isAr
                                ? 'أدخل بريدك الإلكتروني أو رقم هاتفك المسجل لدينا للتحقق وإرسال كود الاستعادة.'
                                : 'Enter your registered email or mobile phone to receive recovery code.'),
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Colors.grey,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 28),

                    if (_errorMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withAlpha(25),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.error.withAlpha(80),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              LucideIcons.alertTriangle,
                              color: AppColors.error,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  color: AppColors.error,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    if (!_codeSent) ...[
                      // Single input for either Email or Phone
                      PulseTextField(
                        controller: _identifierController,
                        label: AppStrings.emailOrPhone(isAr),
                        hint: isAr
                            ? 'البريد أو رقم الهاتف المسجل لدينا'
                            : 'Registered email or phone',
                        prefixIcon: LucideIcons.userCheck,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _handleSendCode(),
                      ),
                      const SizedBox(height: 24),
                      PulseButton(
                        text: isAr ? 'إرسال كود الاستعادة' : 'Send Reset Code',
                        isLoading: authState.isLoading,
                        onPressed: _handleSendCode,
                        height: 52,
                      ),
                    ] else ...[
                      // Step 2: Code + New Password
                      PulseTextField(
                        controller: _codeController,
                        label: AppStrings.enter6DigitCode(isAr),
                        hint: '123456',
                        prefixIcon: LucideIcons.keyRound,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 16),
                      PulseTextField(
                        controller: _newPasswordController,
                        label: isAr ? 'كلمة المرور الجديدة' : 'New Password',
                        hint: '••••••••',
                        prefixIcon: LucideIcons.lock,
                        isPassword: true,
                      ),
                      const SizedBox(height: 16),
                      PulseTextField(
                        controller: _confirmPasswordController,
                        label: AppStrings.confirmPassword(isAr),
                        hint: '••••••••',
                        prefixIcon: LucideIcons.shieldCheck,
                        isPassword: true,
                      ),
                      const SizedBox(height: 24),
                      PulseButton(
                        text: isAr
                            ? 'حفظ كلمة المرور وتفعيلها'
                            : 'Save & Set New Password',
                        isLoading: authState.isLoading,
                        onPressed: _handleResetPassword,
                        height: 52,
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: () => setState(() => _codeSent = false),
                        child: Text(
                          isAr
                              ? 'تغيير البريد أو الهاتف المدخل'
                              : 'Change entered email or phone',
                          style: const TextStyle(color: AppColors.cyanLight),
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),
                    Center(
                      child: TextButton(
                        onPressed: () => context.pop(),
                        child: Text(
                          isAr ? 'العودة لتسجيل الدخول' : 'Back to Login',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.grey,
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
