import 'package:expense_tracker/domain/budget_alerts.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes.dart';
import '../helpers.dart';

void main() {
  test('crossedThresholds', () {
    expect(crossedThresholds(before: 19000, after: 21000, budget: 25000), [80]);
    expect(crossedThresholds(before: 19000, after: 26000, budget: 25000), [
      80,
      100,
    ]);
    expect(
      crossedThresholds(before: 21000, after: 22000, budget: 25000),
      isEmpty,
    );
    expect(
      crossedThresholds(before: 25000, after: 25000, budget: 25000),
      isEmpty,
    );
    expect(crossedThresholds(before: 24000, after: 25001, budget: 25000), [
      100,
    ]);
    expect(crossedThresholds(before: 0, after: 100, budget: 0), isEmpty);
  });

  group('checkBudgetAlerts', () {
    late AppDatabase db;
    late FakeNotifier notify;
    const month = '2026-12';
    final day = DateTime(2026, 12, 5);
    setUp(() {
      db = memoryDb();
      notify = FakeNotifier();
    });
    tearDown(() => db.close());

    Future<void> spend(int amount, {String cat = 'food'}) async {
      await db.saveTxn(makeTxn(amount: amount, categoryId: cat, at: day));
      await checkBudgetAlerts(
        db,
        notify,
        month: month,
        categoryId: cat,
        addedCentavos: amount,
      );
    }

    test('alert text uses the chosen currency', () async {
      await db.setSetting('currency', 'USD');
      await db.setBudget(month: month, amountCentavos: 10000);
      await spend(8500);
      expect(notify.shown.single.$2, contains('\$85.00 of your \$100.00'));
      expect(notify.shown.single.$2, isNot(contains('₱')));
    });

    test(
      'overall and category alerts from one save get different ids',
      () async {
        await db.setBudget(month: month, amountCentavos: 10000);
        await db.setBudget(
          month: month,
          categoryId: 'food',
          amountCentavos: 5000,
        );
        await spend(12000);
        expect(notify.shown.map((n) => n.$1), ['Over budget', 'Over budget']);
        expect(notify.ids.toSet().length, 2);
      },
    );

    test('80% alert fires once per month with the overall copy', () async {
      await db.setBudget(month: 'default', amountCentavos: 2500000);
      await spend(2100000);
      await spend(100000);
      expect(notify.shown, [
        (
          'Budget at 80%',
          "You've used ₱21,000.00 of your ₱25,000.00 monthly budget.",
        ),
      ]);
    });

    test('monthly income expands the overall alert budget only', () async {
      await db.setBudget(month: month, amountCentavos: 10000);
      await db.setBudget(
        month: month,
        categoryId: 'food',
        amountCentavos: 5000,
      );
      await db.saveTxn(
        makeTxn(
          type: TxnType.income,
          categoryId: 'salary',
          amount: 5000,
          at: day,
        ),
      );
      await spend(6000);

      expect(notify.shown, [
        ('Over budget', 'Food & Dining is ₱10.00 over its ₱50.00 limit.'),
      ]);
      expect(await db.effectiveBudget(month), 10000);
    });

    test('jumping past 100% sends one over-budget alert, not two', () async {
      await db.setBudget(
        month: 'default',
        categoryId: 'transport',
        amountCentavos: 300000,
      );
      await spend(310000, cat: 'transport');
      expect(notify.shown, [
        ('Over budget', 'Transport is ₱100.00 over its ₱3,000.00 limit.'),
      ]);
      await spend(1000, cat: 'transport');
      expect(
        notify.shown.length,
        1,
        reason: 'both thresholds were marked sent',
      );
    });

    test('no budget, no alert', () async {
      await db.saveTxn(
        makeTxn(
          type: TxnType.income,
          categoryId: 'salary',
          amount: 5000,
          at: day,
        ),
      );
      await spend(999999);
      expect(notify.shown, isEmpty);
    });

    test('budgetAlerts off, no alert', () async {
      await db.setBudget(month: 'default', amountCentavos: 1000);
      await db.setSetting('budgetAlerts', 'off');
      await spend(2000);
      expect(notify.shown, isEmpty);
    });
  });
}
