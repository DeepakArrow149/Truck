import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../core/db/database_helper.dart';
import '../../shared/models/expense.dart';

class ExpenseRepository {
  const ExpenseRepository();

  static const Uuid _uuid = Uuid();

  Future<List<Expense>> listForTrip(String tripId) async {
    final Database db = await DatabaseHelper.instance();
    final rows = await db.query(
      'expenses',
      where: 'trip_id = ?',
      whereArgs: <Object?>[tripId],
      orderBy: 'created_at DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<double> totalForTrip(String tripId) async {
    final Database db = await DatabaseHelper.instance();
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM expenses WHERE trip_id = ?',
      <Object?>[tripId],
    );
    return (rows.first['total'] as num).toDouble();
  }

  Future<Map<String, double>> byCategoryForTrip(String tripId) async {
    final Database db = await DatabaseHelper.instance();
    final rows = await db.rawQuery(
      'SELECT category, SUM(amount) AS total FROM expenses '
      'WHERE trip_id = ? GROUP BY category',
      <Object?>[tripId],
    );
    return <String, double>{
      for (final r in rows)
        r['category']! as String: (r['total']! as num).toDouble(),
    };
  }

  Future<String> insert(Expense expense) async {
    final Database db = await DatabaseHelper.instance();
    final String id = expense.id.isEmpty ? _uuid.v4() : expense.id;
    final Map<String, Object?> map = expense.toMap()..['id'] = id;
    await db.insert('expenses', map);
    return id;
  }

  Future<void> delete(String id) async {
    final Database db = await DatabaseHelper.instance();
    await db.delete('expenses', where: 'id = ?', whereArgs: <Object?>[id]);
  }

  static String newId() => _uuid.v4();
}
