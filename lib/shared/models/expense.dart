class Expense {
  const Expense({
    required this.id,
    required this.tripId,
    required this.category,
    required this.amount,
    this.notes,
    this.billImagePath,
    this.lat,
    this.lng,
    required this.createdAt,
  });

  final String id;
  final String tripId;
  final String category;
  final double amount;
  final String? notes;
  final String? billImagePath;
  final double? lat;
  final double? lng;
  final DateTime createdAt;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'trip_id': tripId,
        'category': category,
        'amount': amount,
        'notes': notes,
        'bill_image_path': billImagePath,
        'lat': lat,
        'lng': lng,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  static Expense fromMap(Map<String, Object?> m) => Expense(
        id: m['id']! as String,
        tripId: m['trip_id']! as String,
        category: m['category']! as String,
        amount: (m['amount']! as num).toDouble(),
        notes: m['notes'] as String?,
        billImagePath: m['bill_image_path'] as String?,
        lat: (m['lat'] as num?)?.toDouble(),
        lng: (m['lng'] as num?)?.toDouble(),
        createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at']! as int),
      );
}
