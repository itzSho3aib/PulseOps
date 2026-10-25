import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulseops_flutter/main.dart';

void main() {
  testWidgets('PulseOps smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: PulseOpsApp()));
    expect(find.byType(PulseOpsApp), findsOneWidget);
  });
}
