import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/db/database_helper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Warm up SQLite connection so the first screen read is fast.
  await DatabaseHelper.instance();
  runApp(const ProviderScope(child: TruckTripApp()));
}
