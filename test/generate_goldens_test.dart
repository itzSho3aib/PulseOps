import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pulseops_flutter/features/dashboard/screens/patient_dashboard_screen.dart';
import 'package:pulseops_flutter/features/dashboard/screens/doctor_dashboard_screen.dart';
import 'package:pulseops_flutter/features/dashboard/screens/admin_dashboard_screen.dart';
import 'package:pulseops_flutter/features/shell/screens/main_shell_screen.dart';
import 'package:pulseops_flutter/core/theme/theme_provider.dart';
import 'package:pulseops_flutter/core/services/update_service.dart';

import 'package:shared_preferences/shared_preferences.dart';

Widget _buildGoldenApp({
  required Widget child,
  ThemeMode themeMode = ThemeMode.dark,
}) {
  final notifier = ThemeModeNotifier();
  if (themeMode == ThemeMode.light) {
    notifier.setThemeMode(ThemeMode.light);
  }
  return ProviderScope(
    overrides: [
      themeModeProvider.overrideWith((ref) => notifier),
      // Golden tests must not start a real update request (it leaves a pending
      // Dio timer and makes the test flaky).
      updateProvider.overrideWith((ref) => _SilentUpdateNotifier()),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      locale: const Locale('ar'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ar'), Locale('en')],
      home: child,
    ),
  );
}

void main() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  await initializeDateFormatting('ar', null);

  testWidgets('Capture PatientDashboardScreen Dark Golden', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _buildGoldenApp(
        themeMode: ThemeMode.dark,
        child: const MainShellScreen(child: PatientDashboardScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await expectLater(
      find.byType(MainShellScreen),
      matchesGoldenFile('goldens/flutter_patient_dashboard_dark.png'),
    );
  });

  testWidgets('Capture PatientDashboardScreen Light Golden', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _buildGoldenApp(
        themeMode: ThemeMode.light,
        child: const MainShellScreen(child: PatientDashboardScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await expectLater(
      find.byType(MainShellScreen),
      matchesGoldenFile('goldens/flutter_patient_dashboard_light.png'),
    );
  });

  testWidgets('Capture DoctorDashboardScreen Golden', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _buildGoldenApp(child: const DoctorDashboardScreen()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await expectLater(
      find.byType(DoctorDashboardScreen),
      matchesGoldenFile('goldens/flutter_doctor_dashboard.png'),
    );
  });

  testWidgets('Capture AdminDashboardScreen Golden', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _buildGoldenApp(child: const AdminDashboardScreen()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await expectLater(
      find.byType(AdminDashboardScreen),
      matchesGoldenFile('goldens/flutter_admin_dashboard.png'),
    );
  });
}

class _SilentUpdateNotifier extends UpdateNotifier {
  @override
  Future<void> checkForUpdates({bool force = false}) async {}
}
