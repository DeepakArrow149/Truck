import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../core/db/database_helper.dart';
import '../../shared/models/fuel_entry.dart';

class FuelRepository {
  const FuelRepository();

  static const Uuid _uuid = Uuid();

  Future<List<FuelEntry>> listForTrip(String tripId) async {
    final Database db = await DatabaseHelper.instance();
    final rows = await db.query(
      'fuel_entries',
      where: 'trip_id = ?',
      whereArgs: <Object?>[tripId],
      orderBy: 'created_at DESC',
    );
    return rows.map(FuelEntry.fromMap).toList();
  }

  Future<double> totalForTrip(String tripId) async {
    final Database db = await DatabaseHelper.instance();
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM fuel_entries WHERE trip_id = ?',
      <Object?>[tripId],
    );
    return (rows.first['total'] as num).toDouble();
  }

  Future<double> totalQuantityForTrip(String tripId) async {
    final Database db = await DatabaseHelper.instance();
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(quantity), 0) AS total FROM fuel_entries WHERE trip_id = ?',
      <Object?>[tripId],
    );
    return (rows.first['total'] as num).toDouble();
  }

  Future<String> insert(FuelEntry entry) async {
    final Database db = await DatabaseHelper.instance();
    final String id = entry.id.isEmpty ? _uuid.v4() : entry.id;
    final Map<String, Object?> map = entry.toMap()..['id'] = id;
    await db.insert('fuel_entries', map);
    return id;
  }

  Future<void> delete(String id) async {
    final Database db = await DatabaseHelper.instance();
    await db
        .delete('fuel_entries', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  static String newId() => _uuid.v4();
}
