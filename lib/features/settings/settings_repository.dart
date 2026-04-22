import 'package:sqflite/sqflite.dart';

import '../../core/db/database_helper.dart';
import '../../shared/models/commission_rule.dart';

class SettingsRepository {
  const SettingsRepository();

  static const String _kCommissionRule = 'commission_rule';

  Future<CommissionRule> getCommissionRule() async {
    final Database db = await DatabaseHelper.instance();
    final rows = await db.query(
      'settings',
      where: 'key = ?',
      whereArgs: <Object?>[_kCommissionRule],
      limit: 1,
    );
    if (rows.isEmpty) return CommissionRule.defaultRule;
    return CommissionRule.fromJson(rows.first['value'] as String?);
  }

  Future<void> setCommissionRule(CommissionRule rule) async {
    final Database db = await DatabaseHelper.instance();
    await db.insert(
      'settings',
      <String, Object?>{'key': _kCommissionRule, 'value': rule.toJson()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
