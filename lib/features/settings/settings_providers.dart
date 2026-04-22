import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/commission_rule.dart';
import '../../shared/models/vehicle.dart';
import '../vehicles/vehicle_repository.dart';
import 'settings_repository.dart';

final settingsRepositoryProvider =
    Provider<SettingsRepository>((ref) => const SettingsRepository());

final vehicleRepositoryProvider =
    Provider<VehicleRepository>((ref) => const VehicleRepository());

final settingsVersionProvider = StateProvider<int>((ref) => 0);

final commissionRuleProvider = FutureProvider<CommissionRule>((ref) async {
  ref.watch(settingsVersionProvider);
  final SettingsRepository repo = ref.watch(settingsRepositoryProvider);
  return repo.getCommissionRule();
});

final defaultVehicleProvider = FutureProvider<Vehicle>((ref) async {
  final VehicleRepository repo = ref.watch(vehicleRepositoryProvider);
  return repo.ensureDefault();
});
