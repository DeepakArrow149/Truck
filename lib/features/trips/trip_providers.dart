import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/enums.dart';
import '../../shared/models/trip.dart';
import '../../shared/models/trip_pnl.dart';
import '../expenses/expense_repository.dart';
import '../fuel/fuel_repository.dart';
import 'trip_repository.dart';

final tripRepositoryProvider =
    Provider<TripRepository>((ref) => const TripRepository());

final fuelRepositoryProvider =
    Provider<FuelRepository>((ref) => const FuelRepository());

final expenseRepositoryProvider =
    Provider<ExpenseRepository>((ref) => const ExpenseRepository());

/// Bumping this counter forces dependent providers to refetch.
final tripsVersionProvider = StateProvider<int>((ref) => 0);

final tripListProvider = FutureProvider<List<Trip>>((ref) async {
  ref.watch(tripsVersionProvider);
  final TripRepository repo = ref.watch(tripRepositoryProvider);
  return repo.listAll();
});

final activeTripsProvider = FutureProvider<List<Trip>>((ref) async {
  final trips = await ref.watch(tripListProvider.future);
  return trips.where((t) => t.status.isActive).toList();
});

final closedTripsProvider = FutureProvider<List<Trip>>((ref) async {
  final trips = await ref.watch(tripListProvider.future);
  return trips.where((t) => t.status == TripStatus.closed).toList();
});

final tripByIdProvider =
    FutureProvider.family<Trip?, String>((ref, id) async {
  ref.watch(tripsVersionProvider);
  final TripRepository repo = ref.watch(tripRepositoryProvider);
  return repo.byId(id);
});

final tripPnlProvider =
    FutureProvider.family<TripPnl, String>((ref, tripId) async {
  ref.watch(tripsVersionProvider);

  final TripRepository tripRepo = ref.watch(tripRepositoryProvider);
  final FuelRepository fuelRepo = ref.watch(fuelRepositoryProvider);
  final ExpenseRepository expenseRepo = ref.watch(expenseRepositoryProvider);

  final Trip? trip = await tripRepo.byId(tripId);
  if (trip == null) {
    throw StateError('Trip $tripId not found');
  }

  final double fuelTotal = await fuelRepo.totalForTrip(tripId);
  final double fuelQty = await fuelRepo.totalQuantityForTrip(tripId);
  final double expenseTotal = await expenseRepo.totalForTrip(tripId);

  final double distanceKm = trip.distanceKm ?? 0;
  final double? mileage =
      fuelQty > 0 && distanceKm > 0 ? distanceKm / fuelQty : null;

  final double commission = trip.commissionRule.compute(
    bookingAmount: trip.bookingAmount,
    fuelTotal: fuelTotal,
    expenseTotal: expenseTotal,
    distanceKm: distanceKm,
  );

  return TripPnl(
    trip: trip,
    fuelTotal: fuelTotal,
    expenseTotal: expenseTotal,
    commission: commission,
    distanceKm: distanceKm,
    mileage: mileage,
  );
});
