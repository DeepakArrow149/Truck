import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../trips/trip_providers.dart';
import 'aggregate_repository.dart';
import 'aggregates.dart';

final aggregateRepositoryProvider =
    Provider<AggregateRepository>((ref) => const AggregateRepository());

final periodSummaryProvider =
    FutureProvider.family<PeriodSummary, DateRange>((ref, range) async {
  ref.watch(tripsVersionProvider);
  final repo = ref.watch(aggregateRepositoryProvider);
  return repo.summaryForRange(range);
});

class TrailingMonthsRequest {
  const TrailingMonthsRequest({required this.now, required this.months});
  final DateTime now;
  final int months;

  @override
  bool operator ==(Object other) =>
      other is TrailingMonthsRequest &&
      other.now.year == now.year &&
      other.now.month == now.month &&
      other.months == months;

  @override
  int get hashCode => Object.hash(now.year, now.month, months);
}

final trailingMonthlySummariesProvider = FutureProvider.family<
    List<PeriodSummary>, TrailingMonthsRequest>((ref, req) async {
  ref.watch(tripsVersionProvider);
  final repo = ref.watch(aggregateRepositoryProvider);
  return repo.trailingMonthlySummaries(now: req.now, months: req.months);
});

final periodExpensesByCategoryProvider =
    FutureProvider.family<Map<String, double>, DateRange>((ref, range) async {
  ref.watch(tripsVersionProvider);
  final repo = ref.watch(aggregateRepositoryProvider);
  return repo.expensesByCategory(range);
});

final mileageTrendProvider =
    FutureProvider.family<List<MileagePoint>, DateRange>((ref, range) async {
  ref.watch(tripsVersionProvider);
  final repo = ref.watch(aggregateRepositoryProvider);
  return repo.mileageTrend(range);
});
