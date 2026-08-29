import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static final _date        = DateFormat('dd MMM yyyy');
  static final _dateShort   = DateFormat('dd MMM');
  static final _dateTime    = DateFormat('dd MMM yyyy, hh:mm a');
  static final _dayOfWeek   = DateFormat('EEEE');
  static final _monthYear   = DateFormat('MMM yyyy');

  static String format(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '—';
    try {
      return _date.format(DateTime.parse(dateStr));
    } catch (_) {
      return dateStr;
    }
  }

  static String formatShort(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '—';
    try {
      return _dateShort.format(DateTime.parse(dateStr));
    } catch (_) {
      return dateStr;
    }
  }

  static String formatDateTime(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '—';
    try {
      return _dateTime.format(DateTime.parse(dateStr));
    } catch (_) {
      return dateStr;
    }
  }

  static String dayOfWeek(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '—';
    try {
      return _dayOfWeek.format(DateTime.parse(dateStr));
    } catch (_) {
      return dateStr;
    }
  }

  static String timeAgo(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '—';
    try {
      final date = DateTime.parse(dateStr);
      final diff = DateTime.now().difference(date);
      if (diff.inDays > 30) return _date.format(date);
      if (diff.inDays > 0)  return '${diff.inDays}d ago';
      if (diff.inHours > 0) return '${diff.inHours}h ago';
      if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
      return 'Just now';
    } catch (_) {
      return dateStr;
    }
  }
}