import 'dart:convert';

enum CommissionType { fixed, percentOfBooking, perKm, percentOfProfit }

extension CommissionTypeX on CommissionType {
  String get storageKey {
    switch (this) {
      case CommissionType.fixed:
        return 'FIXED';
      case CommissionType.percentOfBooking:
        return 'PERCENT_BOOKING';
      case CommissionType.perKm:
        return 'PER_KM';
      case CommissionType.percentOfProfit:
        return 'PERCENT_PROFIT';
    }
  }

  String get label {
    switch (this) {
      case CommissionType.fixed:
        return 'Fixed per trip';
      case CommissionType.percentOfBooking:
        return '% of booking amount';
      case CommissionType.perKm:
        return 'Per km';
      case CommissionType.percentOfProfit:
        return '% of profit';
    }
  }

  static CommissionType fromStorage(String key) {
    return CommissionType.values.firstWhere(
      (t) => t.storageKey == key,
      orElse: () => CommissionType.fixed,
    );
  }
}

/// A commission rule is stored as a JSON snapshot on the trip so
/// historical trips are not affected by later setting changes.
class CommissionRule {
  const CommissionRule({
    required this.type,
    required this.value,
  });

  /// Meaning of [value] depends on [type]:
  ///   fixed            → amount in ₹
  ///   percentOfBooking → percentage of booking_amount (e.g. 8.0 for 8%)
  ///   perKm            → ₹ per km
  ///   percentOfProfit  → percentage of (booking − fuel − expenses)
  final CommissionType type;
  final double value;

  static const CommissionRule defaultRule = CommissionRule(
    type: CommissionType.fixed,
    value: 2000,
  );

  double compute({
    required double bookingAmount,
    required double fuelTotal,
    required double expenseTotal,
    required double distanceKm,
  }) {
    switch (type) {
      case CommissionType.fixed:
        return value;
      case CommissionType.percentOfBooking:
        return bookingAmount * (value / 100.0);
      case CommissionType.perKm:
        return distanceKm * value;
      case CommissionType.percentOfProfit:
        final double preCommissionProfit =
            bookingAmount - fuelTotal - expenseTotal;
        if (preCommissionProfit <= 0) return 0;
        return preCommissionProfit * (value / 100.0);
    }
  }

  Map<String, dynamic> toMap() =>
      <String, dynamic>{'type': type.storageKey, 'value': value};

  String toJson() => jsonEncode(toMap());

  static CommissionRule fromMap(Map<String, dynamic> map) => CommissionRule(
        type: CommissionTypeX.fromStorage(map['type'] as String),
        value: (map['value'] as num).toDouble(),
      );

  static CommissionRule fromJson(String? raw) {
    if (raw == null || raw.isEmpty) return defaultRule;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return fromMap(decoded);
    } catch (_) {
      return defaultRule;
    }
  }

  CommissionRule copyWith({CommissionType? type, double? value}) =>
      CommissionRule(type: type ?? this.type, value: value ?? this.value);
}
