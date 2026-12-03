import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/pulse_button.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../../core/widgets/pulse_text_field.dart';
import '../../../core/widgets/pulseops_logo.dart';
import '../providers/auth_provider.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref
        .read(authProvider.notifier)
        .startRegistration(
          fullName: _nameController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim(),
          password: _passwordController.text,
        );

    if (success && mounted) {
      context.push('/verify-email');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final authState = ref.watch(authProvider);

    return Scaffold(
      body: LiquidGlassBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Top Action Header (Logo, Language Switch, Theme Switch, Back Button)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () {
                            if (Navigator.canPop(context)) {
                              context.pop();
                            } else {
                              context.go('/login');
                            }
                          },
                          icon: Icon(
                            isAr
                                ? LucideIcons.arrowRight
                                : LucideIcons.arrowLeft,
                            size: 20,
                            color: isDark
                                ? Colors.white70
                                : const Color(0xFF334155),
                          ),
                          tooltip: isAr ? 'الرجوع' : 'Back',
                        ),
                        const SizedBox(width: 6),
                        PulseOpsLogo(
                          size: 26,
                          isDark: isDark,
                          showText: MediaQuery.of(context).size.width >= 400,
                        ),
                      ],
                    ),
                    PulseLiquidGlass(
                      level: GlassLevel.subtle,
                      borderRadius: 16,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: () => ref
                                .read(localeProvider.notifier)
                                .toggleLanguage(),
                            icon: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(LucideIcons.globe, size: 16),
                                const SizedBox(width: 4),
                                Text(
                                  isAr ? 'EN' : 'عربي',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                          ),
                          Container(
                            height: 16,
                            width: 1,
                            color: isDark ? Colors.white24 : Colors.black12,
                          ),
                          IconButton(
                            onPressed: () => ref
                                .read(themeModeProvider.notifier)
                                .toggleTheme(),
                            icon: Icon(
                              isDark ? LucideIcons.sun : LucideIcons.moon,
                              size: 17,
                              color: isDark
                                  ? Colors.amber
                                  : AppColors.pulseBlue,
                            ),
                            tooltip: isDark
                                ? (isAr ? 'الوضع النهاري' : 'Light Mode')
                                : (isAr ? 'الوضع الليلي' : 'Dark Mode'),
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1040),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Desktop Graphic Banner
                          if (context.isDesktop) ...[
                            Expanded(
                              child: PulseLiquidGlass(
                                level: GlassLevel.hero,
                                customGlowColor: isDark
                                    ? AppColors.electricCyan
                                    : AppColors.pulseBlue,
                                padding: const EdgeInsets.all(40),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    PulseOpsLogo(
                                      size: 44,
                                      isDark: isDark,
                                      subtitle: isAr
                                          ? 'انضم إلى شبكة الرعاية الذكية'
                                          : 'Smart Healthcare Network',
                                    ),
                                    const SizedBox(height: 28),
                                    Text(
                                      isAr
                                          ? 'بوابة الرعاية الطبية الرقمية الموحدة'
                                          : 'Unified Digital Healthcare Portal',
                                      style: TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? AppColors.textDarkPrimary
                                            : AppColors.textLightPrimary,
                                        height: 1.3,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      isAr
                                          ? 'أنشئ حسابك الآن لتتمكن من حجز مواعيد العيادات، إصدار تذاكر الطابور اللحظية، ومتابعة دورك بدقة عبر كافة مستشفيات PulseOps.'
                                          : 'Create your account to book clinical visits, receive instant queue tickets, and track your consultation turn across all PulseOps medical centers.',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: isDark
                                            ? AppColors.textDarkSecondary
                                            : AppColors.textLightSecondary,
                                        height: 1.6,
                                      ),
                                    ),
                                    const SizedBox(height: 28),
                                    _RegisterFeaturePill(
                                      icon: LucideIcons.calendarCheck,
                                      text: isAr
                                          ? 'حجز إلكتروني فوري وإصدار تذاكر كشف رقمية'
                                          : 'Instant online booking & digital consultation tickets',
                                    ),
                                    const SizedBox(height: 14),
                                    _RegisterFeaturePill(
                                      icon: LucideIcons.clock,
                                      text: isAr
                                          ? 'تتبع حي لوقت الانتظار ودورك في الطابور بدقة'
                                          : 'Real-time wait estimation and live queue position',
                                    ),
                                    const SizedBox(height: 14),
                                    _RegisterFeaturePill(
                                      icon: LucideIcons.bot,
                                      text: isAr
                                          ? 'مساعد سريري ذكي لاقتراح العيادة وتأكيد حجزك'
                                          : 'AI clinical assistant for clinic triage and direct booking',
                                    ),
                                    const SizedBox(height: 14),
                                    _RegisterFeaturePill(
                                      icon: LucideIcons.shieldCheck,
                                      text: isAr
                                          ? 'حماية بياناتك الطبية وتفعيل ثنائي آمن (Email + SMS)'
                                          : 'Dual-factor verification ensuring patient record safety',
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 40),
                          ],

                          // Sign Up Form Card
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF0F1E36)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: isDark
                                      ? const Color(0xFF1E3A5F)
                                      : const Color(0xFFCBD5E1),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: isDark
                                        ? Colors.black.withOpacity(0.40)
                                        : const Color(0x180F172A),
                                    blurRadius: 28,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal:
                                    MediaQuery.of(context).size.width < 600
                                    ? 20
                                    : 36,
                                vertical:
                                    MediaQuery.of(context).size.width < 600
                                    ? 24
                                    : 36,
                              ),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Step badge
                                    Center(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? const Color(0xFF0C243B)
                                              : const Color(0xFFEFF6FF),
                                          borderRadius: BorderRadius.circular(
                                            100,
                                          ),
                                          border: Border.all(
                                            color: isDark
                                                ? AppColors.electricCyan
                                                      .withAlpha(90)
                                                : const Color(0xFFBFDBFE),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              LucideIcons.shieldCheck,
                                              size: 16,
                                              color: isDark
                                                  ? AppColors.electricCyan
                                                  : AppColors.pulseBlue,
                                            ),
                                            const SizedBox(width: 8),
                                            Flexible(
                                              child: Text(
                                                isAr
                                                    ? 'تسجيل آمن وتفعيل ثنائي (Email + SMS)'
                                                    : '2-Step Secure Sign Up (Email + SMS)',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: isDark
                                                      ? AppColors.electricCyan
                                                      : AppColors.pulseBlue,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 20),

                                    Text(
                                      isAr
                                          ? 'إنشاء حساب جديد'
                                          : 'Create New Account',
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? Colors.white
                                            : const Color(0xFF0F172A),
                                        letterSpacing: -0.3,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      isAr
                                          ? 'أدخل بياناتك وسيتم إرسال كود تأكيد أولاً إلى بريدك ثم رسالة SMS لهاتفك.'
                                          : 'Enter your credentials to initiate dual 2-step verification.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: isDark
                                            ? AppColors.textDarkSecondary
                                            : const Color(0xFF64748B),
                                        height: 1.5,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 24),

                                    if (authState.errorMessage != null) ...[
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: AppColors.error.withAlpha(25),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: AppColors.error.withAlpha(
                                              80,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          authState.errorMessage!,
                                          style: const TextStyle(
                                            color: AppColors.error,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 18),
                                    ],

                                    // Full Name
                                    PulseTextField(
                                      controller: _nameController,
                                      label: AppStrings.fullName(isAr),
                                      hint: isAr
                                          ? 'مثال: أحمد محمد الشناوي'
                                          : 'John Doe',
                                      prefixIcon: LucideIcons.user,
                                      validator: (val) {
                                        if (val == null ||
                                            val.trim().length < 3) {
                                          return isAr
                                              ? 'يرجى إدخال الاسم الثلاثي بالكامل'
                                              : 'Enter your full name';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),

                                    // Email Address
                                    PulseTextField(
                                      controller: _emailController,
                                      label: AppStrings.email(isAr),
                                      hint: 'example@domain.com',
                                      prefixIcon: LucideIcons.mail,
                                      keyboardType: TextInputType.emailAddress,
                                      validator: (val) {
                                        if (val == null ||
                                            !val.contains('@') ||
                                            !val.contains('.')) {
                                          return isAr
                                              ? 'يرجى إدخال بريد إلكتروني صحيح'
                                              : 'Valid email required';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),

                                    // Phone Number
                                    PulseTextField(
                                      controller: _phoneController,
                                      label: AppStrings.phone(isAr),
                                      hint: '+20 10 1234 5678',
                                      prefixIcon: LucideIcons.phone,
                                      keyboardType: TextInputType.phone,
                                      validator: (val) {
                                        if (val == null ||
                                            val.trim().length < 9) {
                                          return isAr
                                              ? 'يرجى إدخال رقم هاتف محمول صحيح'
                                              : 'Valid mobile number required';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),

                                    // Password
                                    PulseTextField(
                                      controller: _passwordController,
                                      label: AppStrings.password(isAr),
                                      hint: '••••••••',
                                      prefixIcon: LucideIcons.lock,
                                      isPassword: true,
                                      validator: (val) {
                                        if (val == null || val.length < 6) {
                                          return isAr
                                              ? 'كلمة المرور 6 أحرف/أرقام على الأقل'
                                              : 'At least 6 characters';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 16),

                                    // Confirm Password
                                    PulseTextField(
                                      controller: _confirmPasswordController,
                                      label: AppStrings.confirmPassword(isAr),
                                      hint: '••••••••',
                                      prefixIcon: LucideIcons.shieldCheck,
                                      isPassword: true,
                                      validator: (val) {
                                        if (val != _passwordController.text) {
                                          return isAr
                                              ? 'كلمتا المرور غير متطابقتين'
                                              : 'Passwords do not match';
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: 24),

                                    // Submit Button
                                    PulseButton(
                                      text: isAr
                                          ? 'متابعة لتأكيد البريد (خطوة 1) →'
                                          : 'Continue to Email Verification →',
                                      isLoading: authState.isLoading,
                                      onPressed: _handleRegister,
                                      height: 50,
                                    ),
                                    const SizedBox(height: 18),

                                    // Back to login
                                    Wrap(
                                      alignment: WrapAlignment.center,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          AppStrings.haveAccount(isAr),
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: isDark
                                                ? AppColors.textDarkSecondary
                                                : const Color(0xFF64748B),
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () {
                                            if (Navigator.canPop(context)) {
                                              context.pop();
                                            } else {
                                              context.go('/login');
                                            }
                                          },
                                          child: Text(
                                            AppStrings.signIn(isAr),
                                            style: TextStyle(
                                              color: isDark
                                                  ? AppColors.electricCyan
                                                  : AppColors.primary,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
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
            ],
          ),
        ),
      ),
    );
  }
}

class _RegisterFeaturePill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _RegisterFeaturePill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        Icon(
          icon,
          color: isDark ? AppColors.electricCyan : AppColors.pulseBlue,
          size: 18,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: isDark
                  ? AppColors.textDarkPrimary
                  : AppColors.textLightPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
