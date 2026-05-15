import 'package:intl/intl.dart';

class Formatters {
  static String currency(double amount) {
    final format = NumberFormat.currency(locale: 'en_US', symbol: '\$');
    return format.format(amount);
  }

  static String date(DateTime date) {
    return DateFormat.yMMMd().format(date);
  }
}
