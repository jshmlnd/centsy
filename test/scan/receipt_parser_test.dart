import 'dart:io';

import 'package:expense_tracker/scan/category_keywords.dart';
import 'package:expense_tracker/scan/receipt_parser.dart';
import 'package:flutter_test/flutter_test.dart';

ParsedReceipt parseFixture(String name) => parseReceipt(
  File('test/fixtures/receipts/$name.txt').readAsLinesSync(),
  now: DateTime(2026, 12, 12),
);

void main() {
  test('jollibee receipt', () {
    final r = parseFixture('jollibee');
    expect(r.merchant, 'Jollibee');
    expect(r.date, DateTime(2026, 12, 10, 12, 41));
    expect(r.totalCentavos, 26100);
    expect(r.items.length, 4);
    expect(r.items.first.amountCentavos, 9900);
    expect(r.categoryId, 'food');
  });

  test('SM supermarket receipt uses AMOUNT DUE and ISO date', () {
    final r = parseFixture('sm_supermarket');
    expect(r.merchant, 'Sm Supermarket');
    expect(r.date, DateTime(2026, 12, 8, 18, 22, 5));
    expect(r.totalCentavos, 154525);
    expect(r.items.length, 4);
    expect(r.categoryId, 'groceries');
  });

  test('mercury drug receipt with month-name date, discount line excluded', () {
    final r = parseFixture('mercury_drug');
    expect(r.merchant, 'Mercury Drug');
    expect(r.date, DateTime(2026, 12, 3, 9, 15));
    expect(r.totalCentavos, 12750);
    expect(r.items.length, 2);
    expect(r.categoryId, 'health');
  });

  test('7-eleven receipt: numeric date is month first', () {
    final r = parseFixture('seven_eleven');
    expect(r.merchant!.toLowerCase(), '7-eleven');
    expect(r.date, DateTime(2026, 3, 4, 7, 2));
    expect(r.totalCentavos, 9400);
    expect(r.items.length, 2);
    expect(r.categoryId, 'food');
  });

  test(
    'cash bigger than total: picks AMOUNT DUE from the next line, not CASH',
    () {
      final r = parseFixture('cash_bigger_than_total');
      expect(r.merchant, 'Mang Inasal');
      expect(r.date, DateTime(2026, 12, 11, 19, 30));
      expect(r.totalCentavos, 32750);
      expect(r.items.length, 3);
      expect(r.categoryId, 'food');
    },
  );

  test('no total line: total is null, merchant and date still found', () {
    final r = parseFixture('no_total');
    expect(r.totalCentavos, isNull);
    expect(r.merchant, 'Aling Nena Sari-Sari Store');
    expect(r.date, DateTime(2026, 12, 9));
  });

  test('garbage and empty input give empty result without throwing', () {
    for (final r in [parseFixture('garbage'), parseReceipt(const [])]) {
      expect(r.merchant, isNull);
      expect(r.date, isNull);
      expect(r.totalCentavos, isNull);
      expect(r.items, isEmpty);
      expect(r.categoryId, isNull);
    }
  });

  test('03/04/2026 is March 4', () {
    final r = parseReceipt([
      'STORE NAME',
      '03/04/2026',
      'TOTAL 10.00',
    ], now: DateTime(2026, 12, 12));
    expect(r.date, DateTime(2026, 3, 4));
  });

  test('a date more than a day in the future is rejected', () {
    final r = parseReceipt([
      'STORE NAME',
      '12/25/2026',
      'TOTAL 10.00',
    ], now: DateTime(2026, 12, 12));
    expect(r.date, isNull);
  });

  test('guessCategory', () {
    expect(guessCategory('JOLLIBEE - SM NORTH'), 'food');
    expect(guessCategory('Petron Katipunan'), 'transport');
    expect(guessCategory('Unknown Store'), isNull);
  });
}
