import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pulseops_flutter/core/widgets/pulse_stat_card.dart';
import 'package:pulseops_flutter/core/widgets/pulseops_logo.dart';
import 'package:pulseops_flutter/features/dashboard/screens/patient_dashboard_screen.dart';
import 'package:pulseops_flutter/features/dashboard/screens/doctor_dashboard_screen.dart';
import 'package:pulseops_flutter/features/dashboard/screens/admin_dashboard_screen.dart';
import 'package:pulseops_flutter/features/auth/screens/register_screen.dart';
import 'package:pulseops_flutter/features/shell/screens/main_shell_screen.dart';
import 'package:pulseops_flutter/features/engagement/screens/profile_screen.dart';
import 'package:pulseops_flutter/features/engagement/screens/wallet_screen.dart';

Widget _buildTestApp({required Widget child}) {
  return ProviderScope(
    child: MaterialApp(
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ar'), Locale('en')],
      home: Scaffold(body: child),
    ),
  );
}

void main() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar', null);
  await initializeDateFormatting('en', null);

  group('PulseStatCard Anti-Overflow Stress Tests', () {
    final sizes = [
      const Size(120, 95),
      const Size(140, 105),
      const Size(160, 115),
      const Size(180, 130),
      const Size(320, 140),
      const Size(800, 180),
    ];

    for (final size in sizes) {
      testWidgets(
        'Renders cleanly at ${size.width}x${size.height} without overflow',
        (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: size.width,
                    height: size.height,
                    child: const PulseStatCard(
                      title: 'المواعيد القادمة في اليوم',
                      value: '148',
                      subtitle: '+12% مقارنة بالأسبوع الماضي',
                      icon: LucideIcons.calendar,
                      sparklineData: [10, 14, 18, 22, 19, 25, 30],
                    ),
                  ),
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('MainShellScreen Dynamic Dock Stress Tests', () {
    final widths = [
      180.0,
      200.0,
      240.0,
      280.0,
      320.0,
      360.0,
      412.0,
      768.0,
      1440.0,
    ];

    for (final w in widths) {
      testWidgets('Dock renders safely without Invalid argument at width $w', (
        tester,
      ) async {
        tester.view.physicalSize = Size(w, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _buildTestApp(child: const MainShellScreen(child: SizedBox.expand())),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Patient Shell Top Bar Regression Tests', () {
    // The patient home must always show the reference top bar (brand +
    // notifications + account) on phones and tablets. It was accidentally
    // removed for every width below the desktop breakpoint.
    for (final w in [320.0, 360.0, 390.0, 676.0, 768.0, 1023.0]) {
      testWidgets('Patient top bar is visible at width $w', (tester) async {
        tester.view.physicalSize = Size(w, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          _buildTestApp(child: const MainShellScreen(child: SizedBox.expand())),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(tester.takeException(), isNull);
        expect(find.byType(PulseOpsLogo), findsOneWidget);
      });
    }
  });

  group('Screen Multi-Viewport Responsiveness Tests', () {
    final viewports = [
      const Size(320, 568), // Small mobile (iPhone SE 1st gen)
      const Size(360, 780), // Compact Android
      const Size(390, 844), // Standard iPhone
      const Size(676, 900), // Narrow browser window (reported regression)
      const Size(768, 1024), // Tablet
      const Size(1440, 900), // Laptop / Desktop
      const Size(3840, 2160), // 4K Ultra-wide
    ];

    for (final vp in viewports) {
      testWidgets(
        'PatientDashboardScreen renders at ${vp.width}x${vp.height} with 0 errors',
        (tester) async {
          tester.view.physicalSize = vp;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            _buildTestApp(child: const PatientDashboardScreen()),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'AdminDashboardScreen renders at ${vp.width}x${vp.height} with 0 errors',
        (tester) async {
          tester.view.physicalSize = vp;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            _buildTestApp(child: const AdminDashboardScreen()),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'DoctorDashboardScreen renders at ${vp.width}x${vp.height} with 0 errors',
        (tester) async {
          tester.view.physicalSize = vp;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            _buildTestApp(child: const DoctorDashboardScreen()),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'RegisterScreen renders at ${vp.width}x${vp.height} with 0 errors',
        (tester) async {
          tester.view.physicalSize = vp;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(_buildTestApp(child: const RegisterScreen()));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'ProfileScreen renders at ${vp.width}x${vp.height} with 0 errors',
        (tester) async {
          tester.view.physicalSize = vp;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(_buildTestApp(child: const ProfileScreen()));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'WalletScreen renders at ${vp.width}x${vp.height} with 0 errors',
        (tester) async {
          tester.view.physicalSize = vp;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(_buildTestApp(child: const WalletScreen()));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
