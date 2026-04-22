import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/image_service.dart';
import '../../core/utils/location_service.dart';
import '../../core/utils/validators.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/fuel_entry.dart';
import '../trips/trip_providers.dart';
import 'fuel_repository.dart';

class FuelEntryScreen extends ConsumerStatefulWidget {
  const FuelEntryScreen({super.key, required this.tripId});

  final String tripId;

  @override
  ConsumerState<FuelEntryScreen> createState() => _FuelEntryScreenState();
}

class _FuelEntryScreenState extends ConsumerState<FuelEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantity = TextEditingController();
  final _rate = TextEditingController();
  final _amount = TextEditingController();
  final _odometer = TextEditingController();
  final _station = TextEditingController();

  FuelType _fuelType = FuelType.diesel;
  String? _billPath;
  GeoPoint? _geo;
  bool _saving = false;
  bool _capturingGeo = false;

  @override
  void initState() {
    super.initState();
    _quantity.addListener(_recalcAmount);
    _rate.addListener(_recalcAmount);
  }

  @override
  void dispose() {
    _quantity.dispose();
    _rate.dispose();
    _amount.dispose();
    _odometer.dispose();
    _station.dispose();
    super.dispose();
  }

  void _recalcAmount() {
    final double q = double.tryParse(_quantity.text.trim()) ?? 0;
    final double r = double.tryParse(_rate.text.trim()) ?? 0;
    if (q > 0 && r > 0) {
      _amount.text = (q * r).toStringAsFixed(2);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add fuel entry')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<FuelType>(
              segments: FuelType.values
                  .map((f) => ButtonSegment<FuelType>(
                        value: f,
                        label: Text(f.label),
                      ))
                  .toList(),
              selected: <FuelType>{_fuelType},
              onSelectionChanged: (s) => setState(() => _fuelType = s.first),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _quantity,
              decoration: InputDecoration(
                labelText: 'Quantity (${_fuelType.unit}) *',
                prefixIcon: const Icon(Icons.water_drop),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) =>
                  Validators.positiveNumber(v, field: 'Quantity'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _rate,
              decoration: const InputDecoration(
                labelText: 'Rate per unit (₹) *',
                prefixIcon: Icon(Icons.price_change),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) => Validators.positiveNumber(v, field: 'Rate'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amount,
              decoration: const InputDecoration(
                labelText: 'Total amount (₹) *',
                prefixIcon: Icon(Icons.currency_rupee),
                helperText: 'Auto-calculated. Override if bill rounds.',
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) =>
                  Validators.positiveNumber(v, field: 'Amount'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _odometer,
              decoration: const InputDecoration(
                labelText: 'Odometer at fill (km)',
                prefixIcon: Icon(Icons.speed),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return null;
                return Validators.nonNegativeNumber(v, field: 'Odometer');
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _station,
              decoration: const InputDecoration(
                labelText: 'Fuel station',
                prefixIcon: Icon(Icons.location_on),
              ),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _capturingGeo ? null : _captureGeo,
              icon: _capturingGeo
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location),
              label: Text(_geo == null ? 'Capture GPS' : 'GPS: $_geo'),
            ),
            const SizedBox(height: 16),
            _BillPicker(
              path: _billPath,
              onPick: (p) => setState(() => _billPath = p),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text('Save · ${Formatters.currency(_currentAmount())}'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  double _currentAmount() => double.tryParse(_amount.text.trim()) ?? 0;

  Future<void> _captureGeo() async {
    setState(() => _capturingGeo = true);
    try {
      final GeoPoint? p = await LocationService.currentPosition();
      if (!mounted) return;
      if (p == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('GPS unavailable. Enable location.')),
        );
      } else {
        setState(() => _geo = p);
      }
    } finally {
      if (mounted) setState(() => _capturingGeo = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final FuelEntry entry = FuelEntry(
        id: FuelRepository.newId(),
        tripId: widget.tripId,
        fuelType: _fuelType,
        quantity: double.parse(_quantity.text.trim()),
        rate: double.parse(_rate.text.trim()),
        amount: double.parse(_amount.text.trim()),
        odometer: _odometer.text.trim().isEmpty
            ? null
            : double.tryParse(_odometer.text.trim()),
        stationName:
            _station.text.trim().isEmpty ? null : _station.text.trim(),
        lat: _geo?.lat,
        lng: _geo?.lng,
        billImagePath: _billPath,
        createdAt: DateTime.now(),
      );
      await ref.read(fuelRepositoryProvider).insert(entry);
      ref.read(tripsVersionProvider.notifier).state++;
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

class _BillPicker extends StatelessWidget {
  const _BillPicker({required this.path, required this.onPick});

  final String? path;
  final void Function(String?) onPick;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (path != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              File(path!),
              height: 180,
              fit: BoxFit.cover,
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final p = await ImageService.captureBill();
                  if (p != null) onPick(p);
                },
                icon: const Icon(Icons.camera_alt),
                label: Text(path == null ? 'Photo of bill' : 'Retake'),
              ),
            ),
            if (path != null) ...[
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: () => onPick(null),
                icon: const Icon(Icons.delete),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
