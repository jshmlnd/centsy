import '../data/db.dart';
import '../platform/notifications.dart';
import 'money.dart';

/// The subset of [80, 100] crossed going from [before] to [after]. 100 means strictly over.
List<int> crossedThresholds({
  required int before,
  required int after,
  required int budget,
}) {
  if (budget <= 0) return const [];
  return [
    if (before * 100 < budget * 80 && after * 100 >= budget * 80) 80,
    if (before <= budget && after > budget) 100,
  ];
}

/// Checks the overall budget and [categoryId]'s limit after an expense of [addedCentavos]
/// in [month]. Each threshold alerts once per month; when both are crossed at once only
/// the over-budget alert is shown.
Future<void> checkBudgetAlerts(
  AppDatabase db,
  AlertNotifier notify, {
  required String month,
  required String categoryId,
  required int addedCentavos,
}) async {
  if (addedCentavos <= 0) return;
  if (await db.getSetting('budgetAlerts') == 'off') return;
  final expenses = (await db.txnsInMonth(month))
      .where((t) => t.type == TxnType.expense)
      .toList();

  for (final cat in <String?>[null, categoryId]) {
    final budget = await db.effectiveBudget(month, categoryId: cat);
    if (budget == null) continue;
    final after = expenses
        .where((t) => cat == null || t.categoryId == cat)
        .fold(0, (a, t) => a + t.amountCentavos);
    final fresh = <int>[];
    for (final t in crossedThresholds(
      before: after - addedCentavos,
      after: after,
      budget: budget,
    )) {
      if (await db.markAlertSent('$month:${cat ?? 'all'}:$t')) fresh.add(t);
    }
    if (fresh.isEmpty) continue;

    final name = cat == null
        ? null
        : (await db.watchCategories(includeArchived: true).first)
              .where((c) => c.id == cat)
              .firstOrNull
              ?.name;
    if (fresh.last == 100) {
      final over = formatPeso(after - budget);
      await notify.show(
        'Over budget',
        name == null
            ? "You're $over over your ${formatPeso(budget)} monthly budget."
            : '$name is $over over its ${formatPeso(budget)} limit.',
      );
    } else {
      await notify.show(
        'Budget at 80%',
        "You've used ${formatPeso(after)} of your ${formatPeso(budget)} ${name ?? 'monthly'} budget.",
      );
    }
  }
}
