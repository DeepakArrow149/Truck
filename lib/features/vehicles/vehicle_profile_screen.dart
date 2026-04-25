import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/vehicle.dart';
import '../settings/settings_providers.dart';
import 'expiry.dart';

class VehicleProfileScreen extends ConsumerStatefulWidget {
  const VehicleProfileScreen({super.key});

  @override
  ConsumerState<VehicleProfileScreen> createState() =>
      _VehicleProfileScreenState();
}

class _VehicleProfileScreenState
    extends ConsumerState<VehicleProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _regNo = TextEditingController();

  FuelType _fuelType = FuelType.diesel;
  DateTime? _rcExpiry;
  DateTime? _insuranceExpiry;
  DateTime? _fcExpiry;

  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _regNo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(defaultVehicleProvider);
    if (!_loaded) {
      async.whenData((v) {
        _regNo.text = v.regNo;
        _fuelType = v.fuelType;
        _rcExpiry = v.rcExpiry;
        _insuranceExpiry = v.insuranceExpiry;
        _fcExpiry = v.fcExpiry;
        _loaded = true;
      });
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Vehicle profile')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (vehicle) => Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _regNo,
                decoration: const InputDecoration(
                  labelText: 'Registration number *',
                  prefixIcon: Icon(Icons.confirmation_number),
                ),
                textCapitalization: TextCapitalization.characters,
                validator: (v) =>
                    Validators.required(v, field: 'Registration'),
              ),
              const SizedBox(height: 16),
              Text('Primary fuel type',
                  style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 8),
              SegmentedButton<FuelType>(
                segments: FuelType.values
                    .map((f) => ButtonSegment<FuelType>(
                          value: f,
                          label: Text(f.label),
                        ))
                    .toList(),
                selected: <FuelType>{_fuelType},
                onSelectionChanged: (s) =>
                    setState(() => _fuelType = s.first),
              ),
              const SizedBox(height: 24),
              _ExpiryTile(
                title: 'RC expiry',
                icon: Icons.description,
                expiry: _rcExpiry,
                onPick: (d) => setState(() => _rcExpiry = d),
                onClear: () => setState(() => _rcExpiry = null),
              ),
              _ExpiryTile(
                title: 'Insurance expiry',
                icon: Icons.shield,
                expiry: _insuranceExpiry,
                onPick: (d) => setState(() => _insuranceExpiry = d),
                onClear: () => setState(() => _insuranceExpiry = null),
              ),
              _ExpiryTile(
                title: 'Fitness Certificate (FC) expiry',
                icon: Icons.verified,
                expiry: _fcExpiry,
                onPick: (d) => setState(() => _fcExpiry = d),
                onClear: () => setState(() => _fcExpiry = null),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _saving ? null : () => _save(vehicle),
                icon: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save(Vehicle original) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final Vehicle updated = Vehicle(
        id: original.id,
        regNo: _regNo.text.trim(),
        fuelType: _fuelType,
        rcExpiry: _rcExpiry,
        insuranceExpiry: _insuranceExpiry,
        fcExpiry: _fcExpiry,
        createdAt: original.createdAt,
      );
      await ref.read(vehicleRepositoryProvider).update(updated);
      ref.invalidate(defaultVehicleProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _ExpiryTile extends StatelessWidget {
  const _ExpiryTile({
    required this.title,
    required this.icon,
    required this.expiry,
    required this.onPick,
    required this.onClear,
  });

  final String title;
  final IconData icon;
  final DateTime? expiry;
  final void Function(DateTime) onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final status = ExpiryStatus.compute(expiry);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: status.color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(status.icon, size: 14, color: status.color),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          status.label,
                          style: TextStyle(color: status.color, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  if (expiry != null)
                    Text(
                      Formatters.date(expiry!),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            if (expiry != null)
              IconButton(
                tooltip: 'Clear',
                icon: const Icon(Icons.close),
                onPressed: onClear,
              ),
            TextButton(
              onPressed: () async {
                final DateTime? picked = await showDatePicker(
                  context: context,
                  initialDate:
                      expiry ?? DateTime.now().add(const Duration(days: 365)),
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
                );
                if (picked != null) onPick(picked);
              },
              child: Text(expiry == null ? 'Set' : 'Change'),
            ),
          ],
        ),
      ),
    );
  }
}
