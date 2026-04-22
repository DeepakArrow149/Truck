import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/validators.dart';
import '../../shared/models/commission_rule.dart';
import 'settings_providers.dart';

class CommissionSettingsScreen extends ConsumerStatefulWidget {
  const CommissionSettingsScreen({super.key});

  @override
  ConsumerState<CommissionSettingsScreen> createState() =>
      _CommissionSettingsScreenState();
}

class _CommissionSettingsScreenState
    extends ConsumerState<CommissionSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _value = TextEditingController();
  CommissionType _type = CommissionType.fixed;
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ruleAsync = ref.watch(commissionRuleProvider);
    if (!_loaded) {
      ruleAsync.whenData((rule) {
        _type = rule.type;
        _value.text = rule.value.toStringAsFixed(2);
        _loaded = true;
      });
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Driver commission')),
      body: ruleAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (_) => Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Choose how the driver is paid. This applies to new trips — '
                'existing trips keep their original commission snapshot.',
              ),
              const SizedBox(height: 16),
              for (final CommissionType t in CommissionType.values)
                RadioListTile<CommissionType>(
                  title: Text(t.label),
                  subtitle: Text(_help(t)),
                  value: t,
                  groupValue: _type,
                  onChanged: (v) {
                    if (v != null) setState(() => _type = v);
                  },
                ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _value,
                decoration: InputDecoration(
                  labelText: _valueLabel(_type),
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => Validators.positiveNumber(v, field: 'Value'),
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
                label: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _help(CommissionType t) {
    switch (t) {
      case CommissionType.fixed:
        return 'Flat amount per trip (₹).';
      case CommissionType.percentOfBooking:
        return 'Percentage of booking amount.';
      case CommissionType.perKm:
        return 'Rate multiplied by trip distance.';
      case CommissionType.percentOfProfit:
        return 'Percentage of (booking − fuel − expenses).';
    }
  }

  String _valueLabel(CommissionType t) {
    switch (t) {
      case CommissionType.fixed:
        return 'Amount per trip (₹)';
      case CommissionType.percentOfBooking:
        return 'Percent of booking (%)';
      case CommissionType.perKm:
        return 'Rate per km (₹)';
      case CommissionType.percentOfProfit:
        return 'Percent of profit (%)';
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final rule = CommissionRule(
        type: _type,
        value: double.parse(_value.text.trim()),
      );
      await ref.read(settingsRepositoryProvider).setCommissionRule(rule);
      ref.read(settingsVersionProvider.notifier).state++;
      ref.invalidate(commissionRuleProvider);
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
