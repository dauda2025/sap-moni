import 'package:intl/intl.dart';

/// Formatting helpers for Sierra Leonean Leones and dates.
class SapMoney {
  /// Formats an amount as e.g. `Le 1,234.50`.
  static String leones(double amount) {
    final String sign = amount < 0 ? '-' : '';
    final String value = NumberFormat('#,##0.00').format(amount.abs());
    return '${sign}Le $value';
  }

  /// Formats a signed amount with an explicit + for credits.
  static String signedLeones(double amount) {
    final String sign = amount >= 0 ? '+' : '-';
    return '$sign${leones(amount.abs())}';
  }

  /// Short rate label e.g. `Le 0.02 / view`.
  static String ratePerView(double rate) =>
      'Le ${NumberFormat('#,##0.00').format(rate)} per view';

  /// Formats a date as `12 Dec 2026`.
  static String date(DateTime value) => DateFormat('d MMM yyyy').format(value);

  /// Formats a date-time as `12 Dec, 14:30`.
  static String dateTime(DateTime value) => DateFormat('d MMM, HH:mm').format(value);

  /// Formats a compact relative label.
  static String relative(DateTime value, {DateTime? now}) {
    final DateTime reference = now ?? DateTime.now();
    final Duration diff = reference.difference(value);
    if (diff.inMinutes < 1) {
      return 'Just now';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    }
    if (diff.inDays == 1) {
      return 'Yesterday';
    }
    if (diff.inDays < 30) {
      return '${diff.inDays}d ago';
    }
    return date(value);
  }

  /// Formats a remaining [duration] as `07:42:10` or `2d 03:10:00`.
  static String countdown(Duration duration) {
    if (duration.isNegative) {
      return '00:00:00';
    }
    final int days = duration.inDays;
    final int hours = duration.inHours.remainder(24);
    final int minutes = duration.inMinutes.remainder(60);
    final int seconds = duration.inSeconds.remainder(60);
    String two(int value) => value.toString().padLeft(2, '0');
    final String time = '${two(hours)}:${two(minutes)}:${two(seconds)}';
    return days > 0 ? '${days}d $time' : time;
  }

  /// Compact number e.g. 1200 -> `1.2k`.
  static String compact(int value) => NumberFormat.compact().format(value);
}

/// Minimal validators for Sierra Leonean phone numbers.
class SlPhone {
  /// Normalises input to digits only, accepting +232 / 232 / 0 prefixes.
  static String digits(String input) => input.replaceAll(RegExp(r'[^0-9+]'), '');

  /// Whether [input] looks like a valid Sierra Leone mobile number.
  static bool isValid(String input) {
    final String value = digits(input).replaceAll('+', '');
    if (value.startsWith('232')) {
      return value.length == 12;
    }
    if (value.startsWith('0')) {
      return value.length == 9 || value.length == 10;
    }
    return value.length == 8 || value.length == 9;
  }

  /// Returns a +232-prefixed version when possible.
  static String normalise(String input) {
    String value = digits(input).replaceAll('+', '');
    if (value.startsWith('0')) {
      value = '232${value.substring(1)}';
    } else if (!value.startsWith('232')) {
      value = '232$value';
    }
    return '+$value';
  }
}
