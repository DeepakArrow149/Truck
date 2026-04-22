import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/expense.dart';
import '../trips/trip_providers.dart';

final expenseListProvider =
    FutureProvider.family<List<Expense>, String>((ref, tripId) async {
  ref.watch(tripsVersionProvider);
  final repo = ref.watch(expenseRepositoryProvider);
  return repo.listForTrip(tripId);
});

final expenseByCategoryProvider =
    FutureProvider.family<Map<String, double>, String>((ref, tripId) async {
  ref.watch(tripsVersionProvider);
  final repo = ref.watch(expenseRepositoryProvider);
  return repo.byCategoryForTrip(tripId);
});
