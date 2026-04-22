import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../constants/app_constants.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static Database? _db;

  static Future<Database> instance() async {
    if (_db != null) return _db!;
    final dir = await getApplicationDocumentsDirectory();
    final String path = p.join(dir.path, AppConstants.dbName);
    _db = await openDatabase(
      path,
      version: AppConstants.dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
    return _db!;
  }

  static Future<void> _onCreate(Database db, int version) async {
    final Batch batch = db.batch();

    batch.execute('''
      CREATE TABLE vehicles (
        id TEXT PRIMARY KEY,
        reg_no TEXT NOT NULL,
        fuel_type TEXT NOT NULL,
        rc_expiry INTEGER,
        insurance_expiry INTEGER,
        fc_expiry INTEGER,
        created_at INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE trips (
        id TEXT PRIMARY KEY,
        vehicle_id TEXT NOT NULL,
        provider_name TEXT NOT NULL,
        provider_phone TEXT,
        booking_date INTEGER NOT NULL,
        booking_amount REAL NOT NULL,
        advance_received REAL NOT NULL DEFAULT 0,
        material_type TEXT,
        weight_tons REAL,
        pickup_address TEXT,
        pickup_lat REAL,
        pickup_lng REAL,
        pickup_time INTEGER,
        dropoff_address TEXT,
        dropoff_lat REAL,
        dropoff_lng REAL,
        dropoff_time INTEGER,
        start_odometer REAL,
        end_odometer REAL,
        status TEXT NOT NULL,
        commission_rule_snapshot TEXT,
        balance_received REAL NOT NULL DEFAULT 0,
        closed_at INTEGER,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (vehicle_id) REFERENCES vehicles(id) ON DELETE RESTRICT
      )
    ''');
    batch.execute('CREATE INDEX idx_trips_status ON trips(status)');

    batch.execute('''
      CREATE TABLE fuel_entries (
        id TEXT PRIMARY KEY,
        trip_id TEXT NOT NULL,
        fuel_type TEXT NOT NULL,
        quantity REAL NOT NULL,
        rate REAL NOT NULL,
        amount REAL NOT NULL,
        odometer REAL,
        station_name TEXT,
        lat REAL,
        lng REAL,
        bill_image_path TEXT,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (trip_id) REFERENCES trips(id) ON DELETE CASCADE
      )
    ''');
    batch.execute('CREATE INDEX idx_fuel_trip ON fuel_entries(trip_id)');

    batch.execute('''
      CREATE TABLE expenses (
        id TEXT PRIMARY KEY,
        trip_id TEXT NOT NULL,
        category TEXT NOT NULL,
        amount REAL NOT NULL,
        notes TEXT,
        bill_image_path TEXT,
        lat REAL,
        lng REAL,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (trip_id) REFERENCES trips(id) ON DELETE CASCADE
      )
    ''');
    batch.execute('CREATE INDEX idx_expenses_trip ON expenses(trip_id)');

    batch.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT
      )
    ''');

    batch.execute('''
      CREATE TABLE sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        entity_type TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        action TEXT NOT NULL,
        payload TEXT,
        status TEXT NOT NULL DEFAULT 'PENDING',
        created_at INTEGER NOT NULL
      )
    ''');

    await batch.commit(noResult: true);
  }

  /// Test helper — close the cached connection.
  static Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
