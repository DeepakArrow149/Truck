import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../shared/models/commission_rule.dart';
import '../../shared/widgets/labeled_row.dart';
import '../../shared/widgets/section_header.dart';
import '../expenses/expense_providers.dart';
import '../trips/trip_providers.dart';
import 'trip_sheet_export.dart';

class TripPnlScreen extends ConsumerWidget {
  const TripPnlScreen({super.key, required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pnlAsync = ref.watch(tripPnlProvider(tripId));
    final categoryAsync = ref.watch(expenseByCategoryProvider(tripId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip P&L'),
        actions: [
          IconButton(
            tooltip: 'Preview / print',
            icon: const Icon(Icons.print_outlined),
            onPressed: () =>
                TripSheetExport.preview(context, ref, tripId: tripId),
          ),
          IconButton(
            tooltip: 'Share PDF',
            icon: const Icon(Icons.share_outlined),
            onPressed: () =>
                TripSheetExport.share(context, ref, tripId: tripId),
          ),
        ],
      ),
      body: pnlAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (pnl) {
          final bool profit = pnl.netProfit >= 0;
          final Color profitColor = profit ? Colors.green.shade800 : Colors.red.shade700;
          return ListView(
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        pnl.trip.providerName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(Formatters.date(pnl.trip.bookingDate)),
                      const SizedBox(height: 16),
                      LabeledRow(
                        label: 'Booking amount',
                        value: Formatters.currency(pnl.bookingAmount),
                        emphasize: true,
                      ),
                      LabeledRow(
                        label: 'Fuel total',
                        value: '− ${Formatters.currency(pnl.fuelTotal)}',
                      ),
                      LabeledRow(
                        label: 'Expenses total',
                        value: '− ${Formatters.currency(pnl.expenseTotal)}',
                      ),
                      LabeledRow(
                        label:
                            'Commission (${_ruleLabel(pnl.trip.commissionRule)})',
                        value: '− ${Formatters.currency(pnl.commission)}',
                      ),
                      const Divider(height: 24),
                      LabeledRow(
                        label: 'Net profit',
                        value: Formatters.currency(pnl.netProfit),
                        emphasize: true,
                        valueColor: profitColor,
                      ),
                      const SizedBox(height: 4),
                      LabeledRow(
                        label: 'Total costs',
                        value: Formatters.currency(pnl.totalCosts),
                      ),
                    ],
                  ),
                ),
              ),
              const SectionHeader(title: 'Trip metrics'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      LabeledRow(
                        label: 'Distance',
                        value: pnl.distanceKm > 0
                            ? '${Formatters.integer(pnl.distanceKm)} km'
                            : '—',
                      ),
                      LabeledRow(
                        label: 'Fuel mileage',
                        value: pnl.mileage != null
                            ? '${Formatters.number(pnl.mileage!)} km / unit'
                            : '—',
                      ),
                      LabeledRow(
                        label: 'Advance received',
                        value: Formatters.currency(pnl.trip.advanceReceived),
                      ),
                      LabeledRow(
                        label: 'Balance received',
                        value: Formatters.currency(pnl.trip.balanceReceived),
                      ),
                      LabeledRow(
                        label: 'Outstanding',
                        value: Formatters.currency(pnl.receivableBalance),
                        emphasize: true,
                        valueColor: pnl.receivableBalance > 0
                            ? Colors.orange.shade800
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              const SectionHeader(title: 'Expenses by category'),
              categoryAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Error: $e'),
                ),
                data: (by) {
                  if (by.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text('No expenses recorded.'),
                    );
                  }
                  final entries = by.entries.toList()
                    ..sort((a, b) => b.value.compareTo(a.value));
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          for (final e in entries)
                            LabeledRow(
                              label: e.key,
                              value: Formatters.currency(e.value),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  String _ruleLabel(CommissionRule rule) {
    switch (rule.type) {
      case CommissionType.fixed:
        return 'fixed';
      case CommissionType.percentOfBooking:
        return '${rule.value.toStringAsFixed(1)}% of booking';
      case CommissionType.perKm:
        return '₹${rule.value.toStringAsFixed(1)}/km';
      case CommissionType.percentOfProfit:
        return '${rule.value.toStringAsFixed(1)}% of profit';
    }
  }
}
