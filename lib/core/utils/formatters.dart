import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static String currency(num amount, {String symbol = 'LKR'}) {
    final formatter = NumberFormat.currency(
      symbol: '$symbol ',
      decimalDigits: 2,
    );
    return formatter.format(amount);
  }

  static String compactCurrency(num amount, {String symbol = 'LKR'}) {
    if (amount >= 1000000) {
      return '$symbol ${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return '$symbol ${(amount / 1000).toStringAsFixed(1)}K';
    }
    return currency(amount, symbol: symbol);
  }

  static String date(DateTime? date) {
    if (date == null) return '-';
    return DateFormat('dd MMM yyyy').format(date);
  }

  static String dateTime(DateTime? date) {
    if (date == null) return '-';
    return DateFormat('dd MMM yyyy, hh:mm a').format(date);
  }

  static String monthYear(DateTime date) => DateFormat('MMM yyyy').format(date);

  static String relativeDate(DateTime date) {
    final now = DateTime.now();
    final diff = date.difference(now);
    if (diff.isNegative) {
      final absDiff = now.difference(date);
      if (absDiff.inDays == 0) return 'Today';
      if (absDiff.inDays == 1) return 'Yesterday';
      if (absDiff.inDays < 7) return '${absDiff.inDays} days ago';
      return AppFormatters.date(date);
    } else {
      if (diff.inDays == 0) return 'Today';
      if (diff.inDays == 1) return 'Tomorrow';
      if (diff.inDays < 7) return 'In ${diff.inDays} days';
      return AppFormatters.date(date);
    }
  }

  static String expiryCountdown(DateTime expiry) {
    final diff = expiry.difference(DateTime.now()).inDays;
    if (diff < 0) return 'Expired ${(-diff)} days ago';
    if (diff == 0) return 'Expires today';
    if (diff == 1) return 'Expires tomorrow';
    return 'Expires in $diff days';
  }

  static String number(num n) => NumberFormat('#,##0').format(n);

  static String decimal(num n, {int digits = 2}) => n.toStringAsFixed(digits);
}
