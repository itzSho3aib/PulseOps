import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/services/update_service.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/widgets/pulse_badge.dart';
import '../../../core/widgets/pulse_bounce.dart';
import '../../../core/utils/downloader.dart';
import '../../../core/widgets/pulseops_logo.dart';
import '../../auth/providers/auth_provider.dart';
import '../../settings/widgets/update_prompt_dialog.dart';

class LandingScreen extends ConsumerStatefulWidget {
  const LandingScreen({super.key});

  @override
  ConsumerState<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends ConsumerState<LandingScreen> {
  int _selectedRoleIndex = 0;
  final Set<int> _openFaqIndexes = {0};

  final ScrollController _scrollController = ScrollController();
  final GlobalKey _featuresKey = GlobalKey();
  final GlobalKey _rolesKey = GlobalKey();
  final GlobalKey _howItWorksKey = GlobalKey();
  final GlobalKey _downloadsKey = GlobalKey();
  final GlobalKey _faqKey = GlobalKey();

  void _scrollToKey(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  static void _triggerDownload(
    BuildContext context,
    String downloadUrl,
    String fileName,
  ) {
    String targetUrl = downloadUrl;
    if (!targetUrl.startsWith('http://') && !targetUrl.startsWith('https://')) {
      final origin = Uri.base.origin;
      if (origin.isNotEmpty && origin != 'null') {
        targetUrl = '$origin$downloadUrl';
      }
    }

    try {
      triggerFileDownload(targetUrl, fileName);
    } catch (_) {
      launchUrl(Uri.parse(targetUrl), mode: LaunchMode.externalApplication);
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                LucideIcons.downloadCloud,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(child: Text('جاري بدء تنزيل التطبيق إلى جهازك...')),
            ],
          ),
          backgroundColor: AppColors.teal,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 6),
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await ref.read(updateProvider.notifier).checkForUpdates();
      if (!mounted) return;
      await maybeShowUpdatePrompt(context, ref);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = ref.watch(authProvider);
    final isAuth = auth.isAuthenticated;
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 960;
    final isTablet = screenWidth >= 640 && screenWidth < 960;
    final isMobile = screenWidth < 640;
    final cacheBuster = DateTime.now().millisecondsSinceEpoch;

    final bgColor = isDark ? const Color(0xFF000000) : const Color(0xFFF2F8FE);
    final cardBg = isDark ? const Color(0xFF0D0D0D) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final mutedText = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF475569);
    final borderColor = isDark
        ? const Color(0x26FFFFFF)
        : const Color(0xFFDCEAF7);
    final primaryBtnBg = AppColors.teal;
    const primaryBtnFg = Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      body: CustomScrollView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(),
        slivers: [
          // 1. Sleek Floating Header
          SliverAppBar(
            floating: true,
            pinned: true,
            elevation: 0,
            scrolledUnderElevation: 2,
            backgroundColor: (isDark ? const Color(0xFF000000) : Colors.white)
                .withValues(alpha: 0.94),
            toolbarHeight: 64,
            titleSpacing: isMobile ? 8 : 16,
            title: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: isMobile ? 130 : 220),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: PulseOpsLogo(
                  size: isMobile ? 26 : 32,
                  showText: true,
                  isDark: isDark,
                  subtitle: screenWidth >= 640 ? null : '',
                ),
              ),
            ),
            actions: [
              if (isDesktop) ...[
                TextButton(
                  onPressed: () => _scrollToKey(_featuresKey),
                  child: Text(
                    isAr ? 'المميزات' : 'Features',
                    style: TextStyle(
                      color: mutedText,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _scrollToKey(_rolesKey),
                  child: Text(
                    isAr ? 'لمن صُمم التطبيق؟' : 'Who It Is For',
                    style: TextStyle(
                      color: mutedText,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _scrollToKey(_howItWorksKey),
                  child: Text(
                    isAr ? 'كيف يعمل؟' : 'How It Works',
                    style: TextStyle(
                      color: mutedText,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _scrollToKey(_downloadsKey),
                  child: Text(
                    isAr ? 'تحميل التطبيق' : 'Get The App',
                    style: TextStyle(
                      color: mutedText,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _scrollToKey(_faqKey),
                  child: Text(
                    isAr ? 'الأسئلة الشائعة' : 'FAQ',
                    style: TextStyle(
                      color: mutedText,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],

              // Theme Toggle
              PulseBounce(
                child: IconButton(
                  onPressed: () =>
                      ref.read(themeModeProvider.notifier).toggleTheme(),
                  icon: Icon(
                    isDark ? LucideIcons.sun : LucideIcons.moon,
                    size: 19,
                    color: isDark
                        ? const Color(0xFFFCD34D)
                        : AppColors.teal,
                  ),
                  tooltip: isDark ? 'الوضع النهاري' : 'الوضع الليلي',
                ),
              ),

              // Language Switcher
              PulseBounce(
                child: IconButton(
                  onPressed: () =>
                      ref.read(localeProvider.notifier).toggleLanguage(),
                  icon: Icon(
                    LucideIcons.globe,
                    size: 19,
                    color: isDark ? Colors.white : AppColors.teal,
                  ),
                  tooltip: isAr ? 'Switch to English' : 'التحويل للعربية',
                ),
              ),
              const SizedBox(width: 4),

              // Emergency SOS Quick Button
              PulseBounce(
                child: InkWell(
                  onTap: () => context.push('/emergency'),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: const Color(0xFFEF4444).withOpacity(0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          LucideIcons.phoneCall,
                          size: 13,
                          color: Color(0xFFEF4444),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isAr ? 'طوارئ' : 'SOS',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFEF4444),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),

              // Auth Actions
              if (isAuth) ...[
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: primaryBtnBg,
                    foregroundColor: primaryBtnFg,
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 10 : 16,
                      vertical: 9,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () => context.go('/dashboard'),
                  icon: const Icon(LucideIcons.layoutDashboard, size: 16),
                  label: Text(
                    isAr ? 'التطبيق' : 'App',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ] else ...[
                if (!isMobile) ...[
                  TextButton(
                    onPressed: () => context.go('/login'),
                    child: Text(
                      isAr ? 'تسجيل الدخول' : 'Sign In',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: textColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: primaryBtnBg,
                    foregroundColor: primaryBtnFg,
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 12 : 18,
                      vertical: 9,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () => context.go('/login'),
                  child: Text(
                    isAr ? 'دخول' : 'Sign In',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
              SizedBox(width: isMobile ? 8 : 14),
            ],
          ),

          // 2. Commercial Hero Section
          SliverToBoxAdapter(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [
                          const Color(0xFF0D0D0D),
                          bgColor,
                        ]
                      : [
                          const Color(0xFFE4F2FD),
                          bgColor,
                        ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 48 : (isTablet ? 24 : 16),
                vertical: isDesktop ? 56 : 34,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: isDesktop
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 6,
                              child: _buildHeroText(
                                context,
                                isAr,
                                isDark,
                                isAuth,
                                textColor,
                                mutedText,
                                primaryBtnBg,
                              ),
                            ),
                            const SizedBox(width: 44),
                            Expanded(
                              flex: 5,
                              child: _buildHeroProductShowcase(
                                context,
                                isAr,
                                isDark,
                                cardBg,
                                textColor,
                                mutedText,
                                borderColor,
                              ),
                            ),
                          ],
                        )
                      : Column(
                          children: [
                            _buildHeroText(
                              context,
                              isAr,
                              isDark,
                              isAuth,
                              textColor,
                              mutedText,
                              primaryBtnBg,
                            ),
                            const SizedBox(height: 32),
                            _buildHeroProductShowcase(
                              context,
                              isAr,
                              isDark,
                              cardBg,
                              textColor,
                              mutedText,
                              borderColor,
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),

          // 3. Stats & Customer Value Highlights
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 48 : (isTablet ? 24 : 16),
                vertical: 12,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 22,
                    ),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: borderColor),
                      boxShadow: [
                        BoxShadow(
                          color: (isDark ? Colors.black : const Color(0xFF2A6FA8)).withValues(
                            alpha: isDark ? 0.35 : 0.08,
                          ),
                          blurRadius: 28,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Wrap(
                      spacing: 24,
                      runSpacing: 18,
                      alignment: WrapAlignment.spaceAround,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _buildStatItem(
                          isAr ? 'حجز فوري وتتبع حي' : 'Instant & Live',
                          isAr
                              ? 'احجز موعدك وتتبع دورك خطوة بخطوة من هاتفك'
                              : 'Book visits & follow your queue live from anywhere',
                          LucideIcons.clock,
                          AppColors.teal,
                          textColor,
                          mutedText,
                        ),
                        _buildStatItem(
                          isAr ? 'استشارات أونلاين' : 'Online Consultations',
                          isAr
                              ? 'تواصل مع طبيبك واستلم روشتتك الطبية فوراً'
                              : 'Chat with top doctors & get digital prescriptions',
                          LucideIcons.messagesSquare,
                          AppColors.emerald,
                          textColor,
                          mutedText,
                        ),
                        _buildStatItem(
                          isAr ? 'دفع إلكتروني آمن' : 'Flexible Payments',
                          isAr
                              ? 'سدد بالبطاقات، ميزة، المحافظ الإلكترونية، أو فوري'
                        : 'Pay with Bank Cards, Meeza, E-Wallets, or Reception',
                          LucideIcons.creditCard,
                          AppColors.indigo,
                          textColor,
                          mutedText,
                        ),
                        _buildStatItem(
                          isAr ? 'منظومة رعاية متكاملة' : 'Complete Care',
                          isAr
                              ? 'تجربة سلسة تجمع المريض والطبيب وإدارة المستشفى'
                              : 'Seamless experience for patients, doctors & clinics',
                          LucideIcons.heartHandshake,
                          AppColors.amber,
                          textColor,
                          mutedText,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 4. Interactive Audience & Role Showcase
          SliverToBoxAdapter(
            key: _rolesKey,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 48 : (isTablet ? 24 : 16),
                vertical: 48,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    children: [
                      PulseBadge(
                        label: isAr
                            ? 'مصمم خصيصاً لكل فئة'
                            : 'Tailored For Every Healthcare User',
                        variant: PulseBadgeVariant.cyan,
                        fontSize: 11.5,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isAr
                            ? 'كيف يخدم PulseOps كل فرد في المنظومة الصحية؟'
                            : 'How PulseOps Empowers Every Role',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: isDesktop ? 28 : 22,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isAr
                            ? 'اختر الفئة للاطلاع على المزايا والتجربة المصممة خصيصاً لها'
                            : 'Select any role below to explore its tailored benefits and workflow',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: mutedText),
                      ),
                      const SizedBox(height: 26),

                      // Role Selector Tabs
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildRoleTab(
                              0,
                              isAr ? 'المرضى والمراجعين' : 'Patients & Families',
                              LucideIcons.user,
                              isDark,
                            ),
                            const SizedBox(width: 10),
                            _buildRoleTab(
                              1,
                              isAr ? 'الأطباء والعيادات' : 'Doctors & Clinics',
                              LucideIcons.stethoscope,
                              isDark,
                            ),
                            const SizedBox(width: 10),
                            _buildRoleTab(
                              2,
                              isAr ? 'التمريض والاستقبال' : 'Nursing & Reception',
                              LucideIcons.clipboardCheck,
                              isDark,
                            ),
                            const SizedBox(width: 10),
                            _buildRoleTab(
                              3,
                              isAr ? 'إدارة المستشفيات' : 'Hospital Management',
                              LucideIcons.building2,
                              isDark,
                            ),
                            const SizedBox(width: 10),
                            _buildRoleTab(
                              4,
                              isAr ? 'المساعد الطبي الذكي' : 'PulseOps AI Assistant',
                              LucideIcons.sparkles,
                              isDark,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),

                      // Role Content Showcase Card
                      _buildRoleContentCard(
                        context,
                        isAr,
                        isDark,
                        cardBg,
                        textColor,
                        mutedText,
                        borderColor,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 5. How It Works (3 Simple Steps)
          SliverToBoxAdapter(
            key: _howItWorksKey,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 48 : (isTablet ? 24 : 16),
                vertical: 38,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    children: [
                      PulseBadge(
                        label: isAr ? 'بساطة وسرعة فائقة' : 'Fast & Effortless',
                        variant: PulseBadgeVariant.success,
                        fontSize: 11.5,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isAr
                            ? 'كيف تبدأ رحلتك في 3 خطوات بسيطة؟'
                            : 'Start Your Visit in 3 Simple Steps',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: isDesktop ? 28 : 22,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isAr
                            ? 'من حجز الموعد وحتى الانتهاء من الزيارة، كل شيء يتم بسلاسة وراحة تامة'
                            : 'From instant booking to the end of your visit, everything flows seamlessly',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: mutedText),
                      ),
                      const SizedBox(height: 34),

                      Wrap(
                        spacing: 20,
                        runSpacing: 20,
                        alignment: WrapAlignment.center,
                        children: [
                          _buildStepCard(
                            stepNumber: '01',
                            title: isAr
                                ? 'اختر الطبيب واحجز موعدك'
                                : 'Choose Doctor & Book',
                            description: isAr
                                ? 'تصفح قائمة الأطباء والتخصصات، واختر الموعد الأنسب لك في ثوانٍ معدودة دون أي تعقيد.'
                                : 'Browse doctor profiles, specialties, and available slots to book your visit in seconds.',
                            icon: LucideIcons.calendarCheck,
                            accentColor: AppColors.teal,
                            isDark: isDark,
                            cardBg: cardBg,
                            textColor: textColor,
                            mutedText: mutedText,
                            borderColor: borderColor,
                          ),
                          _buildStepCard(
                            stepNumber: '02',
                            title: isAr
                                ? 'أكّد الدفع واستلم تذكرتك الرقمية'
                                : 'Confirm & Get Digital Pass',
                            description: isAr
                                ? 'سدد رسوم الكشف بأسهل وسيلة تناسبك واستلم تذكرة مرور ذكية مع رمز QR فوراً على هاتفك.'
                                : 'Pay with your preferred payment method and instantly receive your smart QR visit pass.',
                            icon: LucideIcons.creditCard,
                            accentColor: AppColors.emerald,
                            isDark: isDark,
                            cardBg: cardBg,
                            textColor: textColor,
                            mutedText: mutedText,
                            borderColor: borderColor,
                          ),
                          _buildStepCard(
                            stepNumber: '03',
                            title: isAr
                                ? 'تفضّل بزيارة هادئة بدون طوابير'
                                : 'Enjoy a Queue-Free Visit',
                            description: isAr
                                ? 'امسح رمزك الرقمي عند الوصول، وتتبع دورك مباشرة من هاتفك وأنت مرتاح حتى وقت دخولك للعيادة.'
                                : 'Scan your QR at arrival, track your queue turn live, and walk in right on time.',
                            icon: LucideIcons.qrCode,
                            accentColor: AppColors.indigo,
                            isDark: isDark,
                            cardBg: cardBg,
                            textColor: textColor,
                            mutedText: mutedText,
                            borderColor: borderColor,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 6. Device Availability & Download Section (Clean, Consumer-Grade)
          SliverToBoxAdapter(
            key: _downloadsKey,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 48 : (isTablet ? 24 : 16),
                vertical: 40,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    children: [
                      PulseBadge(
                        label: isAr
                            ? 'متاح على جميع أجهزتك المفضلة'
                            : 'Available Everywhere You Need It',
                        variant: PulseBadgeVariant.cyan,
                        fontSize: 11.5,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isAr
                            ? 'تجربة رعاية صحية متصلة بين يديك دائماً'
                            : 'Connected Healthcare, Any Device',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: isDesktop ? 28 : 22,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isAr
                            ? 'استمتع بتجربة PulseOps السلسة عبر هاتفك الذكي، جهاز الكمبيوتر في العيادة، أو مباشرة عبر الويب'
                            : 'Access PulseOps on your mobile phone, clinic workstation, or directly through your web browser',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: mutedText),
                      ),
                      const SizedBox(height: 32),

                      Wrap(
                        spacing: 24,
                        runSpacing: 20,
                        alignment: WrapAlignment.center,
                        children: [
                          _buildDownloadCard(
                            context: context,
                            title: isAr
                                ? 'تطبيق الهواتف الذكية'
                                : 'Mobile App',
                            badge: isAr ? 'هواتف أندرويد' : 'Android Mobile',
                            icon: LucideIcons.smartphone,
                            description: isAr
                                ? 'التطبيق المثالي للمرضى والأطباء لمتابعة المواعيد، تتبع الطابور الحي، والاستشارات الأونلاين أينما كنت.'
                                : 'The ideal companion for patients and doctors to manage visits, follow live queue turns, and consult on the go.',
                            features: isAr
                                ? [
                                    'تنبيهات فورية عند اقتراب دورك في العيادة',
                                    'رمز الحضور الرقمي متاح دائماً بدون إنترنت',
                                    'محادثات استشارة مباشرة مع الأطباء والروشتة الرقمية',
                                  ]
                                : [
                                    'Instant alerts when your turn is approaching',
                                    'Digital arrival QR pass readily available',
                                    'Direct online doctor chat with digital prescriptions',
                                  ],
                            buttonText: isAr
                                ? 'تحميل تطبيق الهاتف'
                                : 'Download Mobile App',
                            downloadUrl: '/PulseOps.apk?v=$cacheBuster',
                            fileName: 'PulseOps.apk',
                            accentColor: AppColors.emerald,
                            isDark: isDark,
                            cardBg: cardBg,
                            textColor: textColor,
                            mutedText: mutedText,
                          ),
                          _buildDownloadCard(
                            context: context,
                            title: isAr
                                ? 'نسخة أجهزة المكاتب والعيادات'
                                : 'Workstation & Clinic App',
                            badge: isAr ? 'أجهزة ويندوز' : 'Windows PC',
                            icon: LucideIcons.monitor,
                            description: isAr
                                ? 'النسخة المخصصة لمكاتب الاستقبال، شاشات الأطباء، ومحطات إدارة المستشفيات لأداء فائق السرعة.'
                                : 'Built specifically for clinic desks, reception counters, and hospital operations stations.',
                            features: isAr
                                ? [
                                    'لوحة استدعاء سريعة لإدارة مراجعي اليوم بنقرة واحدة',
                                    'مسح سريع لتذاكر المراجعين وتسجيل الوصول الفوري',
                                    'رؤية تشغيلية شاملة لكفاءة العيادات والأقسام',
                                  ]
                                : [
                                    'One-click patient recall for quiet clinic flow',
                                    'Instant visitor check-in and queue activation',
                                    'Comprehensive operational visibility across departments',
                                  ],
                            buttonText: isAr
                                ? 'تحميل نسخة الكمبيوتر'
                                : 'Download Desktop App',
                            downloadUrl: '/PulseOps.exe?v=$cacheBuster',
                            fileName: 'PulseOps.exe',
                            accentColor: AppColors.teal,
                            isDark: isDark,
                            cardBg: cardBg,
                            textColor: textColor,
                            mutedText: mutedText,
                          ),
                          _buildDownloadCard(
                            context: context,
                            title: isAr
                                ? 'بوابة الويب الفورية'
                                : 'Instant Web Portal',
                            badge: isAr ? 'يعمل على أي متصفح' : 'Any Browser',
                            icon: LucideIcons.globe,
                            description: isAr
                                ? 'لا تحتاج لتثبيت أي شيء! ادخل مباشرة من أي هاتف أو كمبيوتر عبر متصفحك المفضل واستمتع بكامل المزايا.'
                                : 'Zero installation needed. Access your appointments and consultations directly from any web browser.',
                            features: isAr
                                ? [
                                    'وصول فوري من أي جهاز دون الحاجة للتنزيل',
                                    'تحديث مستمر وتلقائي لأحدث المزايا دائماً',
                                    'متوافق مع جميع الهواتف الذكية والأجهزة اللوحية',
                                  ]
                                : [
                                    'Instant access from any device with zero downloads',
                                    'Always up to date with newest features',
                                    'Fully responsive on tablets, laptops, and phones',
                                  ],
                            buttonText: isAr
                                ? 'فتح المنصة مباشرة'
                                : 'Launch Web Portal',
                            downloadUrl: '/login',
                            fileName: 'web',
                            accentColor: AppColors.indigo,
                            isDark: isDark,
                            cardBg: cardBg,
                            textColor: textColor,
                            mutedText: mutedText,
                            isRouteLaunch: true,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 7. Interactive Feature Bento Grid
          SliverToBoxAdapter(
            key: _featuresKey,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 48 : (isTablet ? 24 : 16),
                vertical: 38,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    children: [
                      Text(
                        isAr
                            ? 'كل ما تحتاجه لتجربة صحية متطورة'
                            : 'Everything Needed for Modern Healthcare',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: isDesktop ? 26 : 20,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        alignment: WrapAlignment.center,
                        children: [
                          _buildFeaturePill(
                            icon: LucideIcons.qrCode,
                            title: isAr
                                ? 'تذكرة حضور ذكية وتتبع حي'
                                : 'Smart Pass & Live Queue',
                            desc: isAr
                                ? 'تصلك تذكرتك الرقمية فور الحجز وتتأكد بمسح الرمز عند وصولك دون الوقوف في طابور.'
                                : 'Receive your digital pass instantly and track your waiting time from your phone.',
                            isDark: isDark,
                            cardBg: cardBg,
                            textColor: textColor,
                            mutedText: mutedText,
                            borderColor: borderColor,
                          ),
                          _buildFeaturePill(
                            icon: LucideIcons.messagesSquare,
                            title: isAr
                                ? 'استشارات طبية عن بعد'
                                : 'Online Medical Consultations',
                            desc: isAr
                                ? 'تواصل مع طبيبك صوتاً وكتابة من منزلك واستلم تقاريرك الطبية والروشتة فورياً.'
                                : 'Chat with your physician remotely and receive official digital prescriptions.',
                            isDark: isDark,
                            cardBg: cardBg,
                            textColor: textColor,
                            mutedText: mutedText,
                            borderColor: borderColor,
                          ),
                          _buildFeaturePill(
                            icon: LucideIcons.creditCard,
                            title: isAr
                                ? 'دفع إلكتروني آمن ومحفظة مرنة'
                                : 'Secure Payments & Wallet',
                            desc: isAr
                                ? 'خيارات سداد متعددة تشمل البطاقات البنكية، ميزة، المحافظ الإلكترونية، أو فوري مع استرداد سلس.'
                                : 'Convenient payments via cards, mobile wallets, or cash points with easy refund policies.',
                            isDark: isDark,
                            cardBg: cardBg,
                            textColor: textColor,
                            mutedText: mutedText,
                            borderColor: borderColor,
                          ),
                          _buildFeaturePill(
                            icon: LucideIcons.stethoscope,
                            title: isAr
                                ? 'تنظيم متكامل للعيادات'
                                : 'Organized Clinic Flow',
                            desc: isAr
                                ? 'شاشة هادئة للأطباء لاستدعاء المرضى بنقرة واحدة وتدوين الملاحظات الطبية بسلاسة.'
                                : 'Clean console for clinicians to call patients quietly and update medical records.',
                            isDark: isDark,
                            cardBg: cardBg,
                            textColor: textColor,
                            mutedText: mutedText,
                            borderColor: borderColor,
                          ),
                          _buildFeaturePill(
                            icon: LucideIcons.building2,
                            title: isAr
                                ? 'إدارة ذكية للمرافق الطبية'
                                : 'Hospital Operations Management',
                            desc: isAr
                                ? 'متابعة حركة المراجعين وأوقات الخدمة في كل قسم لرفع كفاءة المنشأة ورضا المرضى.'
                                : 'Real-time overview of patient flow and waiting times to maximize operational excellence.',
                            isDark: isDark,
                            cardBg: cardBg,
                            textColor: textColor,
                            mutedText: mutedText,
                            borderColor: borderColor,
                          ),
                          _buildFeaturePill(
                            icon: LucideIcons.sparkles,
                            title: isAr
                                ? 'مساعد ذكي على مدار 24 ساعة'
                                : '24/7 Smart Clinical Assistant',
                            desc: isAr
                                ? 'إرشاد فوري لتحديد التخصص الأنسب وتوجيهك داخل مبنى المستشفى بكل هدوء.'
                                : 'Helpful guidance on selecting specialties and directions inside the hospital.',
                            isDark: isDark,
                            cardBg: cardBg,
                            textColor: textColor,
                            mutedText: mutedText,
                            borderColor: borderColor,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 8. FAQ Section
          SliverToBoxAdapter(
            key: _faqKey,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 48 : (isTablet ? 24 : 16),
                vertical: 38,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 860),
                  child: Column(
                    children: [
                      PulseBadge(
                        label: isAr ? 'إجابات واضحة' : 'FAQ',
                        variant: PulseBadgeVariant.success,
                        fontSize: 11.5,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isAr ? 'الأسئلة الشائعة' : 'Frequently Asked Questions',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: isDesktop ? 26 : 20,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 28),
                      _buildFaqItem(
                        index: 0,
                        question: isAr
                            ? 'كيف يساعدني PulseOps على تجنب الانتظار في المستشفى؟'
                            : 'How does PulseOps help me skip long waiting times?',
                        answer: isAr
                            ? 'عند حجز موعدك، يُصدر التطبيق تذكرة رقمية برقم دورك وموعده التقريبي. عند وصولك للمستشفى، امسح رمز QR في الاستقبال لتأكيد حضورك، ثم يمكنك الجلوس في أي مكان تفضله؛ سيرسل لك التطبيق إشعاراً صوتياً وتنبيهياً على هاتفك عندما يقترب دورك بالدخول للطبيب.'
                            : 'When you book a visit, PulseOps issues a digital queue pass with your turn number and estimated time. Upon arrival, scan your QR at reception to activate your spot. The app then sends notifications directly to your phone as your turn approaches.',
                        isDark: isDark,
                        cardBg: cardBg,
                        textColor: textColor,
                        mutedText: mutedText,
                        borderColor: borderColor,
                      ),
                      _buildFaqItem(
                        index: 1,
                        question: isAr
                            ? 'ما هي طرق الدفع المتاحة لحجز المواعيد والاستشارات؟'
                            : 'What payment methods can I use for visits and consultations?',
                        answer: isAr
                          ? 'يمكنك الدفع عبر الوسائل الـ 4 المعتمدة: البطاقات البنكية، بطاقة ميزة، المحافظ الإلكترونية (فودافون كاش وغيرها)، رصيد محفظة التطبيق، أو عند شباك الاستقبال بالعيادة.'
                          : 'You can pay using our 4 approved methods: Bank Cards, Meeza, Mobile Wallets (Vodafone Cash, etc.), In-App Wallet balance, or directly at clinic reception.',
                        isDark: isDark,
                        cardBg: cardBg,
                        textColor: textColor,
                        mutedText: mutedText,
                        borderColor: borderColor,
                      ),
                      _buildFaqItem(
                        index: 2,
                        question: isAr
                            ? 'هل يمكنني إلغاء الموعد واسترداد المبلغ في حال طرأ ظرف؟'
                            : 'Can I cancel an appointment and get a refund?',
                        answer: isAr
                            ? 'نعم بكل تأكيد. يمكنك إلغاء موعدك بسهولة من شاشة مواعيدي في التطبيق، ويوفر لك التطبيق خيار استرداد المبلغ فوراً إلى محفظتك داخل التطبيق لاستخدامه في أي وقت، أو طلب استرداده إلى حسابك البنكي.'
                            : 'Yes. You can cancel your appointment anytime from the app. You can choose an instant refund back to your in-app wallet for future visits or request a refund to your bank account.',
                        isDark: isDark,
                        cardBg: cardBg,
                        textColor: textColor,
                        mutedText: mutedText,
                        borderColor: borderColor,
                      ),
                      _buildFaqItem(
                        index: 3,
                        question: isAr
                            ? 'كيف يستفيد الطبيب والعيادة من استخدام المنظومة؟'
                            : 'How do doctors and clinics benefit from using PulseOps?',
                        answer: isAr
                            ? 'يحصل الطبيب على لوحة تحكم ذكية وبسيطة توضح له مواعيد اليوم، وتتيح له استدعاء المريض التالي بنقرة واحدة دون إحداث فوضى في الممرات. كما تتيح له تقديم استشارات أونلاين لمرضاه وكتابة الروشتات الرقمية والاطلاع على الملف الصحي للمريض.'
                            : 'Doctors gain a calm, organized workspace showing the day’s scheduled patients, enabling 1-click patient calling, online consultations, and access to the patient medical history before they enter the room.',
                        isDark: isDark,
                        cardBg: cardBg,
                        textColor: textColor,
                        mutedText: mutedText,
                        borderColor: borderColor,
                      ),
                      _buildFaqItem(
                        index: 4,
                        question: isAr
                            ? 'كيف يمكن للمستشفيات والمراكز الطبية الانضمام للمنظومة؟'
                            : 'How can hospitals and medical centers join PulseOps?',
                        answer: isAr
                            ? 'يمكن للمستشفيات والمجمعات الطبية تسجيل منشآتها وإضافة أقسامها وعياداتها الطبية وتحديد أسعار الكشف وأطبائها بكل سهولة من خلال لوحة إدارة النظام المتكاملة، لتبدأ فوراً في تقديم تجربة رقمية راقية لمراجعيها.'
                            : 'Healthcare institutions can quickly register their facilities, departments, and doctors through the central administration portal to deliver a top-tier modern patient journey.',
                        isDark: isDark,
                        cardBg: cardBg,
                        textColor: textColor,
                        mutedText: mutedText,
                        borderColor: borderColor,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 9. Bottom Commercial Banner
          SliverToBoxAdapter(
            child: Container(
              margin: EdgeInsets.symmetric(
                horizontal: isDesktop ? 48 : (isTablet ? 24 : 16),
                vertical: 32,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 42),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF06283D),
                    Color(0xFF0A3A6B),
                    Color(0xFF0A84FF),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: (isDark ? Colors.black : AppColors.teal).withValues(
                      alpha: isDark ? 0.45 : 0.18,
                    ),
                    blurRadius: 35,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    isAr
                        ? 'جاهز لتجربة رعاية صحية ذكية ومريحة بدون انتظار؟'
                        : 'Ready for a smarter, queue-free healthcare experience?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: isDesktop ? 28 : 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isAr
                        ? 'احجز موعدك أو استشارتك الأونلاين في ثوانٍ، تتبع دورك مباشرة من هاتفك، واستمتع بتجربة علاجية متطورة تلبي جميع تطلعاتك.'
                        : 'Book your appointment or online consultation in seconds, track your queue turn live, and experience healthcare without the hassle.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: Colors.white.withValues(alpha: 0.82),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 14,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0F172A),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 26,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        onPressed: () => context.go('/login'),
                        icon: const Icon(LucideIcons.sparkles, size: 17),
                        label: Text(
                          isAr
                              ? 'ابدأ تجربتك الآن مجاناً'
                              : 'Start Your Experience Free',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                        onPressed: () => _scrollToKey(_downloadsKey),
                        icon: const Icon(LucideIcons.download, size: 17),
                        label: Text(
                          isAr ? 'تحميل التطبيق لجميع الأجهزة' : 'Download Apps',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // 10. Footer
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 28, top: 12),
              child: Center(
                child: Text(
                  isAr
                      ? '© 2026 PulseOps • المنظومة الرائدة لتشغيل العيادات والمستشفيات الذكية'
                      : '© 2026 PulseOps • The Leading Platform for Smart Healthcare Operations',
                  style: TextStyle(fontSize: 12, color: mutedText),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Hero Text
  Widget _buildHeroText(
    BuildContext context,
    bool isAr,
    bool isDark,
    bool isAuth,
    Color textColor,
    Color mutedText,
    Color primaryBtnBg,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PulseBadge(
          label: isAr
              ? 'رعاية صحية ذكية • زيارات بلا انتظار'
              : 'Smart healthcare • Queue-free visits',
          variant: PulseBadgeVariant.cyan,
          fontSize: 11.5,
        ),
        const SizedBox(height: 16),
        Text(
          isAr
              ? 'رعايتك الصحية أصبحت أسهل،\nأسرع، وبدون أي انتظار.'
              : 'Healthcare Made Simple,\nFast & Completely Queue-Free.',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w700,
            height: 1.25,
            color: textColor,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          isAr
              ? 'وداعاً لغرف الانتظار المزدحمة والروتين المرهق. منصة متكاملة تجمع المرضى بنخبة الأطباء والمستشفيات: احجز موعدك في ثوانٍ، تتبع دورك مباشرة من هاتفك، وتواصل مع طبيبك عبر استشارات أونلاين فورية ودفع إلكتروني آمن.'
              : 'Say goodbye to crowded waiting rooms and paperwork. A unified platform connecting patients with top doctors and clinics: book in seconds, track your queue live from your phone, and enjoy instant online consultations with secure payments.',
          style: TextStyle(fontSize: 14, height: 1.65, color: mutedText),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: primaryBtnBg,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              onPressed: () => context.go(isAuth ? '/dashboard' : '/login'),
              icon: Icon(
                isAuth ? LucideIcons.layoutDashboard : LucideIcons.sparkles,
                size: 17,
              ),
              label: Text(
                isAuth
                    ? (isAr ? 'فتح لوحة التحكم' : 'Open Dashboard')
                    : (isAr ? 'جرّب التطبيق الآن مجاناً' : 'Try The App Now Free'),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: textColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                side: BorderSide(
                  color: isDark ? const Color(0x26FFFFFF) : AppColors.teal.withValues(alpha: 0.28),
                ),
              ),
              onPressed: () => _scrollToKey(_rolesKey),
              icon: const Icon(LucideIcons.compass, size: 17),
              label: Text(
                isAr ? 'استكشف المزايا لجميع الفئات' : 'Explore All Features',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Hero Product Showcase Preview Card
  Widget _buildHeroProductShowcase(
    BuildContext context,
    bool isAr,
    bool isDark,
    Color cardBg,
    Color textColor,
    Color mutedText,
    Color borderColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: (isDark ? AppColors.teal : AppColors.teal)
              .withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : const Color(0xFF2A6FA8)).withValues(
              alpha: isDark ? 0.35 : 0.09,
            ),
            blurRadius: 32,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const PulseOpsMark(size: 26),
                  const SizedBox(width: 8),
                  Text(
                    isAr ? 'تذكرة الحضور الذكية' : 'Smart Live Pass',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: textColor,
                    ),
                  ),
                ],
              ),
              PulseBadge(
                label: isAr ? 'أنت التالي في العيادة' : 'Up Next',
                variant: PulseBadgeVariant.success,
                fontSize: 10,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Simulated Ticket Pass
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF141414), const Color(0xFF0A0A0A)]
                    : [const Color(0xFFF0F7FF), const Color(0xFFE5F1FC)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: (isDark ? AppColors.cyanLight : AppColors.teal)
                    .withValues(alpha: 0.20),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                        Text(
                          isAr ? 'د. يوسف الشريف' : 'Dr. Youssef El-Sherif',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isAr
                              ? 'استشاري القلب • مستشفى الشفاء الدولي'
                              : 'Cardiology Consultant • Al-Shifa Hospital',
                          style: TextStyle(fontSize: 11, color: mutedText),
                        ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.cyan.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'A-1024',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.cyan,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(height: 1),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(LucideIcons.clock,
                              size: 16, color: AppColors.emerald),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              isAr ? 'متبقي 6 دقائق فقط' : 'Approx 6 mins remaining',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.emerald,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      children: [
                        const Icon(LucideIcons.qrCode, size: 16, color: AppColors.teal),
                        const SizedBox(width: 4),
                        Text(
                          isAr ? 'تم تأكيد الوصول' : 'Checked In',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: textColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Features Ticker
          Row(
            children: [
              Expanded(
                child: _buildMicroFeature(
                  isAr ? 'تأكيد فوري' : 'Instant Confirm',
                  LucideIcons.checkCircle2,
                  AppColors.emerald,
                  textColor,
                ),
              ),
              Expanded(
                child: _buildMicroFeature(
                  isAr ? 'استشارة أونلاين' : 'Online Consult',
                  LucideIcons.messageSquare,
                  AppColors.cyan,
                  textColor,
                ),
              ),
              Expanded(
                child: _buildMicroFeature(
                  isAr ? 'دفع آمن' : 'Secure Pay',
                  LucideIcons.shieldCheck,
                  AppColors.indigo,
                  textColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () => context.go('/login'),
              icon: const Icon(LucideIcons.arrowRight, size: 16),
              label: Text(
                isAr ? 'جرّب تجربة الحضور الذكية الآن' : 'Experience Smart Pass Now',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMicroFeature(
    String text,
    IconData icon,
    Color iconColor,
    Color textColor,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: iconColor),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
                fontSize: 11,
                height: 1.25,
                fontWeight: FontWeight.w700,
                color: textColor),
          ),
        ),
      ],
    );
  }

  // Stat item
  Widget _buildStatItem(
    String title,
    String label,
    IconData icon,
    Color color,
    Color textColor,
    Color mutedText,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
            Text(label, style: TextStyle(fontSize: 11, color: mutedText)),
          ],
        ),
      ],
    );
  }

  // Role Tab
  Widget _buildRoleTab(int index, String title, IconData icon, bool isDark) {
    final isSelected = _selectedRoleIndex == index;
    final activeBg = AppColors.teal;
    return InkWell(
      onTap: () => setState(() => _selectedRoleIndex = index),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? activeBg
              : (isDark ? const Color(0xFF0D0D0D) : Colors.white),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
              ? activeBg
              : (isDark ? const Color(0x24FFFFFF) : AppColors.lightBorder),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected
                  ? Colors.white
                  : (isDark ? AppColors.cyanLight : const Color(0xFF475569)),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w700,
                color: isSelected
                    ? Colors.white
                    : (isDark ? Colors.white : const Color(0xFF0F172A)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Role Content Card
  Widget _buildRoleContentCard(
    BuildContext context,
    bool isAr,
    bool isDark,
    Color cardBg,
    Color textColor,
    Color mutedText,
    Color borderColor,
  ) {
    late final String title;
    late final String subtitle;
    late final List<String> bulletPoints;
    late final IconData mainIcon;
    late final Color accentColor;

    switch (_selectedRoleIndex) {
      case 0: // Patients & Families
        title = isAr
            ? 'للمرضى وعائلاتهم: زيارة طبية مريحة وبلا أي طوابير'
            : 'For Patients & Families: Relaxing, Queue-Free Care';
        subtitle = isAr
            ? 'كل ما يهم صحتك وراحتك في تطبيق واحد يسهل عليك الحجز والاستشارة والمتابعة خطوة بخطوة.'
            : 'Everything for your health journey in one place: fast booking, real-time waiting times, and digital care.';
        bulletPoints = isAr
            ? [
                'حجز المواعيد في ثوانٍ مع اختيار المستشفى والقسم والطبيب المناسب لك ولأسرتك',
                'تذكرة حضور رقمية مع رمز QR لتأكيد وصولك وتجنب الوقوف في طوابير الاستقبال',
                'تتبع دورك مباشرة من هاتفك واستقبال تنبيهات هاتفية قبل موعد دخولك للعيادة',
                'استشارات طبية أونلاين صوتاً وكتابة واستلام الروشتات الرقمية وتقارير الزيارة فوراً',
                'خيارات سداد معتمدة عبر البطاقات، ميزة، المحافظ الإلكترونية، محفظة التطبيق، أو عند الاستقبال',
              ]
            : [
                'Book doctor visits in seconds with full department and schedule availability',
                'Smart digital QR pass to confirm your arrival with zero reception waiting lines',
                'Follow your queue turn live on your phone with instant notifications before entry',
                'Consult doctors online with direct chat, voice, and instant digital prescriptions',
                'Flexible online payments via Cards, Meeza, Wallets, or cash points with easy refunds',
              ];
        mainIcon = LucideIcons.user;
        accentColor = AppColors.teal;
        break;

      case 1: // Doctors & Clinics
        title = isAr
            ? 'للأطباء والعيادات: عيادة هادئة، انضباط كامل، وتركيز طبي أعلى'
            : 'For Doctors & Clinics: Calm Workflow & Elevated Focus';
        subtitle = isAr
            ? 'لوحة تحكم ذكية تتيح للأطباء إدارة مراجعي اليوم، واستدعاء المريض التالي بنقرة واحدة بدون فوضى.'
            : 'A clean console enabling doctors to organize the clinic day and call patients with 1 click.';
        bulletPoints = isAr
            ? [
                'استدعاء المريض التالي بنقرة واحدة مع إشعار فوري يصله على هاتفه لدخول العيادة',
                'اطلاع فوري على الملف الصحي والتاريخ المرضي للزائر قبل دخوله لتشخيص أدق',
                'عيادة افتراضية متكاملة لتقديم الاستشارات الأونلاين وكتابة الروشتات الرقمية المعتمدة',
                'تنظيم جداول المواعيد اليومية بدقة ومرونة تامة تناسب جدول عمل الطبيب',
                'مزايا حصرية وخصومات خاصة للكادر الطبي عند حجز الخدمات الصحية الشخصية',
              ]
            : [
                '1-click next patient recall sending an instant alert to the patient’s smartphone',
                'Instant access to previous medical history and past visit notes for accurate diagnosis',
                'Virtual clinic suite for remote consultations and verified digital prescriptions',
                'Flexible schedule management matching the doctor’s actual clinic hours',
                'Special privileges and dedicated discounts for healthcare team members',
              ];
        mainIcon = LucideIcons.stethoscope;
        accentColor = AppColors.emerald;
        break;

      case 2: // Nursing & Reception
        title = isAr
            ? 'لطاقم التمريض والاستقبال: تسجيل وصول فوري وتنظيم انسيابي'
            : 'For Nursing & Reception: Instant Check-in & Calm Corridors';
        subtitle = isAr
            ? 'استقبل المراجعين في ثانية واحدة ووجههم للعيادات بدون أوراق أو تزاحم أمام المكاتب.'
            : 'Check patients in within a second and direct them smoothly with zero crowding or paperwork.';
        bulletPoints = isAr
            ? [
                'مسح سريع لرمز QR المريض لتسجيل حضوره في ثانية واحدة وتفعيل دوره فورياً',
                'فرز ذكي للمراجعين وتوجيههم للعيادات المناسبة تلقائياً لمنع أي تكدس',
                'تسجيل العلامات الحيوية (الضغط، النبض، الحرارة) لتصل فوراً لشاشة الطبيب',
                'واجهة عمل سريعة وبديهية توفر الوقت والجهد على مدار اليوم',
                'تقليل الضغط العصبي في ممرات الاستقبال وضمان راحة المراجعين والعاملين',
              ]
            : [
                'Instant QR scan check-in confirming patient arrival in less than a second',
                'Smart triage routing visitors to their designated clinics without queue jams',
                'Vitals recording (Blood Pressure, Pulse, Temp) sent straight to the doctor’s console',
                'Intuitive reception tools saving precious hours of manual data entry daily',
                'Eliminates reception hall overcrowding and creates a peaceful clinic environment',
              ];
        mainIcon = LucideIcons.clipboardCheck;
        accentColor = AppColors.indigo;
        break;

      case 3: // Hospital Leadership & Operations
        title = isAr
            ? 'لإدارات المستشفيات: رؤية تشغيلية شاملة وتحكم في الوقت الحقيقي'
            : 'For Hospital Leadership: Full Operational Oversight & Real-Time Flow';
        subtitle = isAr
            ? 'تابع أداء المستشفى، وتدفق المرضى، ومعدلات الانتظار في جميع الأقسام لرفع كفاءة المنشأة.'
            : 'Monitor patient flow, department occupancy, and service times to maximize efficiency and care quality.';
        bulletPoints = isAr
            ? [
                'متابعة حية لتدفق المراجعين وأوقات الانتظار ومعدلات الإشغال في كل قسم',
                'تقليل أوقات الانتظار والازدحام في الممرات بنسب قياسية تتجاوز 70%',
                'توحيد الفروع والأقسام والعيادات في منصة واحدة متناسقة وسهلة الاستخدام',
                'رفع معدلات رضا وولاء المراجعين وتعزيز السمعة المؤسسية للمنشأة الطبية',
                'إدارة مريحة لأسعار الكشوفات والخدمات والربط السلس بين جميع الأقسام',
              ]
            : [
                'Real-time overview of visitor volume, average wait times, and department throughput',
                'Over 70% reduction in hallway congestion and waiting room friction',
                'Unified platform connecting multiple branches, clinics, and clinical departments',
                'Significantly elevates patient satisfaction and hospital reputation scores',
                'Centralized management of services, clinic tariffs, and multidisciplinary coordination',
              ];
        mainIcon = LucideIcons.building2;
        accentColor = AppColors.amber;
        break;

      case 4: // PulseOps AI Assistant
      default:
        title = isAr
            ? 'المساعد الطبي الذكي PulseOps AI: إرشاد فوري على مدار 24 ساعة'
            : 'PulseOps Smart Assistant: 24/7 Guidance & Care Navigation';
        subtitle = isAr
            ? 'إجابات فورية واستشارات إرشادية تساعد المريض على اختيار التخصص الأنسب وتشرح له خطوات زيارته.'
            : 'Instant guidance helping patients navigate symptoms, select the right specialty, and find their clinic.';
        bulletPoints = isAr
            ? [
                'توجيه المريض للتخصص الطبي المناسب بناءً على الأعراض التي يشعر بها بكل طمأنينة',
                'إرشاد خطوة بخطوة للوصول للعيادة أو القسم المطلوب داخل مبنى المستشفى',
                'إجابة الاستفسارات العامة وتقديم نصائح الاستعداد للفحوصات والتحاليل الطبية',
                'متوفر على مدار 24 ساعة طوال أيام الأسبوع باللغتين العربية والإنجليزية',
                'تجربة تفاعلية مريحة تلبي احتياجات المريض قبل وصوله وأثناء تواجده بالمستشفى',
              ]
            : [
                'Guides patients to the right medical specialty based on their described symptoms',
                'Turn-by-turn navigation inside hospital halls to reach the target clinic easily',
                'Answers preparation queries for checkups, lab visits, and diagnostic procedures',
                'Available 24/7 in both Arabic and English with instant friendly responses',
                'Comforting interactive assistance before, during, and after hospital visits',
              ];
        mainIcon = LucideIcons.sparkles;
        accentColor = AppColors.cyan;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: isDark ? 0.10 : 0.05),
            blurRadius: 24,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: accentColor.withValues(alpha: 0.14),
                child: Icon(mainIcon, color: accentColor, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12.5, color: mutedText),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Divider(height: 1),
          const SizedBox(height: 20),
          Wrap(
            spacing: 24,
            runSpacing: 14,
            children: bulletPoints.map((bp) {
              return SizedBox(
                width: 380,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(LucideIcons.checkCircle, size: 16, color: accentColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        bp,
                        style: TextStyle(
                          fontSize: 13,
                          color: textColor,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // Step Card
  Widget _buildStepCard({
    required String stepNumber,
    required String title,
    required String description,
    required IconData icon,
    required Color accentColor,
    required bool isDark,
    required Color cardBg,
    required Color textColor,
    required Color mutedText,
    required Color borderColor,
  }) {
    return Container(
      width: 340,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: isDark ? 0.08 : 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: accentColor.withValues(alpha: 0.12),
                child: Icon(icon, color: accentColor, size: 20),
              ),
              Text(
                stepNumber,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: accentColor.withValues(alpha: 0.45),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: TextStyle(fontSize: 12.5, height: 1.5, color: mutedText),
          ),
        ],
      ),
    );
  }

  // Device Download Card
  Widget _buildDownloadCard({
    required BuildContext context,
    required String title,
    required String badge,
    required IconData icon,
    required String description,
    required List<String> features,
    required String buttonText,
    required String downloadUrl,
    required String fileName,
    required Color accentColor,
    required bool isDark,
    required Color cardBg,
    required Color textColor,
    required Color mutedText,
    bool isRouteLaunch = false,
  }) {
    return Container(
      width: 360,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: isDark ? 0.14 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: accentColor.withValues(alpha: 0.15),
                child: Icon(icon, color: accentColor, size: 22),
              ),
              PulseBadge(
                label: badge,
                variant: PulseBadgeVariant.cyan,
                fontSize: 10.5,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: TextStyle(fontSize: 12.5, height: 1.5, color: mutedText),
          ),
          const SizedBox(height: 14),

          ...features.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(LucideIcons.check, size: 14, color: accentColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      f,
                      style: TextStyle(fontSize: 11.5, color: textColor),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                if (isRouteLaunch) {
                  context.go(downloadUrl);
                } else {
                  _triggerDownload(context, downloadUrl, fileName);
                }
              },
              icon: Icon(
                isRouteLaunch ? LucideIcons.externalLink : LucideIcons.download,
                size: 16,
              ),
              label: Text(
                buttonText,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Feature Pill
  Widget _buildFeaturePill({
    required IconData icon,
    required String title,
    required String desc,
    required bool isDark,
    required Color cardBg,
    required Color textColor,
    required Color mutedText,
    required Color borderColor,
  }) {
    final iconColor = isDark ? AppColors.cyan : AppColors.teal;
    return Container(
      width: 270,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: iconColor),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            desc,
            style: TextStyle(fontSize: 12, height: 1.4, color: mutedText),
          ),
        ],
      ),
    );
  }

  // FAQ Item
  Widget _buildFaqItem({
    required int index,
    required String question,
    required String answer,
    required bool isDark,
    required Color cardBg,
    required Color textColor,
    required Color mutedText,
    required Color borderColor,
  }) {
    final isOpen = _openFaqIndexes.contains(index);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          setState(() {
            if (isOpen) {
              _openFaqIndexes.remove(index);
            } else {
              _openFaqIndexes.add(index);
            }
          });
        },
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      question,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                  ),
                  Icon(
                    isOpen ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                    size: 18,
                    color: isDark ? AppColors.cyan : AppColors.teal,
                  ),
                ],
              ),
              if (isOpen) ...[
                const SizedBox(height: 10),
                Text(
                  answer,
                  style: TextStyle(fontSize: 13, height: 1.5, color: mutedText),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
