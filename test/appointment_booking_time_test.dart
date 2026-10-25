import 'package:flutter_test/flutter_test.dart';
import 'package:pulseops_flutter/features/appointments/providers/appointments_provider.dart';

void main() {
  final now = DateTime(2026, 10, 23, 4, 30);

  group('validateBookingDateTime', () {
    test('accepts a later slot today even though the date is midnight', () {
      expect(
        validateBookingDateTime(DateTime(2026, 10, 23), '10:30', now: now),
        isNull,
      );
    });

    test('rejects a calendar day in the past', () {
      expect(
        validateBookingDateTime(DateTime(2026, 10, 22), '10:30', now: now),
        'لا يمكن حجز موعد في تاريخ سابق.',
      );
    });

    test('rejects a slot that already passed today', () {
      expect(
        validateBookingDateTime(DateTime(2026, 10, 23), '04:00', now: now),
        'هذا الوقت مضى بالفعل. اختر موعدًا لاحقًا اليوم أو يومًا آخر.',
      );
    });

    test('accepts any slot on a future day', () {
      expect(
        validateBookingDateTime(DateTime(2026, 10, 24), '08:00', now: now),
        isNull,
      );
    });

    test('requires a time slot', () {
      expect(
        validateBookingDateTime(DateTime(2026, 10, 24), '  ', now: now),
        'يرجى اختيار وقت متاح.',
      );
    });
  });
}
