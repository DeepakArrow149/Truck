import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/location_service.dart';
import '../../core/utils/validators.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/trip.dart';
import '../settings/settings_providers.dart';
import 'trip_providers.dart';
import 'trip_repository.dart';

class CreateTripScreen extends ConsumerStatefulWidget {
  const CreateTripScreen({super.key});

  @override
  ConsumerState<CreateTripScreen> createState() => _CreateTripScreenState();
}

class _CreateTripScreenState extends ConsumerState<CreateTripScreen> {
  final _formKey = GlobalKey<FormState>();

  final _providerName = TextEditingController();
  final _providerPhone = TextEditingController();
  final _bookingAmount = TextEditingController();
  final _advance = TextEditingController(text: '0');
  final _material = TextEditingController();
  final _weight = TextEditingController();
  final _pickupAddress = TextEditingController();
  final _startOdometer = TextEditingController();

  DateTime _bookingDate = DateTime.now();
  GeoPoint? _pickupGeo;
  bool _capturingGeo = false;
  bool _saving = false;

  @override
  void dispose() {
    _providerName.dispose();
    _providerPhone.dispose();
    _bookingAmount.dispose();
    _advance.dispose();
    _material.dispose();
    _weight.dispose();
    _pickupAddress.dispose();
    _startOdometer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Trip')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _providerName,
              decoration: const InputDecoration(
                labelText: 'Load provider name *',
                prefixIcon: Icon(Icons.business),
              ),
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  Validators.required(v, field: 'Provider name'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _providerPhone,
              decoration: const InputDecoration(
                labelText: 'Provider phone',
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]')),
              ],
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _pickBookingDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Booking date',
                  prefixIcon: Icon(Icons.calendar_today),
                ),
                child: Text(Formatters.date(_bookingDate)),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bookingAmount,
              decoration: const InputDecoration(
                labelText: 'Booking amount (₹) *',
                prefixIcon: Icon(Icons.currency_rupee),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) =>
                  Validators.positiveNumber(v, field: 'Booking amount'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _advance,
              decoration: const InputDecoration(
                labelText: 'Advance received (₹)',
                prefixIcon: Icon(Icons.account_balance_wallet),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) =>
                  Validators.nonNegativeNumber(v, field: 'Advance'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _material,
              decoration: const InputDecoration(
                labelText: 'Material type',
                prefixIcon: Icon(Icons.inventory_2),
              ),
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _weight,
              decoration: const InputDecoration(
                labelText: 'Weight (tons)',
                prefixIcon: Icon(Icons.scale),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 8),
            Text(
              'Pickup point',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _pickupAddress,
              decoration: const InputDecoration(
                labelText: 'Pickup address',
                prefixIcon: Icon(Icons.location_on),
              ),
              textCapitalization: TextCapitalization.sentences,
              maxLines: 2,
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
              label: Text(
                _pickupGeo == null
                    ? 'Capture pickup GPS'
                    : 'GPS: $_pickupGeo',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _startOdometer,
              decoration: const InputDecoration(
                labelText: 'Start odometer (km)',
                prefixIcon: Icon(Icons.speed),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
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
              label: const Text('Save trip'),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Future<void> _pickBookingDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _bookingDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _bookingDate = picked);
    }
  }

  Future<void> _captureGeo() async {
    setState(() => _capturingGeo = true);
    try {
      final GeoPoint? point = await LocationService.currentPosition();
      if (!mounted) return;
      if (point == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not fetch location. Enable GPS & permission.'),
          ),
        );
      } else {
        setState(() => _pickupGeo = point);
      }
    } finally {
      if (mounted) setState(() => _capturingGeo = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final vehicle = await ref.read(defaultVehicleProvider.future);
      final commission = await ref.read(commissionRuleProvider.future);

      final Trip trip = Trip(
        id: TripRepository.newId(),
        vehicleId: vehicle.id,
        providerName: _providerName.text.trim(),
        providerPhone: _providerPhone.text.trim().isEmpty
            ? null
            : _providerPhone.text.trim(),
        bookingDate: _bookingDate,
        bookingAmount: double.parse(_bookingAmount.text.trim()),
        advanceReceived:
            double.tryParse(_advance.text.trim()) ?? 0,
        materialType: _material.text.trim().isEmpty
            ? null
            : _material.text.trim(),
        weightTons: _weight.text.trim().isEmpty
            ? null
            : double.tryParse(_weight.text.trim()),
        pickupAddress: _pickupAddress.text.trim().isEmpty
            ? null
            : _pickupAddress.text.trim(),
        pickupLat: _pickupGeo?.lat,
        pickupLng: _pickupGeo?.lng,
        pickupTime: _pickupGeo != null ? DateTime.now() : null,
        startOdometer: _startOdometer.text.trim().isEmpty
            ? null
            : double.tryParse(_startOdometer.text.trim()),
        status: _pickupGeo != null ? TripStatus.loaded : TripStatus.created,
        commissionRule: commission,
        createdAt: DateTime.now(),
      );

      await ref.read(tripRepositoryProvider).create(trip);
      ref.read(tripsVersionProvider.notifier).state++;

      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not save trip: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
