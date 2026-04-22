import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/fuel_entry.dart';
import '../trips/trip_providers.dart';

final fuelListProvider =
    FutureProvider.family<List<FuelEntry>, String>((ref, tripId) async {
  ref.watch(tripsVersionProvider);
  final repo = ref.watch(fuelRepositoryProvider);
  return repo.listForTrip(tripId);
});
