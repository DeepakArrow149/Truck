import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../shared/models/trip.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/status_chip.dart';
import 'create_trip_screen.dart';
import 'trip_detail_screen.dart';
import 'trip_providers.dart';

class TripsListScreen extends ConsumerStatefulWidget {
  const TripsListScreen({super.key});

  @override
  ConsumerState<TripsListScreen> createState() => _TripsListScreenState();
}

class _TripsListScreenState extends ConsumerState<TripsListScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(activeTripsProvider);
    final closed = ref.watch(closedTripsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trips'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Active'),
            Tab(text: 'Closed'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _buildList(
            active,
            emptyTitle: 'No active trips',
            emptyMessage: 'Tap + to create a new trip.',
          ),
          _buildList(
            closed,
            emptyTitle: 'No closed trips yet',
            emptyMessage: 'Closed trips appear here with final P&L.',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.add),
        label: const Text('New Trip'),
      ),
    );
  }

  Widget _buildList(
    AsyncValue<List<Trip>> async, {
    required String emptyTitle,
    required String emptyMessage,
  }) {
    return async.when(
      data: (trips) {
        if (trips.isEmpty) {
          return EmptyState(
            icon: Icons.local_shipping_outlined,
            title: emptyTitle,
            message: emptyMessage,
            actionLabel: 'Create trip',
            onAction: _openCreate,
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            ref.read(tripsVersionProvider.notifier).state++;
            await ref.read(tripListProvider.future);
          },
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: trips.length,
            itemBuilder: (context, i) => _TripTile(trip: trips[i]),
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  void _openCreate() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const CreateTripScreen()),
    );
  }
}

class _TripTile extends StatelessWidget {
  const _TripTile({required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => TripDetailScreen(tripId: trip.id),
          ),
        ),
        title: Text(
          trip.providerName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(Formatters.date(trip.bookingDate)),
              if (trip.pickupAddress != null &&
                  trip.pickupAddress!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  trip.pickupAddress!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              Formatters.currency(trip.bookingAmount),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            TripStatusChip(status: trip.status),
          ],
        ),
      ),
    );
  }
}
