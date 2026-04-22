class Validators {
  Validators._();

  static String? required(String? value, {String field = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$field is required';
    }
    return null;
  }

  static String? positiveNumber(String? value, {String field = 'Amount'}) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    final double? parsed = double.tryParse(value.trim());
    if (parsed == null) return 'Enter a valid number';
    if (parsed <= 0) return '$field must be greater than 0';
    return null;
  }

  static String? nonNegativeNumber(String? value, {String field = 'Value'}) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    final double? parsed = double.tryParse(value.trim());
    if (parsed == null) return 'Enter a valid number';
    if (parsed < 0) return '$field cannot be negative';
    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) return 'Phone is required';
    final String digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) return 'Enter a valid phone number';
    return null;
  }

  /// Odometer must be non-decreasing vs the previous reading.
  static String? odometer(String? value, {double? minReading}) {
    final String? base = nonNegativeNumber(value, field: 'Odometer');
    if (base != null) return base;
    if (minReading != null) {
      final double parsed = double.parse(value!.trim());
      if (parsed < minReading) {
        return 'Odometer cannot be less than ${minReading.toStringAsFixed(0)} km';
      }
    }
    return null;
  }
}
