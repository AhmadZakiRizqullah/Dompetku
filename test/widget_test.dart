import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dompetku_tracker/core/utils/currency_formatter.dart';
import 'package:dompetku_tracker/core/constants/app_constants.dart';

void main() {
  group('CurrencyFormatter Tests', () {
    // EYD/PUEBI: "Rp" with no period or space, period for thousands.
    test('formats amounts as Rupiah per EYD', () {
      expect(CurrencyFormatter.format(0), 'Rp0');
      expect(CurrencyFormatter.format(50000), 'Rp50.000');
      expect(CurrencyFormatter.format(1500000), 'Rp1.500.000');
      expect(CurrencyFormatter.format(-25000), '-Rp25.000');
    });

    test('formats with sign for income and expense', () {
      expect(CurrencyFormatter.formatWithSign(25000, isExpense: true),
          '-Rp25.000');
      expect(CurrencyFormatter.formatWithSign(50000), '+Rp50.000');
    });

    test('parses Rupiah string to double correctly', () {
      expect(CurrencyFormatter.parse('Rp1.500.000'), 1500000.0);
      expect(CurrencyFormatter.parse('Rp 1.500.000'), 1500000.0);
      expect(CurrencyFormatter.parse('50.000'), 50000.0);
      expect(CurrencyFormatter.parse('-25.000'), -25000.0);
    });

    test('compact format uses Indonesian abbreviations and decimal comma', () {
      expect(CurrencyFormatter.formatCompact(850), 'Rp850');
      expect(CurrencyFormatter.formatCompact(50000), 'Rp50 rb');
      expect(CurrencyFormatter.formatCompact(1500000), 'Rp1,5 jt');
      expect(CurrencyFormatter.formatCompact(2000000), 'Rp2 jt');
      expect(CurrencyFormatter.formatCompact(999960), 'Rp1 jt');
      expect(CurrencyFormatter.formatCompact(100000000000), 'Rp100 M');
    });
  });

  group('RupiahInputFormatter Tests', () {
    TextEditingValue type(String text, {bool allowNegative = false}) =>
        RupiahInputFormatter(allowNegative: allowNegative).formatEditUpdate(
          TextEditingValue.empty,
          TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          ),
        );

    test('groups digits with periods while typing', () {
      expect(type('1500000').text, '1.500.000');
      expect(type('1.500.0001').text, '15.000.001');
      expect(type('abc').text, '');
    });

    test('keeps a leading minus only when allowed', () {
      expect(type('-25000', allowNegative: true).text, '-25.000');
      expect(type('-25000').text, '25.000');
    });

    test('initial value formatting', () {
      expect(RupiahInputFormatter.format(0), '');
      expect(RupiahInputFormatter.format(900000), '900.000');
    });
  });

  group('AppConstants Tests', () {
    test('transaction types are correct', () {
      expect(TransactionType.expense, 'EXPENSE');
      expect(TransactionType.income, 'INCOME');
      expect(TransactionType.transfer, 'TRANSFER');
    });

    test('wallet types are correct', () {
      expect(WalletType.bank, 'BANK');
      expect(WalletType.eWallet, 'EWALLET');
      expect(WalletType.cash, 'CASH');
    });
  });
}
