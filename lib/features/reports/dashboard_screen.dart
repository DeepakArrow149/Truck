import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/trip.dart';
import '../../shared/widgets/section_header.dart';
import '../trips/trip_providers.dart';
import 'monthly_summary_screen.dart';
import 'trip_pnl_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tripsAsync = ref.watch(tripListProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Monthly summary',
            icon: const Icon(Icons.insights_outlined),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => const MonthlySummaryScreen(),
              ),
            ),
          ),
        ],
      ),
      body: tripsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (trips) {
          final totalBooking =
              trips.fold<double>(0, (sum, t) => sum + t.bookingAmount);
          final active = trips.where((t) => t.status.isActive).length;
          final closed =
              trips.where((t) => t.status == TripStatus.closed).length;

          return ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: _Stat(
                        label: 'Active trips',
                        value: '$active',
                        icon: Icons.local_shipping,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Stat(
                        label: 'Closed trips',
                        value: '$closed',
                        icon: Icons.check_circle,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _Stat(
                  label: 'Total booking value',
                  value: Formatters.currency(totalBooking),
                  icon: Icons.account_balance,
                  wide: true,
                ),
              ),
              const SectionHeader(title: 'Recent trips'),
              if (trips.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text('No trips yet. Create one from the Trips tab.'),
                )
              else
                ...trips.take(8).map((t) => _RecentTile(trip: t)),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.icon,
    this.wide = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentTile extends StatelessWidget {
  const _RecentTile({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor:
              Theme.of(context).colorScheme.primaryContainer,
          child: Icon(
            Icons.local_shipping,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),
        title: Text(trip.providerName),
        subtitle: Text(
          '${Formatters.date(trip.bookingDate)} · ${trip.status.label}',
        ),
        trailing: Text(
          Formatters.currency(trip.bookingAmount),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => TripPnlScreen(tripId: trip.id),
          ),
        ),
      ),
    );
  }
}
