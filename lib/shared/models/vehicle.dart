import 'enums.dart';

class Vehicle {
  const Vehicle({
    required this.id,
    required this.regNo,
    required this.fuelType,
    this.rcExpiry,
    this.insuranceExpiry,
    this.fcExpiry,
    required this.createdAt,
  });

  final String id;
  final String regNo;
  final FuelType fuelType;
  final DateTime? rcExpiry;
  final DateTime? insuranceExpiry;
  final DateTime? fcExpiry;
  final DateTime createdAt;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'reg_no': regNo,
        'fuel_type': fuelType.storageKey,
        'rc_expiry': rcExpiry?.millisecondsSinceEpoch,
        'insurance_expiry': insuranceExpiry?.millisecondsSinceEpoch,
        'fc_expiry': fcExpiry?.millisecondsSinceEpoch,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  static Vehicle fromMap(Map<String, Object?> m) => Vehicle(
        id: m['id']! as String,
        regNo: m['reg_no']! as String,
        fuelType: FuelTypeX.fromStorage(m['fuel_type']! as String),
        rcExpiry: _date(m['rc_expiry']),
        insuranceExpiry: _date(m['insurance_expiry']),
        fcExpiry: _date(m['fc_expiry']),
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at']! as int),
      );

  static DateTime? _date(Object? v) =>
      v == null ? null : DateTime.fromMillisecondsSinceEpoch(v as int);
}
