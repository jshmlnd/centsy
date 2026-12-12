import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = memoryDb());
  tearDown(() => db.close());

  test('seeds 14 categories on create', () async {
    final all = await db.watchCategories().first;
    expect(all.length, 14);
    expect(all.where((c) => c.type == TxnType.expense).length, 11);
    expect(all.where((c) => c.type == TxnType.income).length, 3);
  });

  test(
    'recolour moves seeded categories off the old palette, keeps custom ones',
    () async {
      final cats = {for (final c in await db.watchCategories().first) c.id: c};
      await db.saveCategory(cats['shopping']!.copyWith(colorValue: 0xFFEC4899));
      await db.saveCategory(cats['food']!.copyWith(colorValue: 0xFF123456));
      await db.recolourSeededCategories();
      final after = {for (final c in await db.watchCategories().first) c.id: c};
      expect(after['shopping']!.colorValue, 0xFF6C4AB6);
      expect(after['food']!.colorValue, 0xFF123456);
    },
  );

  test('balance is income minus expenses and ignores deleted', () async {
    await db.saveTxn(
      makeTxn(type: TxnType.income, amount: 100000, categoryId: 'salary'),
    );
    await db.saveTxn(makeTxn(amount: 1903));
    await db.saveTxn(makeTxn(id: 'x', amount: 5999));
    await db.deleteTxn('x');
    expect(await db.watchBalance().first, 98097);
  });

  test('watchTxns filters by search, category, type and month', () async {
    await db.saveTxn(
      makeTxn(title: 'Jollibee', amount: 100, at: DateTime(2026, 12, 3)),
    );
    await db.saveTxn(
      makeTxn(
        title: 'Grab',
        categoryId: 'transport',
        amount: 200,
        at: DateTime(2026, 12, 4),
      ),
    );
    await db.saveTxn(
      makeTxn(
        title: 'Salary',
        type: TxnType.income,
        categoryId: 'salary',
        amount: 300,
        at: DateTime(2026, 11, 30),
      ),
    );
    await db.saveTxn(
      makeTxn(
        title: 'Coffee',
        note: 'with jolli friends',
        amount: 50,
        at: DateTime(2026, 12, 5),
      ),
    );

    expect((await db.watchTxns(search: 'JOLLI').first).map((t) => t.title), [
      'Coffee',
      'Jollibee',
    ]);
    expect(
      (await db.watchTxns(categoryId: 'transport').first).single.title,
      'Grab',
    );
    expect(
      (await db.watchTxns(type: TxnType.income).first).single.title,
      'Salary',
    );
    expect((await db.watchTxns(month: '2026-11').first).single.title, 'Salary');
    expect(
      (await db.watchTxns().first).first.title,
      'Coffee',
      reason: 'newest first',
    );
  });

  test('txn at 23:59 on Jan 31 is in 2026-01, not 2026-02', () async {
    await db.saveTxn(makeTxn(amount: 100, at: DateTime(2026, 1, 31, 23, 59)));
    expect((await db.txnsInMonth('2026-01')).length, 1);
    expect(await db.txnsInMonth('2026-02'), isEmpty);
  });

  test('balanceBefore counts only earlier transactions', () async {
    await db.saveTxn(
      makeTxn(
        type: TxnType.income,
        categoryId: 'salary',
        amount: 1000,
        at: DateTime(2026, 11, 30),
      ),
    );
    await db.saveTxn(makeTxn(amount: 300, at: DateTime(2026, 12, 2)));
    expect(await db.balanceBefore(DateTime(2026, 12, 1)), 1000);
  });

  test('effectiveBudget prefers month row over default, and returns null with neither', () async {
    expect(await db.effectiveBudget('2026-12'), isNull);
    await db.setBudget(month: 'default', amountCentavos: 2500000);
    expect(await db.effectiveBudget('2026-12'), 2500000);
    await db.setBudget(month: '2026-12', amountCentavos: 3000000);
    expect(await db.effectiveBudget('2026-12'), 3000000);
    expect(await db.effectiveBudget('2027-01'), 2500000);
    await db.setBudget(
      month: 'default',
      categoryId: 'food',
      amountCentavos: 700000,
    );
    expect(await db.effectiveBudget('2026-12', categoryId: 'food'), 700000);
    expect(
      await db.effectiveBudget('2026-12', categoryId: 'transport'),
      isNull,
    );
  });

  test('setBudget null removes it', () async {
    await db.setBudget(month: 'default', amountCentavos: 2500000);
    await db.setBudget(month: 'default', amountCentavos: null);
    expect(await db.effectiveBudget('2026-12'), isNull);
  });

  test('markAlertSent returns true once then false', () async {
    expect(await db.markAlertSent('2026-12:all:80'), isTrue);
    expect(await db.markAlertSent('2026-12:all:80'), isFalse);
  });

  test('archived categories are hidden unless asked for', () async {
    await db.archiveCategory('education');
    expect(
      (await db.watchCategories().first).any((c) => c.id == 'education'),
      isFalse,
    );
    expect(
      (await db.watchCategories(includeArchived: true).first).any(
        (c) => c.id == 'education',
      ),
      isTrue,
    );
  });

  test('settings get and set', () async {
    expect(await db.getSetting('displayName'), isNull);
    await db.setSetting('displayName', 'Juan');
    expect(await db.getSetting('displayName'), 'Juan');
  });
}
