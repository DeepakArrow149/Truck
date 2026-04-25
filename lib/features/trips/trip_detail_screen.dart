import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/location_service.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/expense.dart';
import '../../shared/models/fuel_entry.dart';
import '../../shared/models/trip.dart';
import '../../shared/widgets/labeled_row.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/status_chip.dart';
import '../expenses/expense_entry_screen.dart';
import '../expenses/expense_providers.dart';
import '../fuel/fuel_entry_screen.dart';
import '../fuel/fuel_providers.dart';
import '../reports/trip_pnl_screen.dart';
import '../reports/trip_sheet_export.dart';
import 'trip_providers.dart';

class TripDetailScreen extends ConsumerWidget {
  const TripDetailScreen({super.key, required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripAsync = ref.watch(tripByIdProvider(tripId));
    final fuelAsync = ref.watch(fuelListProvider(tripId));
    final expenseAsync = ref.watch(expenseListProvider(tripId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip details'),
        actions: [
          IconButton(
            tooltip: 'Share PDF',
            onPressed: () =>
                TripSheetExport.share(context, ref, tripId: tripId),
            icon: const Icon(Icons.share_outlined),
          ),
          IconButton(
            tooltip: 'P&L',
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => TripPnlScreen(tripId: tripId),
              ),
            ),
            icon: const Icon(Icons.analytics_outlined),
          ),
        ],
      ),
      body: tripAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (trip) {
          if (trip == null) {
            return const Center(child: Text('Trip not found'));
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.read(tripsVersionProvider.notifier).state++;
              await ref.read(tripByIdProvider(tripId).future);
            },
            child: ListView(
              children: [
                _Header(trip: trip),
                SectionHeader(
                  title: 'Trip status',
                  trailing: TripStatusChip(status: trip.status),
                ),
                _StatusActions(trip: trip),
                const SectionHeader(title: 'Fuel entries'),
                _FuelList(async: fuelAsync),
                const SectionHeader(title: 'Expenses'),
                _ExpenseList(async: expenseAsync),
                const SizedBox(height: 80),
              ],
            ),
          );
        },
      ),
      floatingActionButton: tripAsync.maybeWhen(
        data: (trip) {
          if (trip == null || trip.status == TripStatus.closed) {
            return null;
          }
          return _AddMenuFab(tripId: tripId);
        },
        orElse: () => null,
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              trip.providerName,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (trip.providerPhone != null)
              Text(trip.providerPhone!,
                  style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 12),
            LabeledRow(
              label: 'Booking date',
              value: Formatters.date(trip.bookingDate),
            ),
            LabeledRow(
              label: 'Booking amount',
              value: Formatters.currency(trip.bookingAmount),
              emphasize: true,
            ),
            LabeledRow(
              label: 'Advance received',
              value: Formatters.currency(trip.advanceReceived),
            ),
            if (trip.materialType != null)
              LabeledRow(label: 'Material', value: trip.materialType!),
            if (trip.weightTons != null)
              LabeledRow(
                label: 'Weight',
                value: '${Formatters.number(trip.weightTons!)} tons',
              ),
            if (trip.pickupAddress != null && trip.pickupAddress!.isNotEmpty)
              LabeledRow(label: 'Pickup', value: trip.pickupAddress!),
            if (trip.pickupLat != null && trip.pickupLng != null)
              LabeledRow(
                label: 'Pickup GPS',
                value:
                    '${trip.pickupLat!.toStringAsFixed(5)}, ${trip.pickupLng!.toStringAsFixed(5)}',
              ),
            if (trip.startOdometer != null)
              LabeledRow(
                label: 'Start odometer',
                value: '${Formatters.integer(trip.startOdometer!)} km',
              ),
            if (trip.endOdometer != null)
              LabeledRow(
                label: 'End odometer',
                value: '${Formatters.integer(trip.endOdometer!)} km',
              ),
            if (trip.distanceKm != null)
              LabeledRow(
                label: 'Distance',
                value: '${Formatters.integer(trip.distanceKm!)} km',
                emphasize: true,
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusActions extends ConsumerWidget {
  const _StatusActions({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<TripStatus> next = trip.status.nextStates;
    if (next.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Text(
          'This trip is closed. No further actions.',
          style: TextStyle(fontStyle: FontStyle.italic),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: next
            .map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FilledButton.icon(
                  icon: Icon(_iconFor(s)),
                  label: Text(_actionLabel(s)),
                  onPressed: () => _advance(context, ref, s),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  IconData _iconFor(TripStatus s) {
    switch (s) {
      case TripStatus.loaded:
        return Icons.inbox;
      case TripStatus.inTransit:
        return Icons.local_shipping;
      case TripStatus.dispatched:
        return Icons.flag;
      case TripStatus.closed:
        return Icons.check_circle;
      case TripStatus.created:
        return Icons.circle_outlined;
    }
  }

  String _actionLabel(TripStatus to) {
    switch (to) {
      case TripStatus.loaded:
        return 'Mark Loaded (pickup)';
      case TripStatus.inTransit:
        return 'Start trip (In Transit)';
      case TripStatus.dispatched:
        return 'Mark Dispatched (drop-off)';
      case TripStatus.closed:
        return 'Close trip (settle)';
      case TripStatus.created:
        return 'Reset';
    }
  }

  Future<void> _advance(
    BuildContext context,
    WidgetRef ref,
    TripStatus target,
  ) async {
    // Dropoff transitions need GPS + optional end odometer + balance.
    if (target == TripStatus.dispatched) {
      await _dispatchFlow(context, ref);
    } else if (target == TripStatus.closed) {
      await _closeFlow(context, ref);
    } else {
      await ref.read(tripRepositoryProvider).updateStatus(trip.id, target);
      ref.read(tripsVersionProvider.notifier).state++;
    }
  }

  Future<void> _dispatchFlow(BuildContext context, WidgetRef ref) async {
    final odometerCtl = TextEditingController(
      text: trip.endOdometer?.toStringAsFixed(0) ?? '',
    );
    final balanceCtl = TextEditingController(
      text: trip.balanceReceived.toStringAsFixed(0),
    );
    GeoPoint? geo;
    final messenger = ScaffoldMessenger.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Mark Dispatched'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(Icons.my_location),
                  label: Text(
                    geo == null ? 'Capture drop-off GPS' : 'GPS: $geo',
                  ),
                  onPressed: () async {
                    final p = await LocationService.currentPosition();
                    if (p == null) {
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text(
                              'GPS unavailable. Enable location & retry.'),
                        ),
                      );
                    } else {
                      setState(() => geo = p);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: odometerCtl,
                  decoration: const InputDecoration(
                    labelText: 'End odometer (km)',
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: balanceCtl,
                  decoration: const InputDecoration(
                    labelText: 'Balance received (₹)',
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (result != true) return;

    final double? endOdo = double.tryParse(odometerCtl.text.trim());
    if (endOdo != null && trip.startOdometer != null &&
        endOdo < trip.startOdometer!) {
      messenger.showSnackBar(
        const SnackBar(
          content:
              Text('End odometer cannot be less than start odometer.'),
        ),
      );
      return;
    }

    final Trip updated = trip.copyWith(
      status: TripStatus.dispatched,
      endOdometer: endOdo,
      balanceReceived:
          double.tryParse(balanceCtl.text.trim()) ?? trip.balanceReceived,
      dropoffLat: geo?.lat ?? trip.dropoffLat,
      dropoffLng: geo?.lng ?? trip.dropoffLng,
      dropoffTime: geo != null ? DateTime.now() : trip.dropoffTime,
    );
    await ref.read(tripRepositoryProvider).update(updated);
    ref.read(tripsVersionProvider.notifier).state++;
  }

  Future<void> _closeFlow(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Close trip?'),
        content: const Text(
          'Closing the trip finalizes P&L. You can still view but not edit.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Close trip'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await ref
        .read(tripRepositoryProvider)
        .updateStatus(trip.id, TripStatus.closed);
    ref.read(tripsVersionProvider.notifier).state++;
  }
}

class _FuelList extends StatelessWidget {
  const _FuelList({required this.async});

  final AsyncValue<List<FuelEntry>> async;

  @override
  Widget build(BuildContext context) {
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text('Error: $e'),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('No fuel entries yet.'),
          );
        }
        return Column(
          children: items.map((f) => _FuelTile(entry: f)).toList(),
        );
      },
    );
  }
}

class _FuelTile extends StatelessWidget {
  const _FuelTile({required this.entry});
  final FuelEntry entry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.local_gas_station)),
        title: Text(
          '${entry.fuelType.label} · ${Formatters.number(entry.quantity)} ${entry.fuelType.unit}',
        ),
        subtitle: Text(
          '${Formatters.dateTime(entry.createdAt)}'
          '${entry.stationName != null ? ' · ${entry.stationName}' : ''}',
        ),
        trailing: Text(
          Formatters.currency(entry.amount),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        onTap: entry.billImagePath == null
            ? null
            : () => _openImage(context, entry.billImagePath!),
      ),
    );
  }
}

class _ExpenseList extends StatelessWidget {
  const _ExpenseList({required this.async});

  final AsyncValue<List<Expense>> async;

  @override
  Widget build(BuildContext context) {
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: Text('Error: $e'),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('No expenses yet.'),
          );
        }
        return Column(
          children: items.map((e) => _ExpenseTile(expense: e)).toList(),
        );
      },
    );
  }
}

class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({required this.expense});
  final Expense expense;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.receipt_long)),
        title: Text(expense.category),
        subtitle: Text(
          '${Formatters.dateTime(expense.createdAt)}'
          '${expense.notes != null && expense.notes!.isNotEmpty ? ' · ${expense.notes}' : ''}',
        ),
        trailing: Text(
          Formatters.currency(expense.amount),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        onTap: expense.billImagePath == null
            ? null
            : () => _openImage(context, expense.billImagePath!),
      ),
    );
  }
}

void _openImage(BuildContext context, String path) {
  Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Bill')),
        body: Center(child: Image.file(File(path))),
      ),
    ),
  );
}

class _AddMenuFab extends StatelessWidget {
  const _AddMenuFab({required this.tripId});
  final String tripId;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: () => _showMenu(context),
      icon: const Icon(Icons.add),
      label: const Text('Add'),
    );
  }

  void _showMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.local_gas_station),
              title: const Text('Add fuel entry'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => FuelEntryScreen(tripId: tripId),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long),
              title: const Text('Add expense'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => ExpenseEntryScreen(tripId: tripId),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
