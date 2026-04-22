import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../core/db/database_helper.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/vehicle.dart';

class VehicleRepository {
  const VehicleRepository();

  static const Uuid _uuid = Uuid();

  Future<List<Vehicle>> listAll() async {
    final Database db = await DatabaseHelper.instance();
    final rows = await db.query('vehicles', orderBy: 'created_at ASC');
    return rows.map(Vehicle.fromMap).toList();
  }

  Future<Vehicle?> firstOrNull() async {
    final List<Vehicle> all = await listAll();
    return all.isEmpty ? null : all.first;
  }

  /// Creates a default vehicle row the first time the app runs — the plan
  /// hardcodes a single truck, but we keep the table for multi-truck support.
  Future<Vehicle> ensureDefault() async {
    final Vehicle? existing = await firstOrNull();
    if (existing != null) return existing;
    final Vehicle v = Vehicle(
      id: _uuid.v4(),
      regNo: 'MY TRUCK',
      fuelType: FuelType.diesel,
      createdAt: DateTime.now(),
    );
    final Database db = await DatabaseHelper.instance();
    await db.insert('vehicles', v.toMap());
    return v;
  }

  Future<void> update(Vehicle v) async {
    final Database db = await DatabaseHelper.instance();
    await db.update(
      'vehicles',
      v.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[v.id],
    );
  }
}
