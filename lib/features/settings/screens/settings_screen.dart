import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/server_address_dialog.dart';
import '../../../core/services/accessibility_settings_provider.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/widgets/patient_barcode_card.dart';
import '../../../core/widgets/pulse_badge.dart';
import '../../../core/widgets/pulse_button.dart';
import '../../../core/widgets/pulse_glass_container.dart';
import '../../auth/providers/auth_provider.dart';
import '../../notifications/widgets/notification_permission_dialog.dart';
import '../../permissions/widgets/permission_setup_sheet.dart';
import '../widgets/app_update_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static String getRoleLabel(String? role, bool isAr) {
    switch (role?.toLowerCase()) {
      case 'doctor':
        return isAr ? 'طبيب ممارس' : 'Clinical Doctor';
      case 'receptionist':
        return isAr ? 'موظف استقبال' : 'Front Desk Receptionist';
      case 'nurse':
        return isAr ? 'طاقم تمريض' : 'Clinical Nurse';
      case 'manager':
        return isAr ? 'مدير قسم' : 'Department Manager';
      case 'admin':
        return isAr ? 'مدير مستشفى' : 'Hospital Admin';
      case 'system_admin':
        return isAr ? 'مدير النظام' : 'System Admin';
      default:
        return isAr ? 'مريض معتمد' : 'Patient';
    }
  }

  static Future<void> _editServerAddress(
    BuildContext context,
    WidgetRef ref,
    bool isAr,
  ) async {
    final changed = await showServerAddressDialog(context, isAr: isAr);
    if (!changed || !context.mounted) return;

    // Tokens are issued by a specific backend, so changing servers must end the
    // old session before the app talks to the new one.
    await ref.read(authProvider.notifier).logout();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isAr
              ? 'تم تحديث عنوان الخادم. سجّل الدخول من جديد.'
              : 'Server address updated. Please sign in again.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isArabicProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final accessibility = ref.watch(accessibilitySettingsProvider);
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final isPatient = user == null || user.role == 'patient';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: 96,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Page Header
            Text(
              AppStrings.settings(isAr),
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isAr
                  ? 'تخصيص اللغة، المظهر، والهوية الطبية المعتمدة'
                  : 'Preferences, theme, language & clinical profile',
              style: TextStyle(
                fontSize: 13,
                color: isDark ? AppColors.slate400 : AppColors.slate600,
              ),
            ),
            const SizedBox(height: 20),

            // Profile info card (Luxury Glass)
            PulseGlassContainer(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.pulseTeal, AppColors.cyanLight],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.pulseTeal.withAlpha(50),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            user?.name.isNotEmpty == true
                                ? user!.name.characters.first
                                : 'P',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.name ??
                                  (isAr ? 'ضيف PulseOps' : 'PulseOps Guest'),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user?.email ?? '',
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark
                                    ? AppColors.slate400
                                    : AppColors.slate600,
                              ),
                            ),
                            if (user?.phone.isNotEmpty == true) ...[
                              const SizedBox(height: 2),
                              Text(
                                user!.phone,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? AppColors.slate400
                                      : AppColors.slate600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isAr ? 'الدور الوظيفي' : 'Role & Portal',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.slate400
                              : AppColors.slate600,
                        ),
                      ),
                      PulseBadge(
                        label: getRoleLabel(user?.role, isAr),
                        variant: PulseBadgeVariant.cyan,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Patient Barcode Identity Card (Only for patients)
            if (isPatient) ...[
              PatientBarcodeCard(isAr: isAr),
              const SizedBox(height: 20),
            ],

            // Guided two-step permission setup (reason first, then real grant)
            const PermissionSetupEntryCard(),
            const SizedBox(height: 20),

            // Real OS notifications (permission + live delivery)
            const NotificationPermissionCard(),
            const SizedBox(height: 20),

            // Real version manifest + download from the update server
            const AppUpdateCard(),
            const SizedBox(height: 20),

            // Application Preferences Card
            PulseGlassContainer(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        LucideIcons.sliders,
                        size: 18,
                        color: AppColors.pulseTeal,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isAr ? 'تفضيلات التطبيق' : 'Application Settings',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Language Switcher (Segmented Control)
                  Text(
                    AppStrings.language(isAr),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withAlpha(10)
                          : Colors.black.withAlpha(8),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              if (!isAr) {
                                ref
                                    .read(localeProvider.notifier)
                                    .toggleLanguage();
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: isAr
                                    ? (isDark
                                          ? AppColors.pulseTeal
                                          : Colors.white)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: isAr
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withAlpha(15),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Center(
                                child: Text(
                                  'العربية (RTL)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isAr
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: isAr
                                        ? (isDark
                                              ? Colors.black
                                              : AppColors.pulseTeal)
                                        : (isDark
                                              ? AppColors.slate400
                                              : AppColors.slate600),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              if (isAr) {
                                ref
                                    .read(localeProvider.notifier)
                                    .toggleLanguage();
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: !isAr
                                    ? (isDark
                                          ? AppColors.pulseTeal
                                          : Colors.white)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: !isAr
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withAlpha(15),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Center(
                                child: Text(
                                  'English (LTR)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: !isAr
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: !isAr
                                        ? (isDark
                                              ? Colors.black
                                              : AppColors.pulseTeal)
                                        : (isDark
                                              ? AppColors.slate400
                                              : AppColors.slate600),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Theme Mode (Segmented Control)
                  Text(
                    AppStrings.themeMode(isAr),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withAlpha(10)
                          : Colors.black.withAlpha(8),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              if (isDark) {
                                ref
                                    .read(themeModeProvider.notifier)
                                    .toggleTheme();
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: !isDark
                                    ? Colors.white
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: !isDark
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withAlpha(15),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    LucideIcons.sun,
                                    size: 14,
                                    color: !isDark
                                        ? Colors.amber[700]
                                        : AppColors.slate400,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isAr ? 'فاتح (Light)' : 'Clean Light',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: !isDark
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: !isDark
                                          ? Colors.black
                                          : AppColors.slate400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              if (!isDark) {
                                ref
                                    .read(themeModeProvider.notifier)
                                    .toggleTheme();
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.pulseTeal
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: isDark
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withAlpha(15),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    LucideIcons.moon,
                                    size: 14,
                                    color: isDark
                                        ? Colors.black
                                        : AppColors.slate400,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isAr ? 'داكن (Dark)' : 'Dark Obsidian',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: isDark
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: isDark
                                          ? Colors.black
                                          : AppColors.slate400,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Hospital Branch (real active hospital from the backend)
                  if (user?.hospitalName != null &&
                      user!.hospitalName!.trim().isNotEmpty)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.pulseTeal.withAlpha(25),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          LucideIcons.building2,
                          size: 20,
                          color: AppColors.pulseTeal,
                        ),
                      ),
                      title: Text(
                        isAr ? 'الفرع الطبي المعتمد' : 'Hospital Branch',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        user.hospitalName!,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.slate400
                              : AppColors.slate600,
                        ),
                      ),
                    ),
                  if (!kIsWeb)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      onTap: () => _editServerAddress(context, ref, isAr),
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.electricCyan.withAlpha(25),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          LucideIcons.server,
                          size: 20,
                          color: AppColors.electricCyan,
                        ),
                      ),
                      title: Text(
                        isAr
                            ? 'عنوان خادم PulseOps'
                            : 'PulseOps server address',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        ApiEndpoints.baseUrl,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark
                              ? AppColors.slate400
                              : AppColors.slate600,
                        ),
                      ),
                      trailing: const Icon(LucideIcons.pencil, size: 16),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Accessibility & voice controls
            PulseGlassContainer(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        LucideIcons.accessibility,
                        size: 18,
                        color: AppColors.pulseTeal,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isAr
                              ? 'إمكانية الوصول والمساعدة الصوتية'
                              : 'Accessibility & Voice',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isAr
                        ? 'كبّر الخط، قلّل الحركة، وفعّل قارئ الشاشة أو نطق ردود المساعد.'
                        : 'Larger text, reduced motion, screen reader announcements and spoken assistant replies.',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? AppColors.slate400 : AppColors.slate600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isAr ? 'حجم الخط' : 'Text size',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Semantics(
                    label: isAr ? 'حجم خط التطبيق' : 'App text size',
                    child: SegmentedButton<double>(
                      segments: const [
                        ButtonSegment<double>(value: 1.0, label: Text('100%')),
                        ButtonSegment<double>(value: 1.15, label: Text('115%')),
                        ButtonSegment<double>(value: 1.3, label: Text('130%')),
                      ],
                      selected: <double>{accessibility.textScale},
                      showSelectedIcon: false,
                      onSelectionChanged: (selection) {
                        ref
                            .read(accessibilitySettingsProvider.notifier)
                            .setTextScale(selection.first);
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isAr
                        ? 'معاينة: هذه الجملة تظهر بحجم الخط المختار.'
                        : 'Preview: this sentence uses your chosen text size.',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? AppColors.slate400 : AppColors.slate600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(
                      LucideIcons.waves,
                      color: AppColors.pulseTeal,
                    ),
                    title: Text(
                      isAr ? 'تقليل الحركة' : 'Reduce motion',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      isAr
                          ? 'إيقاف الانتقالات والحركات غير الضرورية.'
                          : 'Disable non-essential transitions and animations.',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    value: accessibility.reduceMotion,
                    onChanged: (value) => ref
                        .read(accessibilitySettingsProvider.notifier)
                        .setReduceMotion(value),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(
                      LucideIcons.megaphone,
                      color: AppColors.pulseTeal,
                    ),
                    title: Text(
                      isAr
                          ? 'إعلانات قارئ الشاشة'
                          : 'Screen reader announcements',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      isAr
                          ? 'إعلان حالة التذكرة والدور بصوت قارئ الشاشة.'
                          : 'Announce ticket and queue updates through the screen reader.',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    value: accessibility.screenReaderAnnouncements,
                    onChanged: (value) => ref
                        .read(accessibilitySettingsProvider.notifier)
                        .setScreenReaderAnnouncements(value),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(
                      LucideIcons.volume2,
                      color: AppColors.pulseTeal,
                    ),
                    title: Text(
                      isAr ? 'نطق ردود المساعد' : 'Speak assistant replies',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      isAr
                          ? 'قراءة ردود المساعد الذكي تلقائيًا بصوت عالٍ.'
                          : 'Automatically read assistant replies aloud.',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    value: accessibility.voiceReplies,
                    onChanged: (value) => ref
                        .read(accessibilitySettingsProvider.notifier)
                        .setVoiceReplies(value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Logout & Session
            PulseGlassContainer(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'الجلسة والحساب' : 'Session & Account',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  PulseButton(
                    text: AppStrings.logout(isAr),
                    variant: PulseButtonVariant.danger,
                    icon: LucideIcons.logOut,
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(isAr ? 'تسجيل الخروج' : 'Log Out'),
                          content: Text(
                            isAr
                                ? 'هل أنت متأكد من رغبتك في تسجيل الخروج من PulseOps؟'
                                : 'Are you sure you want to log out of PulseOps?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: Text(isAr ? 'إلغاء' : 'Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.rose,
                              ),
                              child: Text(isAr ? 'خروج' : 'Log Out'),
                            ),
                          ],
                        ),
                      );

                      if (confirmed == true && context.mounted) {
                        context.go('/login');
                        ref.read(authProvider.notifier).logout();
                      }
                    },
                  ),
                ],
              ),
            ),

            // App Version Footer
            const SizedBox(height: 28),
            Center(
              child: Text(
                'PulseOps Healthcare OS • v2.2.1 (Production 2026)',
                style: TextStyle(
                  fontSize: 11,
                  fontFamily: 'monospace',
                  color: isDark ? AppColors.slate600 : AppColors.slate400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
