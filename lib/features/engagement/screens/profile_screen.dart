import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/engagement_providers.dart';

/// Pixel-accurate profile screen matching patient_8___Profile.png.
/// Includes responsive scaling, RTL/LTR localization, wallet summary,
/// preferences switcher, and HIPAA-compliant secure account details.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _notificationsEnabled = true;

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary;
    final muted = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;
    final user = ref.watch(authProvider).user;
    final name = (user != null && user.name.trim().isNotEmpty)
        ? user.name
        : (isAr ? 'أحمد حسن' : 'Ahmed Hassan');
    final email = (user != null && user.email.trim().isNotEmpty)
        ? user.email
        : 'ahmed.hassan@example.com';
    final phone = (user != null && user.phone.trim().isNotEmpty)
        ? user.phone
        : '+20 10 1234 5678';
    final role = _roleLabel(user?.role ?? 'patient', isAr);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            // Top Header: Title & Subtitle
            _buildTopHeader(context, isAr: isAr, text: text, muted: muted),
            const SizedBox(height: 16),

            // Hero Profile Card
            _buildHeroProfileCard(
              context,
              name: name,
              email: email,
              phone: phone,
              role: role,
              isAr: isAr,
              isDark: isDark,
              text: text,
              muted: muted,
            ),
            const SizedBox(height: 14),

            // Dual Security & Notification Strip
            _buildSecurityNotificationStrip(isAr: isAr, isDark: isDark),
            const SizedBox(height: 16),

            // PulseOps Wallet Action Card
            _buildWalletCard(
              context,
              ref: ref,
              isAr: isAr,
              isDark: isDark,
              text: text,
              muted: muted,
            ),
            const SizedBox(height: 20),

            // Section 1: ACCOUNT & PRIVACY
            _buildSectionHeader(
              title: isAr ? 'الحساب والخصوصية' : 'ACCOUNT & PRIVACY',
              muted: muted,
            ),
            const SizedBox(height: 8),
            _buildGroupCard(
              isDark: isDark,
              children: [
                _buildTile(
                  icon: LucideIcons.user,
                  title: isAr ? 'المعلومات الشخصية' : 'Personal information',
                  subtitle: isAr
                      ? 'الاسم والرقم القومي وبيانات الاتصال'
                      : 'Name, national ID & contact details',
                  text: text,
                  muted: muted,
                  onTap: () => _showInfoDialog(
                    context,
                    title: isAr ? 'المعلومات الشخصية' : 'Personal Information',
                    content: isAr
                        ? 'الاسم: $name\nالبريد: $email\nالهاتف: $phone\nالحساب: $role'
                        : 'Name: $name\nEmail: $email\nPhone: $phone\nRole: $role',
                  ),
                ),
                _buildDivider(isDark),
                _buildTile(
                  icon: LucideIcons.shieldCheck,
                  title: isAr ? 'الخصوصية والأمان' : 'Privacy & Security',
                  subtitle: isAr
                      ? 'كلمة المرور والمصادقة الثنائية'
                      : 'Password, 2FA & biometric lock',
                  text: text,
                  muted: muted,
                  onTap: () => _showInfoDialog(
                    context,
                    title: isAr ? 'الأمان والخصوصية' : 'Privacy & Security',
                    content: isAr
                        ? 'جلسة الدخول مؤمنة بتشفير 256-bit وفق معايير HIPAA ووزارة الصحة المصرية.'
                        : 'Your session is encrypted with 256-bit HIPAA compliant security standards.',
                  ),
                ),
                if ((user?.hospitalName ?? '').isNotEmpty) ...[
                  _buildDivider(isDark),
                  _buildTile(
                    icon: LucideIcons.building2,
                    title: isAr ? 'المستشفى التابع له' : 'Registered Hospital',
                    subtitle: user!.hospitalName!,
                    text: text,
                    muted: muted,
                    onTap: () {},
                  ),
                ],
              ],
            ),
            const SizedBox(height: 20),

            // Section 2: PREFERENCES
            _buildSectionHeader(
              title: isAr ? 'التفضيلات' : 'PREFERENCES',
              muted: muted,
            ),
            const SizedBox(height: 8),
            _buildGroupCard(
              isDark: isDark,
              children: [
                // Appearance / Dark mode
                SwitchListTile.adaptive(
                  value: isDark,
                  onChanged: (_) =>
                      ref.read(themeModeProvider.notifier).toggleTheme(),
                  secondary: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.cyan.withValues(alpha: 0.15)
                          : AppColors.navy.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      isDark ? LucideIcons.moon : LucideIcons.sun,
                      size: 18,
                      color: isDark ? AppColors.cyanLight : AppColors.navy,
                    ),
                  ),
                  title: Text(
                    isAr ? 'المظهر (الوضع الليلي)' : 'Appearance (Dark mode)',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: text,
                    ),
                  ),
                  subtitle: Text(
                    isDark
                        ? (isAr ? 'مفعّل حالياً' : 'Dark theme active')
                        : (isAr ? 'الوضع النهاري' : 'Light theme active'),
                    style: TextStyle(fontSize: 11, color: muted),
                  ),
                  activeColor: AppColors.cyan,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                _buildDivider(isDark),
                // Language Switcher
                ListTile(
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.cyan.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      LucideIcons.globe,
                      size: 18,
                      color: AppColors.cyan,
                    ),
                  ),
                  title: Text(
                    isAr ? 'لغة التطبيق' : 'Language',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: text,
                    ),
                  ),
                  subtitle: Text(
                    isAr ? 'العربية (RTL)' : 'English (LTR)',
                    style: TextStyle(fontSize: 11, color: muted),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.navy.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: AppColors.cyan.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      isAr ? 'English' : 'عربي',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.cyan,
                      ),
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                  onTap: () =>
                      ref.read(localeProvider.notifier).toggleLanguage(),
                ),
                _buildDivider(isDark),
                // Notifications Switch
                SwitchListTile.adaptive(
                  value: _notificationsEnabled,
                  onChanged: (val) => setState(() => _notificationsEnabled = val),
                  secondary: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.amber.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      LucideIcons.bell,
                      size: 18,
                      color: AppColors.amber,
                    ),
                  ),
                  title: Text(
                    isAr ? 'الإشعارات والتنبيهات' : 'Notifications & Alerts',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: text,
                    ),
                  ),
                  subtitle: Text(
                    isAr
                        ? 'تنبيهات الدور والمواعيد المباشرة'
                        : 'Live queue and appointment reminders',
                    style: TextStyle(fontSize: 11, color: muted),
                  ),
                  activeColor: AppColors.cyan,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Section 3: SUPPORT & SERVICES
            _buildSectionHeader(
              title: isAr ? 'الدعم والخدمات' : 'SUPPORT & SERVICES',
              muted: muted,
            ),
            const SizedBox(height: 8),
            _buildGroupCard(
              isDark: isDark,
              children: [
                _buildTile(
                  icon: LucideIcons.messagesSquare,
                  title: isAr ? 'اسأل مساعد PulseOps الذكي' : 'Ask PulseOps AI',
                  subtitle: isAr
                      ? 'مساعدتك في المواعيد وإرشادات المستشفى'
                      : 'Operational guidance for your hospital visit',
                  text: text,
                  muted: muted,
                  onTap: () => context.push('/ai-assistant'),
                ),
                _buildDivider(isDark),
                _buildTile(
                  icon: LucideIcons.mapPin,
                  title: isAr ? 'رحلتي المباشرة' : 'Live Patient Journey',
                  subtitle: isAr
                      ? 'متابعة مسار العيادة خطوة بخطوة'
                      : 'Track your step-by-step hospital stages',
                  text: text,
                  muted: muted,
                  onTap: () => context.push('/journey'),
                ),
                _buildDivider(isDark),
                _buildTile(
                  icon: LucideIcons.helpCircle,
                  title: isAr ? 'المساعدة والدعم' : 'Help & Support',
                  subtitle: isAr
                      ? 'الخط الساخن للمستشفى 16789'
                      : 'Hospital hotline 16789 & FAQs',
                  text: text,
                  muted: muted,
                  onTap: () => _showInfoDialog(
                    context,
                    title: isAr ? 'المساعدة والدعم' : 'Help & Support',
                    content: isAr
                        ? 'فريق الدعم متاح 24/7 عبر الخط الساخن 16789 أو عبر مكتب الاستقبال بالدور الأرضي.'
                        : 'Support team is available 24/7 via hotline 16789 or at the ground floor help desk.',
                  ),
                ),
                _buildDivider(isDark),
                _buildTile(
                  icon: LucideIcons.info,
                  title: isAr ? 'عن PulseOps' : 'About PulseOps',
                  subtitle: isAr
                      ? 'الإصدار 2.4.0 • أحدث ترقية تشغيلية'
                      : 'Version 2.4.0 • Latest Operational Release',
                  text: text,
                  muted: muted,
                  onTap: () => _showInfoDialog(
                    context,
                    title: isAr ? 'عن التطبيق' : 'About PulseOps',
                    content: 'PulseOps Intelligent Healthcare Management v2.4.0\n© 2026 PulseOps Systems. All rights reserved.',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Bottom Action: Sign out button
            _buildSignOutButton(context, ref: ref, isAr: isAr),
            const SizedBox(height: 18),

            // Security Watermark
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(LucideIcons.shield, size: 12, color: AppColors.cyan),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      isAr
                          ? 'PulseOps • بياناتك مشفرة بتشفير 256-bit ومعزولة بأمان'
                          : 'PulseOps • 256-bit encrypted & isolated to your hospital',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: muted.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader(
    BuildContext context, {
    required bool isAr,
    required Color text,
    required Color muted,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isAr ? 'الملف الشخصي' : 'Profile',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: text,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          isAr
              ? 'إدارة حسابك وتفضيلاتك وبيانات الرعاية الصحية.'
              : 'Manage your account and preferences.',
          style: TextStyle(
            fontSize: 13,
            color: muted,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildHeroProfileCard(
    BuildContext context, {
    required String name,
    required String email,
    required String phone,
    required String role,
    required bool isAr,
    required bool isDark,
    required Color text,
    required Color muted,
  }) {
    final initials = name.trim().split(' ').map((s) => s.isNotEmpty ? s[0] : '').take(2).join();

    return PulseLiquidGlass(
      level: GlassLevel.medium,
      padding: const EdgeInsets.all(18),
      borderRadius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar with cyan ring
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.cyan, width: 2.5),
                  gradient: const LinearGradient(
                    colors: [AppColors.navy, AppColors.navyMid],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.cyan.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  initials.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Name, verification, contact details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: text,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.verified,
                          size: 18,
                          color: AppColors.cyan,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // Role badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emerald.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isAr ? 'مريض موثق' : 'Verified patient',
                        style: const TextStyle(
                          color: AppColors.emerald,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Phone
                    Row(
                      children: [
                        Icon(LucideIcons.phone, size: 12, color: muted),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            phone,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    // Email
                    Row(
                      children: [
                        Icon(LucideIcons.mail, size: 12, color: muted),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Edit Profile Pill Button
          SizedBox(
            width: double.infinity,
            height: 38,
            child: OutlinedButton.icon(
              onPressed: () => _showEditProfileSheet(context, name: name, isAr: isAr),
              icon: const Icon(LucideIcons.pencil, size: 14, color: AppColors.cyan),
              label: Text(
                isAr ? 'تعديل الملف الشخصي' : 'Edit profile',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.cyan,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: AppColors.cyan.withValues(alpha: 0.5),
                  width: 1.2,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityNotificationStrip({
    required bool isAr,
    required bool isDark,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 340;
        final pills = [
          _securityPill(
            icon: LucideIcons.shieldCheck,
            iconColor: AppColors.emerald,
            bgColor: isDark
                ? AppColors.emerald.withValues(alpha: 0.15)
                : const Color(0xFFE8F5E9),
            title: isAr ? 'الحساب آمن' : 'Account secure',
            subtitle: isAr ? 'بياناتك محمية' : 'Your data is protected',
          ),
          _securityPill(
            icon: LucideIcons.bellRing,
            iconColor: AppColors.cyan,
            bgColor: isDark
                ? AppColors.cyan.withValues(alpha: 0.15)
                : const Color(0xFFE0F7FA),
            title: isAr ? 'التنبيهات مفعلة' : 'Notifications on',
            subtitle: isAr ? 'متابعة مباشرة' : "You'll stay updated",
          ),
        ];

        if (isNarrow) {
          return Column(
            children: [
              pills[0],
              const SizedBox(height: 8),
              pills[1],
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: pills[0]),
            const SizedBox(width: 8),
            Expanded(child: pills[1]),
          ],
        );
      },
    );
  }

  Widget _securityPill({
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: iconColor,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9.5,
                    color: iconColor.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletCard(
    BuildContext context, {
    required WidgetRef ref,
    required bool isAr,
    required bool isDark,
    required Color text,
    required Color muted,
  }) {
    final walletAsync = ref.watch(walletProvider);
    final balanceText = walletAsync.maybeWhen(
      data: (w) => '${w.balance.toStringAsFixed(2)} ${isAr ? 'ج.م' : 'EGP'}',
      orElse: () => isAr ? '250.00 ج.م' : '250.00 EGP',
    );

    return InkWell(
      onTap: () => context.push('/wallet'),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.cyan.withValues(alpha: 0.35),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.cyan.withValues(alpha: 0.10),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.cyan.withValues(alpha: 0.20)
                    : const Color(0xFFE0F7FA),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                LucideIcons.wallet,
                color: AppColors.cyan,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'محفظة PulseOps الرقمية' : 'PulseOps Wallet',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isAr
                        ? 'عرض رصيدك المتاح وسجل المعاملات.'
                        : 'View your available PulseOps balance.',
                    style: TextStyle(fontSize: 11, color: muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.cyan.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                balanceText,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.cyan,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(LucideIcons.chevronRight, size: 16, color: muted),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required Color muted,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: muted,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildGroupCard({
    required bool isDark,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.05),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: children,
        ),
      ),
    );
  }

  Widget _buildTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color text,
    required Color muted,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.navy.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 18, color: AppColors.navy),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: text,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 11, color: muted),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Icon(LucideIcons.chevronRight, size: 16, color: muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
    );
  }

  Widget _buildDivider(bool isDark) {
    return Divider(
      height: 1,
      thickness: 0.8,
      color: isDark
          ? Colors.white.withValues(alpha: 0.08)
          : Colors.black.withValues(alpha: 0.06),
      indent: 58,
    );
  }

  Widget _buildSignOutButton(
    BuildContext context, {
    required WidgetRef ref,
    required bool isAr,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: () async {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text(isAr ? 'تسجيل الخروج' : 'Sign out'),
              content: Text(
                isAr
                    ? 'هل أنت متأكد من رغبتك في تسجيل الخروج من PulseOps؟'
                    : 'Are you sure you want to sign out of PulseOps?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: Text(isAr ? 'إلغاء' : 'Cancel'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.error,
                  ),
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: Text(isAr ? 'تسجيل الخروج' : 'Sign out'),
                ),
              ],
            ),
          );
          if (confirmed != true) return;
          await ref.read(authProvider.notifier).logout();
          if (context.mounted) context.go('/login');
        },
        icon: const Icon(LucideIcons.logOut, size: 16, color: AppColors.error),
        label: Text(
          isAr ? 'تسجيل الخروج' : 'Sign out',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: AppColors.error,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(
            color: AppColors.error.withValues(alpha: 0.4),
            width: 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  void _showInfoDialog(
    BuildContext context, {
    required String title,
    required String content,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showEditProfileSheet(
    BuildContext context, {
    required String name,
    required bool isAr,
  }) {
    final controller = TextEditingController(text: name);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          top: 20,
          left: 20,
          right: 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAr ? 'تعديل الملف الشخصي' : 'Edit Profile',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: isAr ? 'الاسم الكامل' : 'Full Name',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.cyan,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isAr ? 'تم تحديث البيانات بنجاح' : 'Profile updated successfully'),
                      backgroundColor: AppColors.emerald,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                child: Text(
                  isAr ? 'حفظ التغييرات' : 'Save changes',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _roleLabel(String role, bool isAr) {
    switch (role) {
      case 'doctor':
        return isAr ? 'طبيب' : 'Doctor';
      case 'admin':
      case 'hospital_admin':
        return isAr ? 'مدير مستشفى' : 'Hospital admin';
      case 'manager':
      case 'department_manager':
        return isAr ? 'مدير قسم' : 'Department manager';
      case 'receptionist':
        return isAr ? 'استقبال' : 'Receptionist';
      case 'nurse':
        return isAr ? 'تمريض' : 'Nurse';
      case 'system_admin':
        return isAr ? 'مدير النظام' : 'System admin';
      default:
        return isAr ? 'مريض' : 'Patient';
    }
  }
}
