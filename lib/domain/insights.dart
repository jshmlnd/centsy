import '../data/db.dart';

class CategorySpend {
  const CategorySpend(this.categoryId, this.spent, this.limit);
  final String categoryId;
  final int spent;
  final int? limit;
  bool get over => limit != null && spent > limit!;
}

class MonthSummary {
  const MonthSummary({
    required this.totalSpent,
    required this.totalIncome,
    required this.byCategory,
    required this.prevTotalSpent,
    required this.changePct,
    required this.biggestJumpCategoryId,
  });
  final int totalSpent;
  final int totalIncome;

  /// Spent descending; categories with no spend are omitted.
  final List<CategorySpend> byCategory;
  final int? prevTotalSpent;

  /// Null when the previous month had no spending.
  final double? changePct;
  final String? biggestJumpCategoryId;
}

Map<String, int> _spendByCategory(List<Txn> txns) {
  final m = <String, int>{};
  for (final t in txns.where((t) => t.type == TxnType.expense)) {
    m[t.categoryId] = (m[t.categoryId] ?? 0) + t.amountCentavos;
  }
  return m;
}

MonthSummary summarizeMonth({
  required List<Txn> month,
  required List<Txn> previousMonth,
  required Map<String, int> categoryLimits,
}) {
  final now = _spendByCategory(month);
  final prev = _spendByCategory(previousMonth);
  final total = now.values.fold(0, (a, b) => a + b);
  final prevTotal = prev.values.fold(0, (a, b) => a + b);
  final income = month
      .where((t) => t.type == TxnType.income)
      .fold(0, (a, t) => a + t.amountCentavos);

  final byCategory = [
    for (final e in now.entries)
      CategorySpend(e.key, e.value, categoryLimits[e.key]),
  ]..sort((a, b) => b.spent.compareTo(a.spent));

  String? jump;
  var bestIncrease = 0;
  for (final e in now.entries) {
    final increase = e.value - (prev[e.key] ?? 0);
    if (increase > bestIncrease) (jump, bestIncrease) = (e.key, increase);
  }

  return MonthSummary(
    totalSpent: total,
    totalIncome: income,
    byCategory: byCategory,
    prevTotalSpent: previousMonth.isEmpty ? null : prevTotal,
    changePct: prevTotal == 0 ? null : (total - prevTotal) / prevTotal * 100,
    biggestJumpCategoryId: prevTotal == 0 ? null : jump,
  );
}

enum BudgetLevel { none, ok, warning, over }

BudgetLevel budgetLevel(int spent, int? budget) {
  if (budget == null || budget <= 0) return BudgetLevel.none;
  if (spent > budget) return BudgetLevel.over;
  if (spent * 100 >= budget * 80) return BudgetLevel.warning;
  return BudgetLevel.ok;
}

/// Null when the month started at zero (Home then shows the net amount).
double? balanceChangePct({
  required int balanceNow,
  required int balanceAtMonthStart,
}) => balanceAtMonthStart == 0
    ? null
    : (balanceNow - balanceAtMonthStart) / balanceAtMonthStart.abs() * 100;
