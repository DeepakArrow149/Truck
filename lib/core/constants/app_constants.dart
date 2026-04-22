class AppConstants {
  AppConstants._();

  static const String appName = 'Truck Trip';
  static const String dbName = 'truck_trip.db';
  static const int dbVersion = 1;

  static const int billImageMaxBytes = 250 * 1024;
  static const int billImageQuality = 70;
  static const int billImageMaxWidth = 1280;

  static const List<String> expenseCategories = <String>[
    'Fuel',
    'Vehicle repair',
    'Spare parts',
    'Toll / FASTag',
    'Loading / Unloading',
    'Driver food / Bhatta',
    'Parking',
    'RTO / Police / Challan',
    'Tyre',
    'Miscellaneous',
  ];
}
