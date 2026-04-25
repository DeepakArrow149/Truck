import 'package:flutter_test/flutter_test.dart';
import 'package:truck_trip/features/vehicles/expiry.dart';

void main() {
  group('ExpiryStatus.compute', () {
    final DateTime now = DateTime(2026, 4, 25);

    test('null expiry returns unset', () {
      final s = ExpiryStatus.compute(null, now: now);
      expect(s.severity, ExpirySeverity.unset);
      expect(s.daysLeft, isNull);
    });

    test('past date returns expired with negative daysLeft', () {
      final s = ExpiryStatus.compute(DateTime(2026, 4, 20), now: now);
      expect(s.severity, ExpirySeverity.expired);
      expect(s.daysLeft, -5);
      expect(s.label, contains('5 days ago'));
    });

    test('today returns dueSoon with daysLeft = 0', () {
      final s = ExpiryStatus.compute(DateTime(2026, 4, 25), now: now);
      expect(s.severity, ExpirySeverity.dueSoon);
      expect(s.daysLeft, 0);
      expect(s.label, 'Expires today');
    });

    test('within 30 days is dueSoon', () {
      final s = ExpiryStatus.compute(DateTime(2026, 5, 20), now: now);
      expect(s.severity, ExpirySeverity.dueSoon);
      expect(s.daysLeft, 25);
    });

    test('exactly 30 days away is still dueSoon', () {
      final s = ExpiryStatus.compute(DateTime(2026, 5, 25), now: now);
      expect(s.severity, ExpirySeverity.dueSoon);
      expect(s.daysLeft, 30);
    });

    test('31+ days away is ok', () {
      final s = ExpiryStatus.compute(DateTime(2026, 5, 26), now: now);
      expect(s.severity, ExpirySeverity.ok);
      expect(s.daysLeft, 31);
    });

    test('singular vs plural day wording', () {
      final a = ExpiryStatus.compute(DateTime(2026, 4, 26), now: now);
      expect(a.label, 'Expires in 1 day');
      final b = ExpiryStatus.compute(DateTime(2026, 4, 27), now: now);
      expect(b.label, 'Expires in 2 days');
    });
  });
}
