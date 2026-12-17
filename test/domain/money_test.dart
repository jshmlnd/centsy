import 'package:expense_tracker/domain/currency.dart';
import 'package:expense_tracker/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatMoney in pesos', () {
    test('formats with thousands separator and peso sign', () {
      expect(formatMoney(123456, Currency.php), '₱1,234.56');
      expect(formatMoney(0, Currency.php), '₱0.00');
      expect(formatMoney(5, Currency.php), '₱0.05');
    });
    test('puts the minus sign before the peso sign', () {
      expect(formatMoney(-1903, Currency.php), '−\u2009₱19.03');
    });
  });

  group('parseMoney in pesos', () {
    test('accepts common inputs', () {
      expect(parseMoney('1,234.5', Currency.php), 123450);
      expect(parseMoney('.50', Currency.php), 50);
      expect(parseMoney('₱ 19.03', Currency.php), 1903);
      expect(parseMoney('20', Currency.php), 2000);
    });
    test('rejects invalid, zero, negative and over-max', () {
      for (final bad in [
        '',
        'abc',
        '12.345',
        '-5',
        '0',
        '0.00',
        '10000000',
        '.',
      ]) {
        expect(parseMoney(bad, Currency.php), isNull, reason: bad);
      }
    });
    test('rejects a number that would overflow into range', () {
      expect(parseMoney('184467440737095517', Currency.php), isNull);
    });
    test('accepts the maximum', () {
      expect(parseMoney('9,999,999.99', Currency.php), kMaxMinor);
    });
  });

  test('monthKey uses local month, last minute stays in month', () {
    expect(monthKey(DateTime(2026, 1, 31, 23, 59)), '2026-01');
    expect(monthKey(DateTime(2026, 12, 1)), '2026-12');
  });

  group('any currency', () {
    test('formats every currency', () {
      expect(formatMoney(123456, Currency.php), '₱1,234.56');
      expect(formatMoney(123456, Currency.usd), '\$1,234.56');
      expect(formatMoney(123456, Currency.eur), '€1,234.56');
      expect(formatMoney(123456, Currency.gbp), '£1,234.56');
      expect(formatMoney(1235, Currency.jpy), '¥1,235');
      expect(formatMoney(1235, Currency.twd), 'NT\$1,235');
      expect(formatMoney(-1903, Currency.php), '\u2212\u2009₱19.03');
      expect(formatMoney(-19, Currency.jpy), '\u2212\u2009¥19');
      expect(formatMoney(0, Currency.usd), '\$0.00');
    });
    test('parses per currency', () {
      expect(parseMoney('12.50', Currency.usd), 1250);
      expect(parseMoney('\$12.50', Currency.usd), 1250);
      expect(parseMoney('₱1,234.5', Currency.php), 123450);
      expect(parseMoney('¥1,235', Currency.jpy), 1235);
      expect(parseMoney('NT\$ 90', Currency.twd), 90);
      expect(parseMoney('usd 3', Currency.usd), 300);
      expect(parseMoney('12.5', Currency.jpy), isNull);
      expect(parseMoney('12.345', Currency.eur), isNull);
      expect(parseMoney('0', Currency.gbp), isNull);
      expect(parseMoney('1000000000', Currency.jpy), isNull);
      expect(parseMoney('999999999', Currency.jpy), 999999999);
    });
    test('rescales between decimal counts', () {
      expect(rescaleMinor(123456, from: Currency.php, to: Currency.jpy), 1235);
      expect(rescaleMinor(123449, from: Currency.php, to: Currency.jpy), 1234);
      expect(rescaleMinor(1235, from: Currency.jpy, to: Currency.php), 123500);
      expect(
        rescaleMinor(123456, from: Currency.php, to: Currency.usd),
        123456,
      );
      expect(
        rescaleMinor(999999999, from: Currency.jpy, to: Currency.php),
        kMaxMinor,
      );
    });
    test('error text names the range', () {
      expect(
        moneyError(Currency.php),
        'Enter an amount between ₱0.01 and ₱9,999,999.99',
      );
      expect(
        moneyError(Currency.jpy),
        'Enter an amount between ¥1 and ¥999,999,999',
      );
    });
  });
}
