import 'package:flutter_test/flutter_test.dart';
import 'package:truck_trip/shared/models/commission_rule.dart';

void main() {
  group('CommissionRule.compute', () {
    test('fixed is independent of booking/fuel/expense/distance', () {
      const rule = CommissionRule(type: CommissionType.fixed, value: 2000);
      expect(
        rule.compute(
          bookingAmount: 50000,
          fuelTotal: 10000,
          expenseTotal: 5000,
          distanceKm: 400,
        ),
        2000,
      );
    });

    test('percentOfBooking scales with booking amount', () {
      const rule =
          CommissionRule(type: CommissionType.percentOfBooking, value: 8);
      expect(
        rule.compute(
          bookingAmount: 50000,
          fuelTotal: 0,
          expenseTotal: 0,
          distanceKm: 0,
        ),
        4000,
      );
    });

    test('perKm multiplies rate × distance', () {
      const rule = CommissionRule(type: CommissionType.perKm, value: 3);
      expect(
        rule.compute(
          bookingAmount: 0,
          fuelTotal: 0,
          expenseTotal: 0,
          distanceKm: 420,
        ),
        1260,
      );
    });

    test('percentOfProfit uses (booking − fuel − expense)', () {
      const rule =
          CommissionRule(type: CommissionType.percentOfProfit, value: 20);
      expect(
        rule.compute(
          bookingAmount: 50000,
          fuelTotal: 10000,
          expenseTotal: 5000,
          distanceKm: 0,
        ),
        7000, // 20% of 35000
      );
    });

    test('percentOfProfit is zero when pre-commission profit is negative', () {
      const rule =
          CommissionRule(type: CommissionType.percentOfProfit, value: 20);
      expect(
        rule.compute(
          bookingAmount: 10000,
          fuelTotal: 8000,
          expenseTotal: 4000,
          distanceKm: 0,
        ),
        0,
      );
    });
  });

  group('CommissionRule JSON round-trip', () {
    test('serializes and deserializes without loss', () {
      const original =
          CommissionRule(type: CommissionType.perKm, value: 3.5);
      final decoded = CommissionRule.fromJson(original.toJson());
      expect(decoded.type, original.type);
      expect(decoded.value, original.value);
    });

    test('falls back to default for malformed JSON', () {
      final decoded = CommissionRule.fromJson('not-json');
      expect(decoded.type, CommissionRule.defaultRule.type);
      expect(decoded.value, CommissionRule.defaultRule.value);
    });
  });
}
