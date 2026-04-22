import 'trip.dart';

/// Derived P&L view for a trip. Commission is computed from the snapshot
/// stored on the trip, not from current settings.
class TripPnl {
  const TripPnl({
    required this.trip,
    required this.fuelTotal,
    required this.expenseTotal,
    required this.commission,
    required this.distanceKm,
    required this.mileage,
  });

  final Trip trip;
  final double fuelTotal;
  final double expenseTotal;
  final double commission;
  final double distanceKm;

  /// km per unit of fuel (L for diesel/petrol, kg for CNG). null if no fuel.
  final double? mileage;

  double get bookingAmount => trip.bookingAmount;

  double get netProfit =>
      bookingAmount - fuelTotal - expenseTotal - commission;

  double get totalCosts => fuelTotal + expenseTotal + commission;

  double get receivableBalance =>
      bookingAmount - trip.advanceReceived - trip.balanceReceived;
}
