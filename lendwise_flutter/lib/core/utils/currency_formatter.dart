import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static final _formatter = NumberFormat('#,##0', 'en_KE');
  static final _formatterDecimal = NumberFormat('#,##0.00', 'en_KE');

  static String format(num amount) =>
      'KES ${_formatter.format(amount)}';

  static String formatDecimal(num amount) =>
      'KES ${_formatterDecimal.format(amount)}';

  static String formatShort(num amount) {
    if (amount >= 1000000) {
      return 'KES ${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return 'KES ${(amount / 1000).toStringAsFixed(1)}K';
    }
    return format(amount);
  }
}