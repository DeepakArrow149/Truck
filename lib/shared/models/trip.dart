import 'commission_rule.dart';
import 'enums.dart';

class Trip {
  const Trip({
    required this.id,
    required this.vehicleId,
    required this.providerName,
    this.providerPhone,
    required this.bookingDate,
    required this.bookingAmount,
    this.advanceReceived = 0,
    this.materialType,
    this.weightTons,
    this.pickupAddress,
    this.pickupLat,
    this.pickupLng,
    this.pickupTime,
    this.dropoffAddress,
    this.dropoffLat,
    this.dropoffLng,
    this.dropoffTime,
    this.startOdometer,
    this.endOdometer,
    this.status = TripStatus.created,
    required this.commissionRule,
    this.balanceReceived = 0,
    this.closedAt,
    required this.createdAt,
  });

  final String id;
  final String vehicleId;

  final String providerName;
  final String? providerPhone;
  final DateTime bookingDate;
  final double bookingAmount;
  final double advanceReceived;
  final String? materialType;
  final double? weightTons;

  final String? pickupAddress;
  final double? pickupLat;
  final double? pickupLng;
  final DateTime? pickupTime;

  final String? dropoffAddress;
  final double? dropoffLat;
  final double? dropoffLng;
  final DateTime? dropoffTime;

  final double? startOdometer;
  final double? endOdometer;

  final TripStatus status;
  final CommissionRule commissionRule;
  final double balanceReceived;
  final DateTime? closedAt;
  final DateTime createdAt;

  double? get distanceKm {
    if (startOdometer == null || endOdometer == null) return null;
    final double d = endOdometer! - startOdometer!;
    return d < 0 ? 0 : d;
  }

  Trip copyWith({
    String? providerName,
    String? providerPhone,
    DateTime? bookingDate,
    double? bookingAmount,
    double? advanceReceived,
    String? materialType,
    double? weightTons,
    String? pickupAddress,
    double? pickupLat,
    double? pickupLng,
    DateTime? pickupTime,
    String? dropoffAddress,
    double? dropoffLat,
    double? dropoffLng,
    DateTime? dropoffTime,
    double? startOdometer,
    double? endOdometer,
    TripStatus? status,
    CommissionRule? commissionRule,
    double? balanceReceived,
    DateTime? closedAt,
  }) {
    return Trip(
      id: id,
      vehicleId: vehicleId,
      providerName: providerName ?? this.providerName,
      providerPhone: providerPhone ?? this.providerPhone,
      bookingDate: bookingDate ?? this.bookingDate,
      bookingAmount: bookingAmount ?? this.bookingAmount,
      advanceReceived: advanceReceived ?? this.advanceReceived,
      materialType: materialType ?? this.materialType,
      weightTons: weightTons ?? this.weightTons,
      pickupAddress: pickupAddress ?? this.pickupAddress,
      pickupLat: pickupLat ?? this.pickupLat,
      pickupLng: pickupLng ?? this.pickupLng,
      pickupTime: pickupTime ?? this.pickupTime,
      dropoffAddress: dropoffAddress ?? this.dropoffAddress,
      dropoffLat: dropoffLat ?? this.dropoffLat,
      dropoffLng: dropoffLng ?? this.dropoffLng,
      dropoffTime: dropoffTime ?? this.dropoffTime,
      startOdometer: startOdometer ?? this.startOdometer,
      endOdometer: endOdometer ?? this.endOdometer,
      status: status ?? this.status,
      commissionRule: commissionRule ?? this.commissionRule,
      balanceReceived: balanceReceived ?? this.balanceReceived,
      closedAt: closedAt ?? this.closedAt,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'vehicle_id': vehicleId,
        'provider_name': providerName,
        'provider_phone': providerPhone,
        'booking_date': bookingDate.millisecondsSinceEpoch,
        'booking_amount': bookingAmount,
        'advance_received': advanceReceived,
        'material_type': materialType,
        'weight_tons': weightTons,
        'pickup_address': pickupAddress,
        'pickup_lat': pickupLat,
        'pickup_lng': pickupLng,
        'pickup_time': pickupTime?.millisecondsSinceEpoch,
        'dropoff_address': dropoffAddress,
        'dropoff_lat': dropoffLat,
        'dropoff_lng': dropoffLng,
        'dropoff_time': dropoffTime?.millisecondsSinceEpoch,
        'start_odometer': startOdometer,
        'end_odometer': endOdometer,
        'status': status.storageKey,
        'commission_rule_snapshot': commissionRule.toJson(),
        'balance_received': balanceReceived,
        'closed_at': closedAt?.millisecondsSinceEpoch,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  static Trip fromMap(Map<String, Object?> m) => Trip(
        id: m['id']! as String,
        vehicleId: m['vehicle_id']! as String,
        providerName: m['provider_name']! as String,
        providerPhone: m['provider_phone'] as String?,
        bookingDate:
            DateTime.fromMillisecondsSinceEpoch(m['booking_date']! as int),
        bookingAmount: (m['booking_amount']! as num).toDouble(),
        advanceReceived: (m['advance_received'] as num?)?.toDouble() ?? 0,
        materialType: m['material_type'] as String?,
        weightTons: (m['weight_tons'] as num?)?.toDouble(),
        pickupAddress: m['pickup_address'] as String?,
        pickupLat: (m['pickup_lat'] as num?)?.toDouble(),
        pickupLng: (m['pickup_lng'] as num?)?.toDouble(),
        pickupTime: _date(m['pickup_time']),
        dropoffAddress: m['dropoff_address'] as String?,
        dropoffLat: (m['dropoff_lat'] as num?)?.toDouble(),
        dropoffLng: (m['dropoff_lng'] as num?)?.toDouble(),
        dropoffTime: _date(m['dropoff_time']),
        startOdometer: (m['start_odometer'] as num?)?.toDouble(),
        endOdometer: (m['end_odometer'] as num?)?.toDouble(),
        status: TripStatusX.fromStorage(m['status']! as String),
        commissionRule:
            CommissionRule.fromJson(m['commission_rule_snapshot'] as String?),
        balanceReceived: (m['balance_received'] as num?)?.toDouble() ?? 0,
        closedAt: _date(m['closed_at']),
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at']! as int),
      );

  static DateTime? _date(Object? v) =>
      v == null ? null : DateTime.fromMillisecondsSinceEpoch(v as int);
}
