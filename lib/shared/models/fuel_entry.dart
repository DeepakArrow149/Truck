import 'enums.dart';

class FuelEntry {
  const FuelEntry({
    required this.id,
    required this.tripId,
    required this.fuelType,
    required this.quantity,
    required this.rate,
    required this.amount,
    this.odometer,
    this.stationName,
    this.lat,
    this.lng,
    this.billImagePath,
    required this.createdAt,
  });

  final String id;
  final String tripId;
  final FuelType fuelType;
  final double quantity;
  final double rate;
  final double amount;
  final double? odometer;
  final String? stationName;
  final double? lat;
  final double? lng;
  final String? billImagePath;
  final DateTime createdAt;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'trip_id': tripId,
        'fuel_type': fuelType.storageKey,
        'quantity': quantity,
        'rate': rate,
        'amount': amount,
        'odometer': odometer,
        'station_name': stationName,
        'lat': lat,
        'lng': lng,
        'bill_image_path': billImagePath,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  static FuelEntry fromMap(Map<String, Object?> m) => FuelEntry(
        id: m['id']! as String,
        tripId: m['trip_id']! as String,
        fuelType: FuelTypeX.fromStorage(m['fuel_type']! as String),
        quantity: (m['quantity']! as num).toDouble(),
        rate: (m['rate']! as num).toDouble(),
        amount: (m['amount']! as num).toDouble(),
        odometer: (m['odometer'] as num?)?.toDouble(),
        stationName: m['station_name'] as String?,
        lat: (m['lat'] as num?)?.toDouble(),
        lng: (m['lng'] as num?)?.toDouble(),
        billImagePath: m['bill_image_path'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at']! as int),
      );
}
