import 'package:intl/intl.dart';

/// Shared healthcare formatting utilities (INR currency, IST greetings, PHI masking).
abstract final class AppFormatters {
  static final NumberFormat _inrFormatter = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _inrDecimalFormatter = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static String formatInr(num? amount, {bool includeDecimals = false}) {
    if (amount == null) return '₹0';
    return includeDecimals
        ? _inrDecimalFormatter.format(amount)
        : _inrFormatter.format(amount);
  }

  /// Returns contextual greeting in IST (`UTC+05:30`).
  static String istGreeting([DateTime? nowUtc]) {
    final ist = (nowUtc ?? DateTime.now().toUtc()).add(
      const Duration(hours: 5, minutes: 30),
    );
    if (ist.hour < 12) return 'Good Morning';
    if (ist.hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  /// Masks phone numbers for compact clinical cards/logs while keeping last 4 digits visible.
  static String maskPhone(String? phone) {
    if (phone == null) return '';
    final digits = phone.replaceAll(RegExp(r'\s+'), '');
    if (digits.length <= 4) return digits;
    return '••••${digits.substring(digits.length - 4)}';
  }

  static String formatDateIso(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  static String todayIstIso([DateTime? nowUtc]) {
    final ist = (nowUtc ?? DateTime.now().toUtc()).add(
      const Duration(hours: 5, minutes: 30),
    );
    return formatDateIso(ist);
  }
}
