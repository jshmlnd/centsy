import 'package:expense_tracker/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatPeso', () {
    test('formats with thousands separator and peso sign', () {
      expect(formatPeso(123456), '₱1,234.56');
      expect(formatPeso(0), '₱0.00');
      expect(formatPeso(5), '₱0.05');
    });
    test('puts the minus sign before the peso sign', () {
      expect(formatPeso(-1903), '−\u2009₱19.03');
    });
  });

  group('parsePeso', () {
    test('accepts common inputs', () {
      expect(parsePeso('1,234.5'), 123450);
      expect(parsePeso('.50'), 50);
      expect(parsePeso('₱ 19.03'), 1903);
      expect(parsePeso('20'), 2000);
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
        expect(parsePeso(bad), isNull, reason: bad);
      }
    });
    test('accepts the maximum', () {
      expect(parsePeso('9,999,999.99'), kMaxCentavos);
    });
  });

  test('monthKey uses local month, last minute stays in month', () {
    expect(monthKey(DateTime(2026, 1, 31, 23, 59)), '2026-01');
    expect(monthKey(DateTime(2026, 12, 1)), '2026-12');
  });
}
