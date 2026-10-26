import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/services/biometric_auth_service.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/widgets/pulseops_logo.dart';
import '../providers/auth_provider.dart';
import '../../../core/services/update_service.dart';
import '../../settings/widgets/update_prompt_dialog.dart';


/// Patient Login Screen - 1:1 Pixel-Perfect Replica of
/// `C:\Users\Mohammed\Downloads\Project\Project\المريض\1 - Patient Login Screen.png`
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await ref.read(updateProvider.notifier).checkForUpdates(force: true);
      if (!mounted) return;
      await maybeShowUpdatePrompt(context, ref);
    });
  }


  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _rememberMe = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    final success = await ref.read(authProvider.notifier).login(
          _identifierController.text.trim(),
          _passwordController.text,
        );
    if (success && mounted) {
      context.go('/dashboard');
    }
  }

  Future<void> _handleGuestLogin() async {
    final success = await ref.read(authProvider.notifier).loginAsGuest();
    if (success && mounted) {
      context.go('/dashboard');
    }
  }

  Future<void> _handleBiometricLogin() async {
    final isAr = ref.read(isArabicProvider);
    HapticFeedback.lightImpact();

    // Check device biometric capability first
    final isSupported = await BiometricAuthService.instance.isDeviceSupported();
    if (isSupported) {
      final authenticated = await BiometricAuthService.instance.authenticate(
        reasonAr: 'يرجى تأكيد بصمة الإصبع أو الوجه لتسجيل الدخول إلى PulseOps',
        reasonEn: 'Please verify your fingerprint or face to sign in to PulseOps',
        isArabic: isAr,
      );

      if (authenticated && mounted) {
        final success = await ref.read(authProvider.notifier).loginWithBiometrics();
        if (success && mounted) {
          context.go('/dashboard');
        }
        return;
      }
    }

    // Fallback interactive confirmation sheet
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF00B4D8).withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.scanFace,
                size: 48,
                color: Color(0xFF00B4D8),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isAr ? 'المصادقة البيومترية' : 'Biometric Sign In',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0B2848),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isAr
                  ? 'يرجى النظر للكاميرا أو مسح البصمة للمتابعة الفورية'
                  : 'Scan your Face ID or fingerprint to sign in securely',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Color(0xFF6B7F96)),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(isAr ? 'إلغاء' : 'Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0FA3A3),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(isAr ? 'تأكيد' : 'Verify'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      final success =
          await ref.read(authProvider.notifier).loginWithBiometrics();
      if (success && mounted) {
        context.go('/dashboard');
      }
    }
  }

  void _showEmergencyDialog(bool isAr) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                LucideIcons.phoneCall,
                color: Color(0xFFEF4444),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              isAr ? 'طوارئ المستشفى' : 'Emergency Assistance',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: Color(0xFF0B2848),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAr
                  ? 'إذا كنت في حالة طارئة، يرجى التوجه فوراً لأقرب قسم طوارئ أو الاتصال برقم الإسعاف المباشر.'
                  : 'If you are experiencing a life-threatening medical emergency, call ambulance immediately.',
              style: const TextStyle(fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 18),
            _buildContactRow(
              isAr ? 'هيئة الإسعاف المصرية' : 'Egyptian Ambulance Service',
              '123',
            ),
            const SizedBox(height: 10),
            _buildContactRow(
              isAr ? 'طوارئ مستشفى الشفاء' : 'Hospital Emergency ER',
              '19000',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(isAr ? 'إغلاق' : 'Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildContactRow(String title, String phone) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12.5,
              color: Color(0xFF0B2848),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              phone,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFFEF4444),
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSocialNotice(String provider, bool isAr) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(isAr ? 'تسجيل الدخول عبر $provider' : 'Sign in with $provider'),
        content: Text(
          isAr
              ? 'تسجيل الدخول الموحد عبر $provider متاح للمنشآت المعتمدة. يمكنك تسجيل الدخول ببياناتك أو المتابعة كزائر فوراً.'
              : 'Single sign-on via $provider is enabled for verified hospital staff and patients. You can sign in using your credentials or continue as guest.',
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(isAr ? 'حسنًا' : 'Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final authState = ref.watch(authProvider);

    final cardBg = isDark ? const Color(0xFF0D0D0D) : Colors.white;
    final cardBorder = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final inputBg = isDark ? const Color(0xFF141414) : const Color(0xFFF8FAFC);
    final inputBorder = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final titleColor = isDark ? Colors.white : const Color(0xFF0B2848);
    final subtitleColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF6B7F96);

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF000000) : const Color(0xFFE8F6FA),
      body: Stack(
        children: [
          // Background Gradient and Soft Ambient Cross
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: isDark
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFF000000),
                          Color(0xFF050505),
                          Color(0xFF000000),
                        ],
                      )
                    : const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFE8F6FA),
                          Color(0xFFD8F1F7),
                          Color(0xFFF2F9FB),
                        ],
                      ),
              ),
            ),
          ),

          // Soft translucent medical cross art in background
          Positioned(
            top: 60,
            right: -20,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.12,
                child: Icon(
                  LucideIcons.plus,
                  size: 240,
                  color: const Color(0xFF00B4D8),
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // 1. Top Bar: Emergency on Left, Language on Right
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Emergency Pill Button
                      InkWell(
                        onTap: () => _showEmergencyDialog(isAr),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFDE8E8),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: const Color(0xFFFCA5A5).withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(
                                LucideIcons.phoneCall,
                                size: 14,
                                color: Color(0xFFE05353),
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Emergency',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFE05353),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Theme Switcher Button
                          InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              ref.read(themeModeProvider.notifier).toggleTheme();
                            },
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF141414) : Colors.white.withValues(alpha: 0.85),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isDark ? Colors.white12 : const Color(0xFFCBD5E1).withValues(alpha: 0.6),
                                ),
                              ),
                              child: Icon(
                                isDark ? LucideIcons.sun : LucideIcons.moon,
                                size: 16,
                                color: isDark ? const Color(0xFFFCD34D) : AppColors.teal,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),

                          // Language Switcher Pill Button
                          InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              ref.read(localeProvider.notifier).toggleLanguage();
                            },
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF141414) : Colors.white.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: isDark ? Colors.white12 : const Color(0xFFCBD5E1).withValues(alpha: 0.6),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    isAr ? 'English' : 'العربية',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? Colors.white : const Color(0xFF0B2848),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    LucideIcons.globe,
                                    size: 15,
                                    color: isDark ? Colors.white : const Color(0xFF0B2848),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // 2. Scrollable Body
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          children: [
                            const SizedBox(height: 8),

                            // Official Centered PulseOps Brand Logo
                            PulseOpsLogo(
                              size: 40,
                              isStacked: true,
                              showText: true,
                              isDark: isDark,
                            ),

                            const SizedBox(height: 28),

                            // Main Floating Card (Light / OLED Dark)
                            Container(
                              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                              decoration: BoxDecoration(
                                color: cardBg,
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(color: cardBorder, width: 1),
                                boxShadow: [
                                  BoxShadow(
                                    color: isDark ? Colors.black.withOpacity(0.5) : const Color(0xFF0B2848).withValues(alpha: 0.07),
                                    blurRadius: 36,
                                    offset: const Offset(0, 14),
                                  ),
                                ],
                              ),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    // Title & Subtitle
                                    Text(
                                      isAr ? 'مرحبًا بعودتك' : 'Welcome back',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 25,
                                        fontWeight: FontWeight.w700,
                                        color: titleColor,
                                        letterSpacing: -0.4,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      isAr
                                          ? 'سجّل الدخول للمتابعة بأمان'
                                          : 'Sign in securely to continue',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: subtitleColor,
                                      ),
                                    ),

                                    const SizedBox(height: 24),

                                    // Error Message Banner (if any)
                                    if (authState.errorMessage != null) ...[
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFEE2E2),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: const Color(0xFFFCA5A5),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              LucideIcons.alertCircle,
                                              color: Color(0xFFEF4444),
                                              size: 17,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                authState.errorMessage!,
                                                style: const TextStyle(
                                                  color: Color(0xFFEF4444),
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                    ],

                                    // Email, Phone, or National ID Field
                                    Container(
                                      decoration: BoxDecoration(
                                        color: inputBg,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: inputBorder),
                                      ),
                                      child: TextFormField(
                                        controller: _identifierController,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: titleColor,
                                        ),
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        decoration: InputDecoration(
                                          hintText: isAr
                                              ? 'البريد أو الهاتف أو الرقم القومي'
                                              : 'Email, Phone, or National ID',
                                          hintStyle: const TextStyle(
                                            color: Color(0xFF94A3B8),
                                            fontSize: 13.5,
                                          ),
                                          prefixIcon: const Icon(
                                            LucideIcons.mail,
                                            size: 18,
                                            color: Color(0xFF64748B),
                                          ),
                                          border: InputBorder.none,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 14,
                                          ),
                                        ),
                                        validator: (val) {
                                          if (val == null ||
                                              val.trim().isEmpty) {
                                            return isAr
                                                ? 'يرجى إدخال البيانات'
                                                : 'Please enter your email or phone';
                                          }
                                          return null;
                                        },
                                      ),
                                    ),

                                    const SizedBox(height: 14),

                                    // Password Field with Eye and Face ID / Biometrics
                                    Container(
                                      decoration: BoxDecoration(
                                        color: inputBg,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: inputBorder),
                                      ),
                                      child: TextFormField(
                                        controller: _passwordController,
                                        obscureText: _obscurePassword,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: titleColor,
                                        ),
                                        decoration: InputDecoration(
                                          hintText: isAr ? 'كلمة المرور' : 'Password',
                                          hintStyle: const TextStyle(
                                            color: Color(0xFF94A3B8),
                                            fontSize: 13.5,
                                          ),
                                          prefixIcon: const Icon(
                                            LucideIcons.lock,
                                            size: 18,
                                            color: Color(0xFF64748B),
                                          ),
                                          suffixIcon: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                icon: Icon(
                                                  _obscurePassword
                                                      ? LucideIcons.eye
                                                      : LucideIcons.eyeOff,
                                                  size: 18,
                                                  color: const Color(0xFF64748B),
                                                ),
                                                onPressed: () => setState(() =>
                                                    _obscurePassword =
                                                        !_obscurePassword),
                                              ),
                                              IconButton(
                                                tooltip: isAr
                                                    ? 'المصادقة بالبصمة أو الوجه'
                                                    : 'Face ID / Biometric login',
                                                icon: Icon(
                                                  LucideIcons.scanFace,
                                                  size: 20,
                                                  color: isDark ? AppColors.teal : const Color(0xFF0B2848),
                                                ),
                                                onPressed:
                                                    _handleBiometricLogin,
                                              ),
                                              const SizedBox(width: 4),
                                            ],
                                          ),
                                          border: InputBorder.none,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 14,
                                          ),
                                        ),
                                        validator: (val) {
                                          if (val == null || val.length < 6) {
                                            return isAr
                                                ? 'كلمة المرور 6 أحرف على الأقل'
                                                : 'At least 6 characters';
                                          }
                                          return null;
                                        },
                                      ),
                                    ),

                                    const SizedBox(height: 12),

                                    // Remember Me & Forgot Password Row
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: Checkbox(
                                                value: _rememberMe,
                                                onChanged: (val) => setState(
                                                  () =>
                                                      _rememberMe = val ?? false,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                                side: const BorderSide(
                                                  color: Color(0xFFCBD5E1),
                                                  width: 1.5,
                                                ),
                                                activeColor:
                                                    const Color(0xFF0FA3A3),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            GestureDetector(
                                              onTap: () => setState(() =>
                                                  _rememberMe = !_rememberMe),
                                              child: Text(
                                                isAr
                                                    ? 'تذكرني'
                                                    : 'Remember me',
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: isDark ? Colors.white70 : const Color(0xFF2C3E50),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        TextButton(
                                          onPressed: () => context
                                              .push('/forgot-password'),
                                          style: TextButton.styleFrom(
                                            padding: EdgeInsets.zero,
                                            minimumSize: Size.zero,
                                            tapTargetSize: MaterialTapTargetSize
                                                .shrinkWrap,
                                          ),
                                          child: Text(
                                            isAr
                                                ? 'نسيت كلمة المرور؟'
                                                : 'Forgot password?',
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF0090D0),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 20),

                                    // Primary Sign In Button
                                    SizedBox(
                                      height: 52,
                                      child: FilledButton(
                                        onPressed: authState.isLoading
                                            ? null
                                            : _handleLogin,
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFF0FA3A3),
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                        ),
                                        child: authState.isLoading
                                            ? const SizedBox(
                                                width: 22,
                                                height: 22,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2.2,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Text(
                                                    isAr
                                                        ? 'تسجيل الدخول'
                                                        : 'Sign In',
                                                    style: const TextStyle(
                                                      fontSize: 14.5,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      letterSpacing: 0.2,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  const Icon(
                                                    LucideIcons.arrowRight,
                                                    size: 17,
                                                  ),
                                                ],
                                              ),
                                      ),
                                    ),

                                    const SizedBox(height: 22),

                                    // OR Divider
                                    Row(
                                      children: const [
                                        Expanded(
                                          child: Divider(
                                            color: Color(0xFFE2E8F0),
                                            thickness: 1,
                                          ),
                                        ),
                                        Padding(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 12),
                                          child: Text(
                                            'OR',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF94A3B8),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: Divider(
                                            color: Color(0xFFE2E8F0),
                                            thickness: 1,
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 18),

                                    // Continue with Google & Apple Buttons
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildSocialBtn(
                                            isDark: isDark,
                                            onTap: () => _showSocialNotice(
                                                'Google', isAr),
                                            icon: Container(
                                              width: 22,
                                              height: 22,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color:
                                                      const Color(0xFFE2E8F0),
                                                ),
                                              ),
                                              child: const Text(
                                                'G',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  color: Color(0xFF4285F4),
                                                ),
                                              ),
                                            ),
                                            label: isAr
                                                ? 'Google'
                                                : 'Continue\nwith Google',
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: _buildSocialBtn(
                                            isDark: isDark,
                                            onTap: () => _showSocialNotice(
                                                'Apple', isAr),
                                            icon: Icon(
                                              LucideIcons.apple,
                                              size: 20,
                                              color: isDark ? Colors.white : Colors.black,
                                            ),
                                            label: isAr
                                                ? 'Apple'
                                                : 'Continue\nwith Apple',
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 22),

                                    // New to PulseOps? Create account.
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          isAr
                                              ? 'جديد في PulseOps؟'
                                              : 'New to PulseOps?',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        GestureDetector(
                                          onTap: () =>
                                              context.push('/register'),
                                          child: Text(
                                            isAr
                                                ? 'إنشاء حساب.'
                                                : 'Create account.',
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF0090D0),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            // Continue as Guest Link Button (Exact matching bottom action)
                            TextButton(
                              onPressed: authState.isLoading
                                  ? null
                                  : _handleGuestLogin,
                              child: Text(
                                isAr
                                    ? 'المتابعة كزائر'
                                    : 'Continue as Guest',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0FA3A3),
                                ),
                              ),
                            ),

                            const SizedBox(height: 4),

                            // Security Compliance Note
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  LucideIcons.shieldCheck,
                                  size: 13,
                                  color: Color(0xFF64748B),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isAr
                                      ? 'دخولك آمن ومُدار بواسطة مستشفاك.'
                                      : 'Your access is securely managed by your hospital.',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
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
        ],
      ),
    );
  }

  Widget _buildSocialBtn({
    required VoidCallback onTap,
    required Widget icon,
    required String label,
    bool isDark = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF141414) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white70 : const Color(0xFF334155),
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
