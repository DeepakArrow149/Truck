import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/image_service.dart';
import '../../core/utils/location_service.dart';
import '../../core/utils/validators.dart';
import '../../shared/models/expense.dart';
import '../trips/trip_providers.dart';
import 'expense_repository.dart';

class ExpenseEntryScreen extends ConsumerStatefulWidget {
  const ExpenseEntryScreen({super.key, required this.tripId});

  final String tripId;

  @override
  ConsumerState<ExpenseEntryScreen> createState() =>
      _ExpenseEntryScreenState();
}

class _ExpenseEntryScreenState extends ConsumerState<ExpenseEntryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _notes = TextEditingController();

  String _category = AppConstants.expenseCategories.first;
  String? _billPath;
  GeoPoint? _geo;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add expense')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              value: _category,
              decoration: const InputDecoration(
                labelText: 'Category *',
                prefixIcon: Icon(Icons.category),
              ),
              items: AppConstants.expenseCategories
                  .map((c) =>
                      DropdownMenuItem<String>(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _category = v);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amount,
              decoration: const InputDecoration(
                labelText: 'Amount (₹) *',
                prefixIcon: Icon(Icons.currency_rupee),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) => Validators.positiveNumber(v, field: 'Amount'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              decoration: const InputDecoration(
                labelText: 'Notes',
                prefixIcon: Icon(Icons.notes),
              ),
              textCapitalization: TextCapitalization.sentences,
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final p = await LocationService.currentPosition();
                if (!mounted) return;
                if (p == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('GPS unavailable. Enable location.'),
                    ),
                  );
                } else {
                  setState(() => _geo = p);
                }
              },
              icon: const Icon(Icons.my_location),
              label: Text(_geo == null ? 'Capture GPS' : 'GPS: $_geo'),
            ),
            const SizedBox(height: 16),
            if (_billPath != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(_billPath!),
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
                      if (p != null) setState(() => _billPath = p);
                    },
                    icon: const Icon(Icons.camera_alt),
                    label:
                        Text(_billPath == null ? 'Photo of bill' : 'Retake'),
                  ),
                ),
                if (_billPath != null) ...[
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: () => setState(() => _billPath = null),
                    icon: const Icon(Icons.delete),
                  ),
                ],
              ],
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
              label: Text(
                'Save · ${Formatters.currency(double.tryParse(_amount.text.trim()) ?? 0)}',
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final Expense e = Expense(
        id: ExpenseRepository.newId(),
        tripId: widget.tripId,
        category: _category,
        amount: double.parse(_amount.text.trim()),
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        billImagePath: _billPath,
        lat: _geo?.lat,
        lng: _geo?.lng,
        createdAt: DateTime.now(),
      );
      await ref.read(expenseRepositoryProvider).insert(e);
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
