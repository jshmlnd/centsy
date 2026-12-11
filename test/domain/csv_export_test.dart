import 'package:expense_tracker/domain/csv_export.dart';
import 'package:expense_tracker/data/seed.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  final cats = {
    for (final (i, (id, name, icon, color, type)) in seedCategories.indexed)
      id: TxnCategory(
        id: id,
        ownerId: 'local',
        name: name,
        icon: icon,
        colorValue: color,
        type: type,
        sortOrder: i,
        archived: false,
        updatedAt: DateTime(2026),
        deleted: false,
      ),
  };
  final at = DateTime(2026, 12, 3, 9, 5);

  test('csv quotes a title containing a comma', () {
    final csv = buildCsv([
      makeTxn(amount: 12350, title: 'Coffee, large', note: 'said "hi"', at: at),
    ], cats);
    final lines = csv.trim().split('\r\n');
    expect(lines.first, 'date,type,category,title,amount,note');
    expect(
      lines[1],
      '2026-12-03 09:05,expense,Food & Dining,"Coffee, large",-123.50,"said ""hi"""',
    );
  });

  test('expense amount is negative, income positive', () {
    final csv = buildCsv([
      makeTxn(amount: 100, at: at),
      makeTxn(
        type: TxnType.income,
        categoryId: 'salary',
        amount: 2500000,
        at: at,
      ),
    ], cats);
    final rows = csv.trim().split('\r\n').skip(1).toList();
    expect(rows[0], contains(',-1.00,'));
    expect(rows[1], contains(',25000.00,'));
  });

  test('deleted txns excluded', () {
    final csv = buildCsv([
      makeTxn(amount: 100, title: 'Kept', at: at),
      makeTxn(amount: 200, title: 'Gone', at: at).copyWith(deleted: true),
    ], cats);
    expect(csv, contains('Kept'));
    expect(csv, isNot(contains('Gone')));
  });
}
