import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../shared/models/commission_rule.dart';
import 'commission_settings_screen.dart';
import 'settings_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ruleAsync = ref.watch(commissionRuleProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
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
}
