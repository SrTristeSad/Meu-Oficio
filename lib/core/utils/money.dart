import 'package:intl/intl.dart';

/// All values are stored as integer cents; floating-point values are never
/// persisted for money.
class Money {
  Money._();

  static final NumberFormat _formatter =
      NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

  static String format(int cents) => _formatter.format(cents / 100);

  /// Accepts Brazilian currency inputs such as "150", "150,50",
  /// "1.250,90" and "R$ 12,50".
  /// Invalid strings return null instead of silently changing the value.
  static int? parseCents(String text) {
    final cleaned = text.trim().replaceAll('R\$', '').replaceAll(' ', '');
    final matcher =
        RegExp(r'^(?:\d+|\d{1,3}(?:\.\d{3})+)(?:,\d{1,2})?$');
    if (!matcher.hasMatch(cleaned)) return null;
    final parts = cleaned.replaceAll('.', '').split(',');
    final units = int.tryParse(parts.first);
    if (units == null || units > 1000000000) return null;
    final decimal = parts.length == 2
        ? int.tryParse(parts.last.padRight(2, '0'))
        : 0;
    if (decimal == null) return null;
    return units * 100 + decimal;
  }
}
