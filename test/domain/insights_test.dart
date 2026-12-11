import 'package:expense_tracker/domain/insights.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  test('empty month', () {
    final s = summarizeMonth(
      month: const [],
      previousMonth: const [],
      categoryLimits: const {},
    );
    expect(s.totalSpent, 0);
    expect(s.totalIncome, 0);
    expect(s.byCategory, isEmpty);
    expect(s.changePct, isNull);
    expect(s.biggestJumpCategoryId, isNull);
  });

  test('category spend against limits, sorted by spend', () {
    final s = summarizeMonth(
      month: [
        makeTxn(amount: 6200, categoryId: 'food'),
        makeTxn(amount: 3100, categoryId: 'transport'),
      ],
      previousMonth: const [],
      categoryLimits: const {'food': 7000, 'transport': 3000},
    );
    expect(s.byCategory.map((c) => c.categoryId), ['food', 'transport']);
    expect(s.byCategory[0].over, isFalse);
    expect(s.byCategory[1].over, isTrue);
    expect(s.totalSpent, 9300);
  });

  test('income is counted separately from spend', () {
    final s = summarizeMonth(
      month: [
        makeTxn(amount: 500, type: TxnType.income, categoryId: 'salary'),
        makeTxn(amount: 100),
      ],
      previousMonth: const [],
      categoryLimits: const {},
    );
    expect(s.totalSpent, 100);
    expect(s.totalIncome, 500);
    expect(s.byCategory.single.categoryId, 'food');
  });

  test('comparison with previous month and biggest jump', () {
    final s = summarizeMonth(
      month: [
        makeTxn(amount: 10000, categoryId: 'food'),
        makeTxn(amount: 8400, categoryId: 'transport'),
      ],
      previousMonth: [
        makeTxn(amount: 10429, categoryId: 'food'),
        makeTxn(amount: 6000, categoryId: 'transport'),
      ],
      categoryLimits: const {},
    );
    expect(s.prevTotalSpent, 16429);
    expect(s.changePct, closeTo(12.0, 0.01));
    expect(s.biggestJumpCategoryId, 'transport');
  });

  test('budgetLevel', () {
    expect(budgetLevel(0, 25000), BudgetLevel.ok);
    expect(budgetLevel(19999, 25000), BudgetLevel.ok);
    expect(budgetLevel(20000, 25000), BudgetLevel.warning);
    expect(budgetLevel(25000, 25000), BudgetLevel.warning);
    expect(budgetLevel(25001, 25000), BudgetLevel.over);
    expect(budgetLevel(100, null), BudgetLevel.none);
    expect(budgetLevel(100, 0), BudgetLevel.none);
  });

  test('balanceChangePct', () {
    expect(
      balanceChangePct(balanceNow: 1266139, balanceAtMonthStart: 1235700),
      closeTo(2.46, 0.01),
    );
    expect(balanceChangePct(balanceNow: 500, balanceAtMonthStart: 0), isNull);
    expect(
      balanceChangePct(balanceNow: -50, balanceAtMonthStart: -100),
      closeTo(50.0, 0.01),
    );
  });
}
