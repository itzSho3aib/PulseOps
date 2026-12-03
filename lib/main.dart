import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/localization/locale_provider.dart';
import 'core/network/api_client.dart';
import 'core/network/api_endpoints.dart';
import 'core/router/app_router.dart';
import 'core/services/accessibility_settings_provider.dart';
import 'core/services/notification_service.dart';
import 'core/services/notification_web_registrant.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'core/constants/app_colors.dart';
import 'core/services/update_service.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import 'features/notifications/providers/notification_realtime_provider.dart';

Future<void> _preloadBundledFonts() async {
  if (!kIsWeb) return;
  try {
    final arabic = FontLoader('NotoSansArabic');
    for (final weight in const [400, 500, 600, 700, 800, 900]) {
      arabic.addFont(
        rootBundle.load('assets/fonts/NotoSansArabic-$weight.ttf'),
      );
    }
    await arabic.load();
    final latin = FontLoader('PlusJakartaSans');
    for (final weight in const [400, 500, 600, 700, 800]) {
      latin.addFont(
        rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'),
      );
    }
    await latin.load();
  } catch (_) {
    // The fonts are also declared in pubspec; startup must not fail if a
    // preload request is unavailable.
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Load the glass shaders before the first frame so the dock does not start
  // as blurred FakeGlass. A failure here only means the fallback stays.
  try {
    await LiquidGlass.precache();
  } catch (_) {}
  await _preloadBundledFonts();
  final prefs = await SharedPreferences.getInstance();
  // Clear any legacy server overrides so the app is permanently locked to Cloud Firebase
  await prefs.remove(ApiEndpoints.serverUrlPreferenceKey);
  ApiEndpoints.setServerOverride(null);
  ApiClient().applyBaseUrl();
  registerWebNotificationPlugin();
  // Keep the semantics tree available for screen readers (TalkBack, NVDA,
  // Narrator, VoiceOver) from the first frame, including on Flutter Web.
  try {
    SemanticsBinding.instance.ensureSemantics();
  } catch (_) {}
  await NotificationService.instance.initialize();
  runApp(const ProviderScope(child: PulseOpsApp()));
}

class PulseOpsApp extends ConsumerStatefulWidget {
  const PulseOpsApp({super.key});

  @override
  ConsumerState<PulseOpsApp> createState() => _PulseOpsAppState();
}

class _PulseOpsAppState extends ConsumerState<PulseOpsApp> {
  Timer? _fontRepaintTimer;
  bool _fontWarmupReady = false;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      // CanvasKit can lay out the first frame before the bundled Arabic font
      // is registered. Static screens (login, splash) then keep fallback
      // glyphs because their paragraph layout is cached. Applying a distinct
      // text style invalidates that cache and re-shapes every paragraph with
      // the loaded font.
      _fontRepaintTimer = Timer(const Duration(milliseconds: 900), () {
        if (mounted) setState(() => _fontWarmupReady = true);
      });
    }
    // Automatically check for updates on startup without manual navigation
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(updateProvider.notifier).checkForUpdates(force: true);
    });
  }

  @override
  void dispose() {
    _fontRepaintTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final isAr = ref.watch(isArabicProvider);
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(routerProvider);
    // Keeps the authenticated realtime notification channel alive app-wide.
    ref.watch(notificationRealtimeProvider);

    // Prompt user automatically when a new update is published on Firebase
    ref.listen<UpdateState>(updateProvider, (previous, next) {
      if (next.info?.hasUpdate == true && previous?.info?.hasUpdate != true) {
        final info = next.info!;
        final ctx = router.routerDelegate.navigatorKey.currentContext;
        if (ctx != null) {
          showDialog(
            context: ctx,
            barrierDismissible: false,
            builder: (dialogCtx) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: Row(
                children: [
                  const Icon(LucideIcons.sparkles, color: AppColors.electricCyan),
                  const SizedBox(width: 8),
                  Text(
                    isAr ? 'تحديث جديد متوفر' : 'New Update Available',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              content: Text(
                isAr
                    ? 'يتوفر إصدار جديد من تطبيق PulseOps (${info.version} بناء ${info.buildNumber}). هل ترغب في التحديث الآن؟'
                    : 'A new version of PulseOps is available (v${info.version} build ${info.buildNumber}). Would you like to update now?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: Text(isAr ? 'لاحقاً' : 'Later'),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.electricCyan,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    final rawUrl = ref.read(updateProvider.notifier).downloadUrlForCurrentPlatform();
                    if (rawUrl != null) {
                      final target = rawUrl.startsWith('http') ? rawUrl : 'https://pulseops-4ed60.web.app$rawUrl';
                      final uri = Uri.tryParse(target);
                      if (uri != null) {
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                      }
                    }
                    if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                  },
                  icon: const Icon(LucideIcons.download, size: 18),
                  label: Text(isAr ? 'تحديث الآن' : 'Update Now'),
                ),
              ],
            ),
          );
        }
      }
    });

    return MaterialApp.router(
      title: 'PulseOps Smart Healthcare OS',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      themeMode: themeMode,
      theme: AppTheme.lightTheme(
        isArabic: isAr,
        fontWarmupReady: _fontWarmupReady,
      ),
      darkTheme: AppTheme.darkTheme(
        isArabic: isAr,
        fontWarmupReady: _fontWarmupReady,
      ),
      builder: (context, child) {
        final settings = ref.watch(accessibilitySettingsProvider);
        final media = MediaQuery.of(context);
        final systemScale = media.textScaler.scale(1.0);
        final effectiveScale = (systemScale * settings.textScale).clamp(
          0.8,
          2.0,
        );
        return MediaQuery(
          data: media.copyWith(
            textScaler: TextScaler.linear(effectiveScale),
            disableAnimations: media.disableAnimations || settings.reduceMotion,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      locale: locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
