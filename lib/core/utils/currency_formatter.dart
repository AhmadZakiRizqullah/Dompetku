import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Rupiah written per EYD/PUEBI: the symbol "Rp" has no period and no space
/// after it, thousands are grouped with a period, decimals use a comma.
/// Examples: Rp1.500.000, -Rp25.000, Rp2,1 jt.
class CurrencyFormatter {
  static final _grouped = NumberFormat.decimalPattern('id_ID');
  static final _short = NumberFormat('#,##0.#', 'id_ID');

  /// Grouped digits of the rounded absolute value: 1500000 → "1.500.000".
  static String digits(double amount) => _grouped.format(amount.abs().round());

  /// 1500000 → "Rp1.500.000", -25000 → "-Rp25.000".
  static String format(double amount) {
    final sign = amount.round() < 0 ? '-' : '';
    return '${sign}Rp${digits(amount)}';
  }

  /// Transaction amount with a sign: "+Rp1.500.000" or "-Rp25.000".
  static String formatWithSign(double amount, {bool isExpense = false}) {
    return '${isExpense ? '-' : '+'}Rp${digits(amount)}';
  }

  /// Parse a Rupiah string back to double: "Rp1.500.000" → 1500000.0,
  /// "-Rp25.000" → -25000.0.
  static double parse(String value) {
    final negative = value.trim().startsWith('-');
    final onlyDigits = value.replaceAll(RegExp(r'[^0-9]'), '');
    final number = double.tryParse(onlyDigits) ?? 0;
    return negative ? -number : number;
  }

  /// Short form with Indonesian abbreviations: Rp850, Rp25 rb, Rp2,1 jt,
  /// Rp1,5 M (miliar), Rp3 T (triliun).
  static String formatCompact(double amount) {
    final abs = amount.abs();
    final sign = amount.round() < 0 ? '-' : '';
    const units = [
      (1e12, 'T'),
      (1e9, 'M'),
      (1e6, 'jt'),
      (1e3, 'rb'),
    ];
    for (final (size, label) in units) {
      // Round to one decimal first so 999.960 becomes "1 jt", not "1.000 rb".
      final value = (abs / size * 10).round() / 10;
      if (value >= 1) return '${sign}Rp${_short.format(value)} $label';
    }
    return format(amount);
  }
}

/// Groups digits with periods while typing: "1500000" shows as "1.500.000".
/// The cursor stays next to the same digit. Values parse back with
/// [CurrencyFormatter.parse].
class RupiahInputFormatter extends TextInputFormatter {
  /// Allows a leading minus, for balances that can go below zero.
  final bool allowNegative;

  RupiahInputFormatter({this.allowNegative = false});

  static final _grouped = NumberFormat.decimalPattern('id_ID');
  static const _maxDigits = 15;

  /// Text for a field's initial value: 1500000 → "1.500.000", 0 → "".
  static String format(double value) {
    if (value == 0) return '';
    final sign = value < 0 ? '-' : '';
    return '$sign${_grouped.format(value.abs().round())}';
  }

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text;
    final negative = allowNegative && text.trimLeft().startsWith('-');
    final digits = text.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.isEmpty) {
      final empty = negative ? '-' : '';
      return TextEditingValue(
        text: empty,
        selection: TextSelection.collapsed(offset: empty.length),
      );
    }
    if (digits.length > _maxDigits) return oldValue;

    final formatted =
        '${negative ? '-' : ''}${_grouped.format(int.parse(digits))}';

    // Keep the cursor before the same digit it was before in the raw text.
    final cursor = newValue.selection.end.clamp(0, text.length);
    final digitsAfterCursor =
        text.substring(cursor).replaceAll(RegExp(r'[^0-9]'), '').length;
    var offset = formatted.length;
    var seen = 0;
    while (offset > 0 && seen < digitsAfterCursor) {
      offset--;
      if (RegExp(r'[0-9]').hasMatch(formatted[offset])) seen++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
