import '../../shared/models/commission_rule.dart';

/// Inclusive [start], exclusive [end].
class DateRange {
  const DateRange({required this.start, required this.end});
  final DateTime start;
  final DateTime end;

  /// Range for the calendar month containing [ref] in local time.
  factory DateRange.monthOf(DateTime ref) {
    final DateTime start = DateTime(ref.year, ref.month, 1);
    final DateTime end = DateTime(ref.year, ref.month + 1, 1);
    return DateRange(start: start, end: end);
  }

  bool contains(DateTime t) =>
      !t.isBefore(start) && t.isBefore(end);

  int get startMs => start.millisecondsSinceEpoch;
  int get endMs => end.millisecondsSinceEpoch;
}

/// Aggregated totals for a date range.
class PeriodSummary {
  const PeriodSummary({
    required this.range,
    required this.tripCount,
    required this.bookingTotal,
    required this.fuelTotal,
    required this.fuelQuantityTotal,
    required this.expenseTotal,
    required this.commissionTotal,
    required this.distanceKm,
  });

  final DateRange range;
  final int tripCount;
  final double bookingTotal;
  final double fuelTotal;
  final double fuelQuantityTotal;
  final double expenseTotal;
  final double commissionTotal;
  final double distanceKm;

  double get netProfit =>
      bookingTotal - fuelTotal - expenseTotal - commissionTotal;

  double get totalCosts => fuelTotal + expenseTotal + commissionTotal;

  /// km per unit of fuel. Null if either side is zero.
  double? get averageMileage {
    if (fuelQuantityTotal <= 0 || distanceKm <= 0) return null;
    return distanceKm / fuelQuantityTotal;
  }
}

/// Helper used by the aggregation repo to compute commission for each trip
/// from its stored snapshot — without pulling the whole Trip object in.
class TripFinancialRow {
  const TripFinancialRow({
    required this.bookingAmount,
    required this.fuelTotal,
    required this.expenseTotal,
    required this.distanceKm,
    required this.commissionRule,
  });

  final double bookingAmount;
  final double fuelTotal;
  final double expenseTotal;
  final double distanceKm;
  final CommissionRule commissionRule;

  double get commission => commissionRule.compute(
        bookingAmount: bookingAmount,
        fuelTotal: fuelTotal,
        expenseTotal: expenseTotal,
        distanceKm: distanceKm,
      );
}
