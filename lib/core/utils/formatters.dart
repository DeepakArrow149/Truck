import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static final NumberFormat _currency =
      NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
  static final NumberFormat _decimal =
      NumberFormat.decimalPattern('en_IN');
  static final DateFormat _date = DateFormat('dd MMM yyyy');
  static final DateFormat _dateTime = DateFormat('dd MMM yyyy, hh:mm a');

  static String currency(num? amount) {
    if (amount == null) return '₹ 0';
    return _currency.format(amount);
  }

  static String number(num value, {int fractionDigits = 2}) {
    final NumberFormat f = NumberFormat.decimalPattern('en_IN')
      ..minimumFractionDigits = fractionDigits
      ..maximumFractionDigits = fractionDigits;
    return f.format(value);
  }

  static String integer(num value) => _decimal.format(value);

  static String date(DateTime d) => _date.format(d);
  static String dateTime(DateTime d) => _dateTime.format(d);
}
