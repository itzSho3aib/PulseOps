import 'package:flutter/foundation.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/widgets/pulseops_logo.dart';
import '../../auth/providers/auth_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _progressAnimation;
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic),
    );

    _scaleAnimation = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.70, curve: Curves.easeOutCubic),
      ),
    );

    _progressAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.15, 0.95, curve: Curves.easeInOutCubic),
      ),
    );

    _controller.forward();

    // Auto navigate seamlessly after intro completes
    _navTimer = Timer(const Duration(milliseconds: 1550), () {
      _navigate();
    });
  }

  Future<void> _navigate() async {
    if (!mounted) return;
    var auth = ref.read(authProvider);
    if (!auth.isInitialized) {
      for (int i = 0; i < 25; i++) {
        await Future.delayed(const Duration(milliseconds: 40));
        if (!mounted) return;
        auth = ref.read(authProvider);
        if (auth.isInitialized) break;
      }
    }
    if (!mounted) return;
    if (auth.isAuthenticated) {
      // A Stripe success/cancel redirect reloads the web app at
      // /app/#/payment-result?... — keep that deep link instead of dropping
      // the patient on the dashboard before the result is verified.
      context.go(_paymentReturnLocation() ?? '/dashboard');
    } else {
      if (!kIsWeb) {
        context.go('/login');
      } else {
        context.go('/landing');
      }
    }
  }

  String? _paymentReturnLocation() {
    if (!kIsWeb) return null;
    final base = Uri.base;
    Map<String, String> query = base.queryParameters;
    var path = base.path;
    if (base.fragment.isNotEmpty) {
      final fragment = base.fragment;
      final split = fragment.split('?');
      path = split.first;
      if (split.length > 1) {
        query = {...query, ...Uri.splitQueryString(split[1])};
      }
    }
    if (!path.contains('payment-result') &&
        query['status'] != 'success' &&
        query['status'] != 'cancelled') {
      return null;
    }
    final encoded = Uri(
      queryParameters: {
        if (query['session_id']?.isNotEmpty == true)
          'session_id': query['session_id']!,
        if (query['appointment_id']?.isNotEmpty == true)
          'appointment_id': query['appointment_id']!,
        if (query['status']?.isNotEmpty == true) 'status': query['status']!,
      },
    ).query;
    return '/payment-result${encoded.isEmpty ? '' : '?$encoded'}';
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.of(context).platformBrightness == Brightness.dark);
    final isAr = ref.watch(isArabicProvider);

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF04070D)
          : const Color(0xFFF8FAFC),
      body: GestureDetector(
        onTap: _navigate,
        behavior: HitTestBehavior.opaque,
        child: Container(
          decoration: BoxDecoration(
            gradient: isDark
                ? const RadialGradient(
                    center: Alignment(0.0, -0.2),
                    radius: 1.3,
                    colors: [
                      Color(0xFF0F223D),
                      Color(0xFF070F1C),
                      Color(0xFF04070D),
                    ],
                  )
                : const RadialGradient(
                    center: Alignment(0.0, -0.2),
                    radius: 1.3,
                    colors: [
                      Color(0xFFFFFFFF),
                      Color(0xFFF0FDFA),
                      Color(0xFFF1F5F9),
                    ],
                  ),
          ),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  // 1. Subtle central ambient medical aura
                  Positioned(
                    child: Opacity(
                      opacity: _fadeAnimation.value,
                      child: Container(
                        width: 320,
                        height: 320,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              const Color(
                                0xFF0D9488,
                              ).withOpacity(isDark ? 0.22 : 0.12),
                              const Color(
                                0xFF0284C7,
                              ).withOpacity(isDark ? 0.12 : 0.06),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.50, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 2. Centered Official Logo Lockup
                  Center(
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: ScaleTransition(
                        scale: _scaleAnimation,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 26,
                            vertical: 22,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF0C182C).withOpacity(0.85)
                                : Colors.white.withOpacity(0.92),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: isDark
                                  ? Colors.white.withOpacity(0.12)
                                  : const Color(0xFFE2E8F0),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: isDark
                                    ? Colors.black.withOpacity(0.40)
                                    : const Color(0x120F172A),
                                blurRadius: 32,
                                offset: const Offset(0, 8),
                              ),
                              if (isDark)
                                BoxShadow(
                                  color: const Color(
                                    0xFF0D9488,
                                  ).withOpacity(0.20),
                                  blurRadius: 24,
                                  spreadRadius: -4,
                                ),
                            ],
                          ),
                          child: PulseOpsLogo(
                            size: 46,
                            showText: true,
                            isDark: isDark,
                            subtitle: isAr
                                ? 'منظومة الرعاية الصحية الذكية'
                                : 'Smart Healthcare OS',
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 3. Hairline Progress Bar & Clinical Cloud Sync Note
                  Positioned(
                    bottom: 54,
                    left: 50,
                    right: 50,
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Container(
                              height: 3,
                              color: isDark
                                  ? Colors.white.withOpacity(0.08)
                                  : const Color(0xFFE2E8F0),
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: FractionallySizedBox(
                                  widthFactor: _progressAnimation.value.clamp(
                                    0.0,
                                    1.0,
                                  ),
                                  child: Container(
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Color(0xFF0284C7),
                                          Color(0xFF0D9488),
                                          Color(0xFF34D399),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            isAr
                                ? 'جاري الاتصال بالشبكة الطبية السحابية...'
                                : 'Connecting to Clinical Cloud Mesh...',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Colors.white54
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Reusable PulseOps Branded Loading Splash to replace raw circular spinners
class PulseOpsSplashLoader extends StatelessWidget {
  final double size;
  final bool? isDark;
  final String? message;

  const PulseOpsSplashLoader({
    super.key,
    this.size = 38,
    this.isDark,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveDark =
        isDark ?? Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: effectiveDark ? const Color(0xFF0C182C) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: effectiveDark
                    ? Colors.white.withOpacity(0.12)
                    : const Color(0xFFE2E8F0),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(effectiveDark ? 0.35 : 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: PulseOpsMark(size: size, withGlow: true),
          ),
          if (message != null) ...[
            const SizedBox(height: 14),
            Text(
              message!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: effectiveDark ? Colors.white70 : const Color(0xFF475569),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
