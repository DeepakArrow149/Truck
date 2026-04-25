import 'package:sqflite/sqflite.dart';

import '../../core/db/database_helper.dart';
import '../../shared/models/commission_rule.dart';
import 'aggregates.dart';

class AggregateRepository {
  const AggregateRepository();

  /// Builds a summary over all trips whose booking_date falls in [range].
  /// Commission is recomputed per trip from its stored rule snapshot plus
  /// the actual fuel + expense totals so numbers always reflect current data.
  Future<PeriodSummary> summaryForRange(DateRange range) async {
    final Database db = await DatabaseHelper.instance();

    // Pull the lightweight financial shape for each trip in range.
    final trips = await db.rawQuery(
      '''
      SELECT
        t.id              AS id,
        t.booking_amount  AS booking_amount,
        t.start_odometer  AS start_odometer,
        t.end_odometer    AS end_odometer,
        t.commission_rule_snapshot AS rule,
        COALESCE((SELECT SUM(amount)   FROM fuel_entries WHERE trip_id = t.id), 0) AS fuel_total,
        COALESCE((SELECT SUM(quantity) FROM fuel_entries WHERE trip_id = t.id), 0) AS fuel_qty,
        COALESCE((SELECT SUM(amount)   FROM expenses     WHERE trip_id = t.id), 0) AS expense_total
      FROM trips t
      WHERE t.booking_date >= ? AND t.booking_date < ?
      ''',
      <Object?>[range.startMs, range.endMs],
    );

    double bookingTotal = 0;
    double fuelTotal = 0;
    double fuelQty = 0;
    double expenseTotal = 0;
    double commissionTotal = 0;
    double distanceKm = 0;

    for (final row in trips) {
      final double booking = (row['booking_amount']! as num).toDouble();
      final double fuel = (row['fuel_total']! as num).toDouble();
      final double fuelQuantity = (row['fuel_qty']! as num).toDouble();
      final double expense = (row['expense_total']! as num).toDouble();
      final double? startOdo = (row['start_odometer'] as num?)?.toDouble();
      final double? endOdo = (row['end_odometer'] as num?)?.toDouble();
      final double dist = (startOdo != null && endOdo != null && endOdo >= startOdo)
          ? endOdo - startOdo
          : 0;
      final CommissionRule rule =
          CommissionRule.fromJson(row['rule'] as String?);

      bookingTotal += booking;
      fuelTotal += fuel;
      fuelQty += fuelQuantity;
      expenseTotal += expense;
      distanceKm += dist;
      commissionTotal += rule.compute(
        bookingAmount: booking,
        fuelTotal: fuel,
        expenseTotal: expense,
        distanceKm: dist,
      );
    }

    return PeriodSummary(
      range: range,
      tripCount: trips.length,
      bookingTotal: bookingTotal,
      fuelTotal: fuelTotal,
      fuelQuantityTotal: fuelQty,
      expenseTotal: expenseTotal,
      commissionTotal: commissionTotal,
      distanceKm: distanceKm,
    );
  }

  /// Returns the last [months] monthly summaries ending at the month
  /// containing [now], most recent first.
  Future<List<PeriodSummary>> trailingMonthlySummaries({
    required DateTime now,
    int months = 6,
  }) async {
    final List<PeriodSummary> out = <PeriodSummary>[];
    for (int i = 0; i < months; i++) {
      final DateTime ref = DateTime(now.year, now.month - i, 1);
      out.add(await summaryForRange(DateRange.monthOf(ref)));
    }
    return out;
  }

  /// Per-category expense totals across all trips whose booking_date falls
  /// in [range]. Returns a map ordered by total desc.
  Future<Map<String, double>> expensesByCategory(DateRange range) async {
    final Database db = await DatabaseHelper.instance();
    final rows = await db.rawQuery(
      '''
      SELECT e.category AS category, SUM(e.amount) AS total
      FROM expenses e
      INNER JOIN trips t ON e.trip_id = t.id
      WHERE t.booking_date >= ? AND t.booking_date < ?
      GROUP BY e.category
      ORDER BY total DESC
      ''',
      <Object?>[range.startMs, range.endMs],
    );
    return <String, double>{
      for (final r in rows)
        r['category']! as String: (r['total']! as num).toDouble(),
    };
  }

  /// Per-trip mileage points (km per unit of fuel) for trips in [range] that
  /// have a non-zero distance and fuel total. Ordered by booking date ASC.
  Future<List<MileagePoint>> mileageTrend(DateRange range) async {
    final Database db = await DatabaseHelper.instance();
    final rows = await db.rawQuery(
      '''
      SELECT
        t.id             AS id,
        t.booking_date   AS booking_date,
        t.start_odometer AS start_odometer,
        t.end_odometer   AS end_odometer,
        COALESCE((SELECT SUM(quantity) FROM fuel_entries WHERE trip_id = t.id), 0) AS fuel_qty
      FROM trips t
      WHERE t.booking_date >= ? AND t.booking_date < ?
        AND t.start_odometer IS NOT NULL
        AND t.end_odometer   IS NOT NULL
      ORDER BY t.booking_date ASC
      ''',
      <Object?>[range.startMs, range.endMs],
    );

    final List<MileagePoint> out = <MileagePoint>[];
    for (final r in rows) {
      final double start = (r['start_odometer']! as num).toDouble();
      final double end = (r['end_odometer']! as num).toDouble();
      final double qty = (r['fuel_qty']! as num).toDouble();
      final double distance = end - start;
      if (distance <= 0 || qty <= 0) continue;
      out.add(
        MileagePoint(
          date:
              DateTime.fromMillisecondsSinceEpoch(r['booking_date']! as int),
          mileage: distance / qty,
        ),
      );
    }
    return out;
  }
}

class MileagePoint {
  const MileagePoint({required this.date, required this.mileage});
  final DateTime date;
  final double mileage;
}
