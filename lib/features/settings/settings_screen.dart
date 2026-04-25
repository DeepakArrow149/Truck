import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../shared/models/commission_rule.dart';
import '../vehicles/expiry.dart';
import '../vehicles/vehicle_profile_screen.dart';
import 'commission_settings_screen.dart';
import 'settings_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ruleAsync = ref.watch(commissionRuleProvider);
    final vehicleAsync = ref.watch(defaultVehicleProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          vehicleAsync.when(
            loading: () => const ListTile(
              leading: Icon(Icons.local_shipping),
              title: Text('Vehicle profile'),
              subtitle: Text('Loading…'),
            ),
            error: (e, _) => ListTile(
              leading: const Icon(Icons.local_shipping),
              title: const Text('Vehicle profile'),
              subtitle: Text('Error: $e'),
            ),
            data: (v) {
              final worst = _worstExpiry(v.rcExpiry, v.insuranceExpiry, v.fcExpiry);
              return ListTile(
                leading: Icon(Icons.local_shipping, color: worst?.color),
                title: Text(v.regNo),
                subtitle: Text(
                  worst == null
                      ? '${v.fuelType.label} · no document dates set'
                      : '${v.fuelType.label} · ${worst.label}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => const VehicleProfileScreen(),
                  ),
                ),
              );
            },
          ),
          const Divider(height: 1),
          ruleAsync.when(
            loading: () => const ListTile(
              leading: Icon(Icons.handshake),
              title: Text('Driver commission'),
              subtitle: Text('Loading…'),
            ),
            error: (e, _) => ListTile(
              leading: const Icon(Icons.handshake),
              title: const Text('Driver commission'),
              subtitle: Text('Error: $e'),
            ),
            data: (rule) => ListTile(
              leading: const Icon(Icons.handshake),
              title: const Text('Driver commission'),
              subtitle: Text(_summary(rule)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => const CommissionSettingsScreen(),
                ),
              ),
            ),
          ),
          const Divider(height: 1),
          const ListTile(
            leading: Icon(Icons.backup),
            title: Text('Cloud sync'),
            subtitle: Text('Coming in Phase 5 (Firebase / Supabase)'),
            enabled: false,
          ),
          const ListTile(
            leading: Icon(Icons.language),
            title: Text('Language'),
            subtitle: Text('English (Tamil / Hindi coming soon)'),
            enabled: false,
          ),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('About'),
            subtitle: Text('Truck Trip · MVP 0.1'),
          ),
        ],
      ),
    );
  }

  String _summary(CommissionRule rule) {
    switch (rule.type) {
      case CommissionType.fixed:
        return 'Fixed ${Formatters.currency(rule.value)} per trip';
      case CommissionType.percentOfBooking:
        return '${rule.value.toStringAsFixed(1)}% of booking amount';
      case CommissionType.perKm:
        return '₹${rule.value.toStringAsFixed(2)} per km';
      case CommissionType.percentOfProfit:
        return '${rule.value.toStringAsFixed(1)}% of profit';
    }
  }

  /// Returns the most urgent expiry amongst the three, or null if none set.
  ExpiryStatus? _worstExpiry(DateTime? a, DateTime? b, DateTime? c) {
    const severityRank = <ExpirySeverity, int>{
      ExpirySeverity.expired: 3,
      ExpirySeverity.dueSoon: 2,
      ExpirySeverity.ok: 1,
      ExpirySeverity.unset: 0,
    };
    ExpiryStatus? worst;
    for (final d in <DateTime?>[a, b, c]) {
      if (d == null) continue;
      final s = ExpiryStatus.compute(d);
      if (worst == null ||
          (severityRank[s.severity] ?? 0) >
              (severityRank[worst.severity] ?? 0)) {
        worst = s;
      }
    }
    return worst;
  }
}
