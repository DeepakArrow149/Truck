import 'package:flutter_test/flutter_test.dart';
import 'package:truck_trip/features/reports/aggregates.dart';
import 'package:truck_trip/shared/models/commission_rule.dart';

void main() {
  group('DateRange.monthOf', () {
    test('spans a calendar month (inclusive start, exclusive end)', () {
      final r = DateRange.monthOf(DateTime(2026, 4, 17));
      expect(r.start, DateTime(2026, 4, 1));
      expect(r.end, DateTime(2026, 5, 1));
      expect(r.contains(DateTime(2026, 4, 1)), isTrue);
      expect(r.contains(DateTime(2026, 4, 30, 23, 59, 59)), isTrue);
      expect(r.contains(DateTime(2026, 5, 1)), isFalse);
      expect(r.contains(DateTime(2026, 3, 31, 23, 59)), isFalse);
    });

    test('handles December rollover correctly', () {
      final r = DateRange.monthOf(DateTime(2026, 12, 5));
      expect(r.start, DateTime(2026, 12, 1));
      expect(r.end, DateTime(2027, 1, 1));
    });
  });

  group('PeriodSummary derived values', () {
    final DateRange range = DateRange.monthOf(DateTime(2026, 1, 1));

    test('netProfit = booking - fuel - expense - commission', () {
      final s = PeriodSummary(
        range: range,
        tripCount: 3,
        bookingTotal: 100000,
        fuelTotal: 30000,
        fuelQuantityTotal: 300,
        expenseTotal: 15000,
        commissionTotal: 10000,
        distanceKm: 2400,
      );
      expect(s.netProfit, 45000);
      expect(s.totalCosts, 55000);
    });

    test('averageMileage = distance / fuelQuantity', () {
      final s = PeriodSummary(
        range: range,
        tripCount: 1,
        bookingTotal: 0,
        fuelTotal: 0,
        fuelQuantityTotal: 200,
        expenseTotal: 0,
        commissionTotal: 0,
        distanceKm: 1000,
      );
      expect(s.averageMileage, 5.0);
    });

    test('averageMileage is null when fuel or distance is zero', () {
      final noFuel = PeriodSummary(
        range: range,
        tripCount: 1,
        bookingTotal: 0,
        fuelTotal: 0,
        fuelQuantityTotal: 0,
        expenseTotal: 0,
        commissionTotal: 0,
        distanceKm: 1000,
      );
      final noDistance = PeriodSummary(
        range: range,
        tripCount: 1,
        bookingTotal: 0,
        fuelTotal: 0,
        fuelQuantityTotal: 200,
        expenseTotal: 0,
        commissionTotal: 0,
        distanceKm: 0,
      );
      expect(noFuel.averageMileage, isNull);
      expect(noDistance.averageMileage, isNull);
    });
  });

  group('TripFinancialRow.commission', () {
    test('uses the stored rule with actual fuel + expense + distance', () {
      const rule = CommissionRule(
        type: CommissionType.percentOfProfit,
        value: 20,
      );
      const row = TripFinancialRow(
        bookingAmount: 50000,
        fuelTotal: 10000,
        expenseTotal: 5000,
        distanceKm: 400,
        commissionRule: rule,
      );
      // 20% of (50000 - 10000 - 5000) = 7000
      expect(row.commission, 7000);
    });
  });
}
