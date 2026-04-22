import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../core/db/database_helper.dart';
import '../../shared/models/enums.dart';
import '../../shared/models/trip.dart';

class TripRepository {
  const TripRepository();

  static const Uuid _uuid = Uuid();

  Future<List<Trip>> listAll() async {
    final Database db = await DatabaseHelper.instance();
    final rows = await db.query('trips', orderBy: 'created_at DESC');
    return rows.map(Trip.fromMap).toList();
  }

  Future<Trip?> byId(String id) async {
    final Database db = await DatabaseHelper.instance();
    final rows = await db.query(
      'trips',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Trip.fromMap(rows.first);
  }

  Future<String> create(Trip trip) async {
    final Database db = await DatabaseHelper.instance();
    final String id = trip.id.isEmpty ? _uuid.v4() : trip.id;
    await db.insert(
      'trips',
      trip.toMap()..['id'] = id,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return id;
  }

  Future<void> update(Trip trip) async {
    final Database db = await DatabaseHelper.instance();
    await db.update(
      'trips',
      trip.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[trip.id],
    );
  }

  Future<void> delete(String id) async {
    final Database db = await DatabaseHelper.instance();
    await db.delete('trips', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  Future<void> updateStatus(String id, TripStatus status) async {
    final Database db = await DatabaseHelper.instance();
    await db.update(
      'trips',
      <String, Object?>{
        'status': status.storageKey,
        if (status == TripStatus.closed)
          'closed_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  static String newId() => _uuid.v4();
}
