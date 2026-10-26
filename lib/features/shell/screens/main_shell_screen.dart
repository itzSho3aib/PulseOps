import '../../notifications/providers/notifications_provider.dart';
import '../../notifications/widgets/notifications_sheet.dart';
import '../../permissions/widgets/permission_setup_sheet.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_gradients.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/services/update_service.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/pulse_badge.dart';
import '../../../core/widgets/pulse_bounce.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../../core/widgets/pulseops_logo.dart';
import '../../auth/providers/auth_provider.dart';
import '../../settings/widgets/update_prompt_dialog.dart';

class _KeepAliveWrapper extends StatefulWidget {
  final Widget child;
  const _KeepAliveWrapper({required this.child});

  @override
  State<_KeepAliveWrapper> createState() => _KeepAliveWrapperState();
}

class _KeepAliveWrapperState extends State<_KeepAliveWrapper>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

class _ShellNavDestination {
  final String title;
  final IconData icon;
  final String path;
  final String? badge;

  const _ShellNavDestination({
    required this.title,
    required this.icon,
    required this.path,
    this.badge,
  });
}

class MainShellScreen extends ConsumerStatefulWidget {
  final Widget child;

  const MainShellScreen({super.key, required this.child});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await ref.read(updateProvider.notifier).checkForUpdates(force: true);
      if (!mounted) return;
      await maybeShowUpdatePrompt(context, ref);

      if (!mounted || !ref.read(authProvider).isAuthenticated) return;
      await maybeShowPermissionSetupPrompt(context, ref);
    });
  }

  List<_ShellNavDestination> _getDestinations(String role, bool isAr) {
    if (role == 'system_admin' || role == 'SYSTEM_ADMIN') {
      return [
        _ShellNavDestination(
          title: isAr ? 'غرفة القيادة' : 'Central Command',
          icon: LucideIcons.server,
          path: '/dashboard',
        ),
        _ShellNavDestination(
          title: isAr ? 'شبكة المستشفيات' : 'Hospital Mesh',
          icon: LucideIcons.building2,
          path: '/hospitals',
        ),
        _ShellNavDestination(
          title: isAr ? 'الحسابات والأدوار' : 'Accounts & roles',
          icon: LucideIcons.userCog,
          path: '/team',
        ),
        _ShellNavDestination(
          title: isAr ? 'شاشة الطوابير' : 'Queue Board',
          icon: LucideIcons.listOrdered,
          path: '/queue-board',
          badge: 'LIVE',
        ),
        _ShellNavDestination(
          title: isAr ? 'استهلاك الذكاء' : 'AI Telemetry',
          icon: LucideIcons.cpu,
          path: '/ai-telemetry',
          badge: 'AI',
        ),
      ];
    } else if (role == 'doctor') {
      return [
        _ShellNavDestination(
          title: isAr ? 'الرئيسية' : 'Home',
          icon: LucideIcons.home,
          path: '/dashboard',
        ),
        _ShellNavDestination(
          title: isAr ? 'المواعيد' : 'Appointments',
          icon: LucideIcons.calendar,
          path: '/appointments',
        ),
        _ShellNavDestination(
          title: isAr ? 'المحادثات' : 'Chats',
          icon: LucideIcons.messagesSquare,
          path: '/consultations',
        ),
        _ShellNavDestination(
          title: isAr ? 'المرضى' : 'Patients',
          icon: LucideIcons.users,
          path: '/doctor/queue',
        ),
        _ShellNavDestination(
          title: isAr ? 'المساعد' : 'Assistant',
          icon: LucideIcons.bot,
          path: '/ai-assistant',
          badge: 'AI',
        ),
      ];
    } else if (role == 'admin' || role == 'hospital_admin') {
      return [
        _ShellNavDestination(
          title: isAr ? 'غرفة العمليات' : 'Command Center',
          icon: LucideIcons.layoutDashboard,
          path: '/dashboard',
        ),
        _ShellNavDestination(
          title: isAr ? 'شاشة الطوابير المركزية' : 'Hospital Queue Board',
          icon: LucideIcons.listOrdered,
          path: '/queue-board',
          badge: 'LIVE',
        ),
        _ShellNavDestination(
          title: isAr ? 'الفريق والأدوار' : 'Team & roles',
          icon: LucideIcons.users,
          path: '/team',
        ),
        _ShellNavDestination(
          title: isAr ? 'التقارير' : 'Reports',
          icon: LucideIcons.barChart3,
          path: '/reports',
        ),
        _ShellNavDestination(
          title: isAr ? 'مساعد العمليات' : 'Operations AI',
          icon: LucideIcons.bot,
          path: '/ai-assistant',
          badge: 'AI',
        ),
      ];
    } else if (role == 'manager' || role == 'department_manager') {
      return [
        _ShellNavDestination(
          title: isAr ? 'قيادة القسم' : 'Dept Command',
          icon: LucideIcons.activity,
          path: '/dashboard',
        ),
        _ShellNavDestination(
          title: isAr ? 'طابور القسم' : 'Dept Queue',
          icon: LucideIcons.listOrdered,
          path: '/queue-board',
          badge: 'LIVE',
        ),
        _ShellNavDestination(
          title: isAr ? 'مواعيد القسم اليوم' : 'Dept Schedule',
          icon: LucideIcons.calendarCheck,
          path: '/appointments',
        ),
        _ShellNavDestination(
          title: isAr ? 'تقارير القسم' : 'Dept reports',
          icon: LucideIcons.barChart3,
          path: '/reports',
        ),
        _ShellNavDestination(
          title: isAr ? 'مساعد القسم' : 'Dept AI',
          icon: LucideIcons.sparkles,
          path: '/ai-assistant',
          badge: 'AI',
        ),
      ];
    } else if (role == 'receptionist' || role == 'reception') {
      return [
        _ShellNavDestination(
          title: isAr ? 'مكتب الاستقبال' : 'Reception Desk',
          icon: LucideIcons.bellRing,
          path: '/dashboard',
        ),
        _ShellNavDestination(
          title: isAr ? 'سجل وصول المراجعين' : 'Today Register',
          icon: LucideIcons.userCheck,
          path: '/appointments',
        ),
        _ShellNavDestination(
          title: isAr ? 'شاشة الانتظار' : 'Queue Board',
          icon: LucideIcons.listOrdered,
          path: '/queue-board',
          badge: 'LIVE',
        ),
        _ShellNavDestination(
          title: isAr ? 'المساعد' : 'Assistant',
          icon: LucideIcons.bot,
          path: '/ai-assistant',
          badge: 'AI',
        ),
      ];
    } else if (role == 'nurse' || role == 'NURSE') {
      return [
        _ShellNavDestination(
          title: isAr ? 'مكتب التمريض' : 'Triage Desk',
          icon: LucideIcons.heartPulse,
          path: '/dashboard',
        ),
        _ShellNavDestination(
          title: isAr ? 'طابور العيادات' : 'Clinic Queue',
          icon: LucideIcons.listOrdered,
          path: '/queue-board',
          badge: 'LIVE',
        ),
        _ShellNavDestination(
          title: isAr ? 'تسجيل المراجعين' : 'Arrivals',
          icon: LucideIcons.userCheck,
          path: '/appointments',
        ),
        _ShellNavDestination(
          title: isAr ? 'المساعد السريري' : 'Nurse AI',
          icon: LucideIcons.bot,
          path: '/ai-assistant',
          badge: 'AI',
        ),
      ];
    } else {
      // Patient dock: 5 items (Home, Appointments, Journey, AI Assistant, Profile)
      return [
        _ShellNavDestination(
          title: isAr ? 'الرئيسية' : 'Home',
          icon: LucideIcons.home,
          path: '/dashboard',
        ),
        _ShellNavDestination(
          title: isAr ? 'مواعيدي' : 'Appointments',
          icon: LucideIcons.calendarDays,
          path: '/appointments',
        ),
        _ShellNavDestination(
          title: isAr ? 'رحلتي' : 'Journey',
          icon: LucideIcons.gitBranch,
          path: '/journey',
        ),
        _ShellNavDestination(
          title: isAr ? 'المساعد' : 'Assistant',
          icon: LucideIcons.bot,
          path: '/ai-assistant',
          badge: 'AI',
        ),
        _ShellNavDestination(
          title: isAr ? 'حسابي' : 'Profile',
          icon: LucideIcons.user,
          path: '/profile',
        ),
      ];
    }
  }

  int _calculateSelectedIndex(
    BuildContext context,
    List<_ShellNavDestination> destinations,
  ) {
    try {
      final location = GoRouterState.of(context).matchedLocation;
      for (int i = 0; i < destinations.length; i++) {
        if (location == destinations[i].path) return i;
      }
      for (int i = 0; i < destinations.length; i++) {
        if (destinations[i].path != '/dashboard' &&
            location.startsWith(destinations[i].path)) {
          return i;
        }
      }
    } catch (_) {
      return 0;
    }
    return 0;
  }

  void _onItemTapped(
    int index,
    BuildContext context,
    List<_ShellNavDestination> destinations,
  ) {
    if (index >= 0 && index < destinations.length) {
      HapticFeedback.selectionClick();
      try {
        context.go(destinations[index].path);
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final authState = ref.watch(authProvider);
    final role = authState.user?.role ?? 'patient';

    final destinations = _getDestinations(role, isAr);
    final selectedIndex = _calculateSelectedIndex(context, destinations);

    // Root Liquid Glass Wrapper: Provides continuous live aurora mesh animation across the whole app
    return LiquidGlassBackground(
      child: context.isDesktop
          ? Scaffold(
              backgroundColor: Colors.transparent,
              body: Row(
                children: [
                  _DesktopSidebar(
                    selectedIndex: selectedIndex,
                    onItemTapped: (index) =>
                        _onItemTapped(index, context, destinations),
                    destinations: destinations,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        _DesktopHeader(),
                        Expanded(child: widget.child),
                      ],
                    ),
                  ),
                ],
              ),
            )
          : Scaffold(
              backgroundColor: Colors.transparent,
              extendBody:
                  true, // Content flows fluidly beneath floating glass dock
              // Patients get the reference top bar (brand + notifications +
              // account) on every non-desktop width. Doctors keep their own
              // in-page header.
              appBar: role == 'doctor'
                  ? null
                  : PreferredSize(
                      preferredSize: const Size.fromHeight(64),
                      child: _MobileHeader(),
                    ),
              body: SafeArea(
                top: role == 'doctor',
                bottom: false,
                child: widget.child,
              ),
              bottomNavigationBar: _MobileFloatingLiquidDock(
                selectedIndex: selectedIndex,
                onItemTapped: (index) =>
                    _onItemTapped(index, context, destinations),
                destinations: destinations,
                isDark: isDark,
              ),
            ),
    );
  }
}

/// Exact Nuvio Floating Liquid Glass Navigation Dock (Matching Reference Image)
class _MobileFloatingLiquidDock extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemTapped;
  final List<_ShellNavDestination> destinations;
  final bool isDark;

  const _MobileFloatingLiquidDock({
    required this.selectedIndex,
    required this.onItemTapped,
    required this.destinations,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    // Show up to 5 items on phone screen without squishing
    final visibleItems = destinations.length > 5
        ? destinations.sublist(0, 5)
        : destinations;
    final clampedIndex = selectedIndex.clamp(0, visibleItems.length - 1);

    final screenWidth = MediaQuery.of(context).size.width;
    final hPadding = screenWidth < 360 ? 10.0 : 16.0;
    final maxAllowedWidth = screenWidth > (hPadding * 2)
        ? screenWidth - (hPadding * 2)
        : screenWidth;
    final idealWidth = (visibleItems.length * 68.0 + 24.0).clamp(160.0, 390.0);
    final double dockWidth = maxAllowedWidth < idealWidth
        ? maxAllowedWidth
        : idealWidth;
    const double dockHeight = 64.0;
    const double borderRadius = 32.0;

    return Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1.0,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(left: hPadding, right: hPadding, bottom: 12),
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragEnd: (details) {
              if (details.primaryVelocity == null) return;
              final velocity = details.primaryVelocity!;
              if (velocity.abs() < 90) return;
              final isRtl = Directionality.of(context) == TextDirection.rtl;
              // Swiping forward/backward along the bar switches tabs smoothly
              final int step = (velocity > 0)
                  ? (isRtl ? -1 : 1)
                  : (isRtl ? 1 : -1);
              final targetIdx = clampedIndex + step;
              if (targetIdx >= 0 && targetIdx < visibleItems.length) {
                HapticFeedback.selectionClick();
                onItemTapped(targetIdx);
              }
            },
            child: Container(
              width: dockWidth,
              height: dockHeight,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xEE0A0A0A)
                    : Colors.white.withValues(alpha: 0.86),
                borderRadius: BorderRadius.circular(borderRadius),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.12)
                      : Colors.white.withValues(alpha: 0.95),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.45)
                        : const Color(0xFF2A6FA8).withValues(alpha: 0.16),
                    blurRadius: 28,
                    offset: const Offset(0, 10),
                  ),
                  BoxShadow(
                    color: (isDark ? AppColors.teal : const Color(0xFF7FD8F7))
                        .withValues(alpha: isDark ? 0.12 : 0.18),
                    blurRadius: 22,
                    spreadRadius: -6,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(borderRadius),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: visibleItems.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final item = entry.value;
                        final isSelected = idx == clampedIndex;

                        return Expanded(
                          child: _NuvioDockItem(
                            item: item,
                            isSelected: isSelected,
                            isDark: isDark,
                            onTap: () => onItemTapped(idx),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NuvioDockItem extends StatefulWidget {
  final _ShellNavDestination item;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _NuvioDockItem({
    required this.item,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_NuvioDockItem> createState() => _NuvioDockItemState();
}

class _NuvioDockItemState extends State<_NuvioDockItem> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final activeColor = widget.isDark
        ? const Color(0xFF2DD4CF)
        : const Color(0xFF0E9AA6);
    final inactiveColor = widget.isDark
        ? Colors.white.withValues(alpha: 0.50)
        : const Color(0xFF8FA3C2);

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      behavior: HitTestBehavior.opaque,
      child: AnimatedScale(
        scale: _isPressed ? 0.90 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon with subtle soft active capsule glow (Reference design style)
              Container(
                constraints: const BoxConstraints(maxWidth: 44),
                height: 30,
                decoration: BoxDecoration(
                  color: widget.isSelected
                      ? activeColor.withValues(
                          alpha: widget.isDark ? 0.22 : 0.14,
                        )
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(15),
                ),
                alignment: Alignment.center,
                child: widget.item.badge != null
                    ? Badge(
                        label: Text(
                          widget.item.badge!,
                          style: const TextStyle(
                            fontSize: 7.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        backgroundColor: widget.item.badge == 'LIVE'
                            ? AppColors.error
                            : activeColor,
                        child: Icon(
                          widget.item.icon,
                          size: 19,
                          color: widget.isSelected
                              ? activeColor
                              : inactiveColor,
                        ),
                      )
                    : Icon(
                        widget.item.icon,
                        size: 19,
                        color: widget.isSelected ? activeColor : inactiveColor,
                      ),
              ),

              const SizedBox(height: 3),

              // Crisp Label
              Text(
                widget.item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: widget.isSelected
                      ? FontWeight.bold
                      : FontWeight.w500,
                  color: widget.isSelected
                      ? (widget.isDark ? Colors.white : AppColors.teal)
                      : inactiveColor,
                  height: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DesktopSidebar extends ConsumerWidget {
  final int selectedIndex;
  final void Function(int) onItemTapped;
  final List<_ShellNavDestination> destinations;

  const _DesktopSidebar({
    required this.selectedIndex,
    required this.onItemTapped,
    required this.destinations,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = ref.watch(authProvider);
    final currentRole = auth.user?.role ?? 'patient';
    final hospitalName = auth.user?.hospitalName?.trim();

    return Container(
      width: 275,
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF071A33).withValues(alpha: 0.70)
            : Colors.white.withValues(alpha: 0.80),
        border: Border(
          right: !isAr
              ? BorderSide(
                  color: isDark
                      ? AppColors.electricCyan.withValues(alpha: 0.15)
                      : AppColors.lightBorder,
                  width: 1.2,
                )
              : BorderSide.none,
          left: isAr
              ? BorderSide(
                  color: isDark
                      ? AppColors.electricCyan.withValues(alpha: 0.15)
                      : AppColors.lightBorder,
                  width: 1.2,
                )
              : BorderSide.none,
        ),
      ),
      child: Column(
        children: [
          // Official PulseOps Brand Mark
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: PulseOpsLogo(
                size: 38,
                isDark: isDark,
                subtitle: isAr
                    ? 'منظومة الرعاية الصحية 2026'
                    : 'Smart Healthcare OS',
              ),
            ),
          ),

          // Hospital Location & Live Status Pill
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.deepNavy.withValues(alpha: 0.60)
                    : AppColors.lightCardHover,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark
                      ? AppColors.electricCyan.withValues(alpha: 0.20)
                      : AppColors.lightBorder,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.emerald,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.emerald,
                          blurRadius: 6,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      hospitalName != null && hospitalName.isNotEmpty
                          ? '$hospitalName • ${isAr ? 'متصل' : 'Live'}'
                          : 'PulseOps • ${isAr ? 'متصل' : 'Live'}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.textDarkSecondary
                            : AppColors.textLightSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 10),

          // Navigation Links
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: destinations.length,
              separatorBuilder: (context, index) => const SizedBox(height: 6),
              itemBuilder: (context, index) {
                final item = destinations[index];
                final isSelected = selectedIndex == index;

                return InkWell(
                  onTap: () => onItemTapped(index),
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      gradient: isSelected ? AppGradients.primary : null,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: AppColors.electricCyan.withValues(
                                  alpha: 0.35,
                                ),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          item.icon,
                          size: 20,
                          color: isSelected
                              ? Colors.white
                              : (isDark
                                    ? AppColors.textDarkSecondary
                                    : AppColors.textLightSecondary),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            item.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: isSelected
                                  ? Colors.white
                                  : (isDark
                                        ? AppColors.textDarkPrimary
                                        : AppColors.textLightPrimary),
                            ),
                          ),
                        ),
                        if (item.badge != null)
                          PulseBadge(
                            label: item.badge!,
                            variant: item.badge == 'LIVE'
                                ? PulseBadgeVariant.danger
                                : PulseBadgeVariant.cyan,
                            fontSize: 10,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // User Profile Card Footer with Logout
          Padding(
            padding: const EdgeInsets.all(16),
            child: PulseLiquidGlass(
              level: GlassLevel.subtle,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.pulseBlue.withValues(
                      alpha: 0.25,
                    ),
                    child: Text(
                      auth.user?.name.characters.first ?? 'P',
                      style: const TextStyle(
                        color: AppColors.electricCyan,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          auth.user?.name ?? 'ضيف PulseOps',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          currentRole == 'system_admin' ||
                                  currentRole == 'SYSTEM_ADMIN'
                              ? (isAr ? 'مدير النظام السحابي' : 'System Admin')
                              : (currentRole == 'admin' ||
                                        currentRole == 'hospital_admin'
                                    ? (isAr
                                          ? 'مدير المستشفى'
                                          : 'Hospital Admin')
                                    : (currentRole == 'doctor'
                                          ? (isAr
                                                ? 'طبيب استشاري'
                                                : 'Consultant Doctor')
                                          : (currentRole == 'manager' ||
                                                    currentRole ==
                                                        'department_manager'
                                                ? (isAr
                                                      ? 'مدير قسم (القلب)'
                                                      : 'Dept Manager')
                                                : (currentRole ==
                                                              'receptionist' ||
                                                          currentRole ==
                                                              'reception'
                                                      ? (isAr
                                                            ? 'مسؤول الاستقبال'
                                                            : 'Receptionist')
                                                      : (isAr
                                                            ? 'مريض معتمد'
                                                            : 'Verified Patient'))))),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: isDark
                              ? const Color(0xFF0C182C)
                              : Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          title: Text(isAr ? 'تسجيل الخروج' : 'Sign Out'),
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
                              child: Text(isAr ? 'خروج' : 'Sign Out'),
                            ),
                          ],
                        ),
                      );
                      if (confirmed == true && context.mounted) {
                        context.go('/login');
                        ref.read(authProvider.notifier).logout();
                      }
                    },
                    icon: const Icon(
                      LucideIcons.logOut,
                      size: 18,
                      color: AppColors.error,
                    ),
                    tooltip: isAr ? 'تسجيل الخروج' : 'Sign Out',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopHeader extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = ref.watch(authProvider);
    final currentRole = auth.user?.role ?? 'patient';
    final hospitalName = auth.user?.hospitalName?.trim();
    // The desktop sidebar is 275 px wide. At 1440 px the header has ~1165 px,
    // so keep only icon actions there instead of letting the action row
    // overflow by ~63 px.
    final headerWidth = MediaQuery.sizeOf(context).width - 275;
    final compact = headerWidth < 1180;

    return Container(
      height: 65,
      padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 24),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF071A33).withValues(alpha: 0.35)
            : Colors.white.withValues(alpha: 0.20),
      ),
      child: Row(
        children: [
          // The desktop sidebar already shows the brand, hospital status and
          // the signed-in user. Keep the patient header as a pure utility bar
          // so none of that identity is repeated here.
          if (currentRole != 'patient')
            Expanded(
              child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.emerald,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.emerald,
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    currentRole == 'system_admin' ||
                            currentRole == 'SYSTEM_ADMIN'
                        ? (isAr
                              ? 'منصة PulseOps السحابية'
                              : 'PulseOps Cloud Platform')
                        : (hospitalName != null && hospitalName.isNotEmpty
                              ? hospitalName
                              : (isAr ? 'PulseOps - متصل' : 'PulseOps - Live')),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? AppColors.textDarkPrimary
                          : AppColors.textLightPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                if (!compact)
                  PulseBadge(
                    label:
                        currentRole == 'system_admin' ||
                            currentRole == 'SYSTEM_ADMIN'
                        ? 'System Admin Mesh'
                        : (currentRole == 'admin' ||
                                  currentRole == 'hospital_admin'
                              ? 'Admin Command Desk'
                              : (currentRole == 'doctor'
                                    ? 'Clinical Desk'
                                    : (currentRole == 'manager' ||
                                              currentRole ==
                                                  'department_manager'
                                          ? 'Dept Manager Desk'
                                          : (currentRole == 'receptionist' ||
                                                    currentRole == 'reception'
                                                ? 'Reception Desk'
                                                : 'Patient Portal')))),
                    variant: PulseBadgeVariant.cyan,
                    fontSize: 11,
                  ),
              ],
            ),
          )
          else
            const Spacer(),

          // Central Hospital Queue Board Link (Staff Only)
          if (currentRole != 'patient') ...[
            InkWell(
              onTap: () => context.push('/book?self=1'),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.emerald.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.emerald.withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.badgePercent,
                      size: 15,
                      color: AppColors.emerald,
                      semanticLabel: compact
                          ? (isAr
                                ? 'احجز كشفك بخصم الكادر 50%'
                                : 'Book a check-up with 50% staff discount')
                          : null,
                    ),
                    if (!compact) ...[
                      const SizedBox(width: 7),
                      Text(
                        isAr ? 'كشف بخصم 50%' : 'Check-up • 50% off',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.emerald,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () => context.go('/queue-board'),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  gradient: AppGradients.primary,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.electricCyan.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.listOrdered,
                      size: 15,
                      color: Colors.white,
                      semanticLabel: compact
                          ? (isAr ? 'لوحة الطوابير الحية' : 'Live Queue Board')
                          : null,
                    ),
                    const SizedBox(width: 8),
                    if (!compact)
                      Text(
                        isAr ? 'لوحة الطوابير الحية' : 'Live Queue Board',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],

          // Wallet is reachable from the patient account area; the desktop
          // patient header stays a pure notification utility bar.
          if (currentRole != 'patient')
            InkWell(
              onTap: () => context.push('/wallet'),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.emerald.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.emerald.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.wallet,
                    size: 15,
                    color: AppColors.emerald,
                  ),
                  if (!compact) ...[
                    const SizedBox(width: 7),
                    Text(
                      isAr ? 'المحفظة' : 'Wallet',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.emerald,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Live Notifications Bell
          Consumer(
            builder: (context, ref, _) {
              final unread = ref.watch(notificationsProvider).unreadCount;
              return IconButton(
                onPressed: () => showNotificationsModal(context),
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text(
                    '',
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  backgroundColor: AppColors.error,
                  child: Icon(
                    LucideIcons.bell,
                    size: 20,
                    color: isDark
                        ? AppColors.electricCyan
                        : AppColors.pulseBlue,
                  ),
                ),
                tooltip: isAr ? 'مركز الإشعارات' : 'Notifications',
              );
            },
          ),

          const SizedBox(width: 8),

          // The sidebar user card is the desktop account entry; do not repeat
          // the same identity in the patient header.
          if (currentRole != 'patient')
            InkWell(
              onTap: () => _showAccountQuickSheet(context, ref),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.deepNavy.withValues(alpha: 0.65)
                    : AppColors.lightCardHover,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark
                      ? AppColors.electricCyan.withValues(alpha: 0.25)
                      : AppColors.lightBorder,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: AppColors.teal,
                    child: Text(
                      auth.user?.name.characters.first ?? 'P',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (!compact) ...[
                    Text(
                      auth.user?.name ?? 'PulseOps User',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Icon(
                    LucideIcons.slidersHorizontal,
                    size: 14,
                    color: isDark ? AppColors.electricCyan : AppColors.navy,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileHeader extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = ref.watch(authProvider);
    final currentRole = auth.user?.role ?? 'patient';

    final screenWidth = MediaQuery.of(context).size.width;
    final showLogoText = screenWidth >= 360;
    final showFullRole = screenWidth >= 380;
    final showQuickActions = screenWidth >= 280;

    final roleText = currentRole == 'system_admin' ||
            currentRole == 'SYSTEM_ADMIN'
        ? (isAr ? 'مدير نظام' : 'Sys Admin')
        : (currentRole == 'admin' || currentRole == 'hospital_admin'
              ? (isAr ? 'إدارة' : 'Admin')
              : (currentRole == 'doctor'
                    ? (isAr ? 'طبيب' : 'Doctor')
                    : (currentRole == 'manager' ||
                              currentRole == 'department_manager'
                          ? (isAr ? 'مدير قسم' : 'Manager')
                          : (currentRole == 'nurse'
                                ? (isAr ? 'تمريض' : 'Nurse')
                                : (currentRole == 'receptionist' ||
                                          currentRole == 'reception'
                                      ? (isAr ? 'استقبال' : 'Reception')
                                      : (isAr ? 'مريض' : 'Patient'))))));

    return Container(
      decoration: BoxDecoration(
        color: (isDark ? const Color(0xFF071A33) : Colors.white).withValues(
          alpha: isDark ? 0.35 : 0.18,
        ),
      ),
      child: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: screenWidth < 360 ? 8 : 16,
        title: Align(
          alignment: AlignmentDirectional.centerStart,
          child: PulseOpsLogo(
            size: screenWidth < 360 ? 28 : 32,
            showText: showLogoText,
            isDark: isDark,
            subtitle: '',
          ),
        ),
        actions: [
          if (showQuickActions) ...[
            // 1. Wallet Quick Access (patients reach it from the account
            // area, keeping the reference top bar to logo + bell + profile).
            if (currentRole != 'patient')
              PulseBounce(
                child: IconButton(
                  onPressed: () => context.push('/wallet'),
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.white.withValues(alpha: 0.92),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.12)
                          : Colors.white,
                    ),
                    boxShadow: isDark
                        ? null
                        : [
                            BoxShadow(
                              color: const Color(
                                0xFF2A6FA8,
                              ).withValues(alpha: 0.12),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                  ),
                  child: const Icon(
                    LucideIcons.wallet,
                    size: 17,
                    color: AppColors.emerald,
                  ),
                ),
                tooltip: isAr ? 'المحفظة الرقمية' : 'Wallet',
                padding: const EdgeInsets.symmetric(horizontal: 3),
                constraints: const BoxConstraints(),
              ),
            ),

            // 2. Live Notifications Bell
            PulseBounce(
              child: Consumer(
                builder: (context, ref, _) {
                  final unread = ref.watch(notificationsProvider).unreadCount;
                  return IconButton(
                    onPressed: () => showNotificationsModal(context),
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.white.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.12)
                              : Colors.white,
                        ),
                        boxShadow: isDark
                            ? null
                            : [
                                BoxShadow(
                                  color: const Color(
                                    0xFF2A6FA8,
                                  ).withValues(alpha: 0.12),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                      ),
                      child: Badge(
                        isLabelVisible: unread > 0,
                        label: const Text(
                          '',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        backgroundColor: AppColors.error,
                        child: Icon(
                          LucideIcons.bell,
                          size: 17,
                          color: isDark
                              ? AppColors.cyanLight
                              : AppColors.navy,
                        ),
                      ),
                    ),
                    tooltip: isAr ? 'مركز الإشعارات' : 'Notifications',
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    constraints: const BoxConstraints(),
                  );
                },
              ),
            ),
            const SizedBox(width: 4),
          ],

          // 3. Clean Role & Account Quick Menu Pill
          PulseBounce(
            child: InkWell(
              onTap: () => _showAccountQuickSheet(context, ref),
              borderRadius: BorderRadius.circular(99),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: showFullRole ? 8 : 5,
                  vertical: showFullRole ? 5 : 4,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: isDark
                        ? AppColors.cyanLight.withValues(alpha: 0.25)
                        : Colors.white,
                  ),
                  boxShadow: isDark
                      ? null
                      : [
                          BoxShadow(
                            color: const Color(
                              0xFF2A6FA8,
                            ).withValues(alpha: 0.12),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFBFD8F3), Color(0xFF9EC7EE)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        (auth.user?.name.trim().isNotEmpty == true)
                            ? auth.user!.name.trim().characters.first
                            : 'P',
                        style: const TextStyle(
                          color: AppColors.navy,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (showFullRole) ...[
                      const SizedBox(width: 6),
                      Text(
                        roleText,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : AppColors.navy,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        LucideIcons.chevronDown,
                        size: 13,
                        color: isDark ? AppColors.cyanLight : AppColors.navy,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: screenWidth < 360 ? 6 : 12),
        ],
      ),
    );
  }
}

void _showAccountQuickSheet(BuildContext context, WidgetRef ref) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => Consumer(
      builder: (ctx, sheetRef, _) {
        final isAr = sheetRef.watch(isArabicProvider);
        final themeMode = sheetRef.watch(themeModeProvider);
        final isDark = themeMode == ThemeMode.dark;
        final auth = sheetRef.watch(authProvider);
        final user = auth.user;
        final role = user?.role ?? 'patient';
        final isStaff = role != 'patient';
        final bg = isDark ? const Color(0xFF071529) : Colors.white;
        final text =
            isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary;
        final muted =
            isDark ? AppColors.textDarkSecondary : AppColors.textLightSecondary;

        return Directionality(
          textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 24, 12, 12),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: isDark
                    ? AppColors.electricCyan.withValues(alpha: 0.25)
                    : AppColors.lightBorder,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: muted.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.navyDeep, AppColors.navyMid],
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            (user?.name.trim().isNotEmpty == true)
                                ? user!.name.trim().characters.first
                                : 'P',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.name ??
                                    (isAr ? 'مستخدم PulseOps' : 'PulseOps User'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user?.email ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.78),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonal(
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.16),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(sheetCtx).pop();
                            context.push('/profile');
                          },
                          child: Text(
                            isAr ? 'ملفي' : 'Profile',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _quickActionTile(
                          icon: LucideIcons.wallet,
                          color: AppColors.emerald,
                          title: isAr ? 'المحفظة الرقمية' : 'App Wallet',
                          subtitle: isAr
                              ? 'الرصيد والاسترداد الفوري'
                              : 'Balance & instant refunds',
                          text: text,
                          muted: muted,
                          isDark: isDark,
                          onTap: () {
                            Navigator.of(sheetCtx).pop();
                            context.push('/wallet');
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _quickActionTile(
                          icon: isStaff
                              ? LucideIcons.badgePercent
                              : LucideIcons.messagesSquare,
                          color: AppColors.navy,
                          title: isStaff
                              ? (isAr ? 'حجز كشفي -50%' : 'My Visit -50%')
                              : (isAr ? 'استشارة أونلاين' : 'Online Chat'),
                          subtitle: isStaff
                              ? (isAr
                                    ? 'خصم الكادر والإدارة'
                                    : '50% staff benefit')
                              : (isAr
                                    ? 'تحدث مع طبيبك'
                                    : 'Chat with a doctor'),
                          text: text,
                          muted: muted,
                          isDark: isDark,
                          onTap: () {
                            Navigator.of(sheetCtx).pop();
                            if (isStaff) {
                              context.push('/book?self=1');
                            } else {
                              context.push('/consultations');
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.04)
                          : const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Column(
                      children: [
                        SwitchListTile(
                          dense: true,
                          value: isDark,
                          onChanged: (_) => sheetRef
                              .read(themeModeProvider.notifier)
                              .toggleTheme(),
                          secondary: Icon(
                            isDark ? LucideIcons.moon : LucideIcons.sun,
                            size: 18,
                            color: isDark ? Colors.amber : AppColors.navy,
                          ),
                          title: Text(
                            isAr ? 'الوضع الليلي' : 'Dark Mode',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: text,
                            ),
                          ),
                        ),
                        Divider(height: 1, color: muted.withValues(alpha: 0.14)),
                        ListTile(
                          dense: true,
                          leading: const Icon(
                            LucideIcons.globe,
                            size: 18,
                            color: AppColors.navy,
                          ),
                          title: Text(
                            isAr ? 'لغة التطبيق' : 'App Language',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: text,
                            ),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.navy.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              isAr ? 'English' : 'العربية',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? AppColors.electricCyan
                                    : AppColors.navy,
                              ),
                            ),
                          ),
                          onTap: () => sheetRef
                              .read(localeProvider.notifier)
                              .toggleLanguage(),
                        ),
                        Divider(height: 1, color: muted.withValues(alpha: 0.14)),
                        ListTile(
                          dense: true,
                          leading: const Icon(
                            LucideIcons.settings,
                            size: 18,
                            color: AppColors.navy,
                          ),
                          title: Text(
                            isAr
                                ? 'الإعدادات والتنبيهات'
                                : 'Settings & Notifications',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: text,
                            ),
                          ),
                          trailing: Icon(
                            LucideIcons.chevronRight,
                            size: 16,
                            color: muted,
                          ),
                          onTap: () {
                            Navigator.of(sheetCtx).pop();
                            context.push('/settings');
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: BorderSide(
                          color: AppColors.error.withValues(alpha: 0.35),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () async {
                        Navigator.of(sheetCtx).pop();
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (dlgCtx) => AlertDialog(
                            title: Text(isAr ? 'تسجيل الخروج' : 'Sign Out'),
                            content: Text(
                              isAr
                                  ? 'هل أنت متأكد من رغبتك في تسجيل الخروج من PulseOps؟'
                                  : 'Are you sure you want to sign out of PulseOps?',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.of(dlgCtx).pop(false),
                                child: Text(isAr ? 'إلغاء' : 'Cancel'),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.error,
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () =>
                                    Navigator.of(dlgCtx).pop(true),
                                child: Text(isAr ? 'خروج' : 'Sign Out'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true && context.mounted) {
                          context.go('/login');
                          ref.read(authProvider.notifier).logout();
                        }
                      },
                      icon: const Icon(LucideIcons.logOut, size: 16),
                      label: Text(
                        isAr ? 'تسجيل الخروج' : 'Sign Out',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

Widget _quickActionTile({
  required IconData icon,
  required Color color,
  required String title,
  required String subtitle,
  required Color text,
  required Color muted,
  required bool isDark,
  required VoidCallback onTap,
}) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.04)
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10, color: muted),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
