import '../data/db.dart';
import '../platform/notifications.dart';
import 'currency.dart';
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
  final currency = Currency.fromCode(await db.getSetting('currency'));
  String money(int minor) => formatMoney(minor, currency);
  final transactions = await db.txnsInMonth(month);
  final expenses = transactions
      .where((t) => t.type == TxnType.expense)
      .toList();
  final income = transactions
      .where((t) => t.type == TxnType.income)
      .fold(0, (total, t) => total + t.amountCentavos);

  for (final cat in <String?>[null, categoryId]) {
    final savedBudget = await db.effectiveBudget(month, categoryId: cat);
    if (savedBudget == null) continue;
    final budget = savedBudget + (cat == null ? income : 0);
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
    // One id per budget per month, so the overall and category alerts never overwrite each other.
    final id = _stableId('$month:${cat ?? 'all'}');
    if (fresh.last == 100) {
      final over = money(after - budget);
      await notify.show(
        'Over budget',
        name == null
            ? "You're $over over your ${money(budget)} monthly budget."
            : '$name is $over over its ${money(budget)} limit.',
        id: id,
      );
    } else {
      await notify.show(
        'Budget at 80%',
        "You've used ${money(after)} of your ${money(budget)} ${name ?? 'monthly'} budget.",
        id: id,
      );
    }
  }
}

/// FNV-1a: same key gives the same id on every run (String.hashCode does not).
int _stableId(String key) {
  var h = 0x811c9dc5;
  for (final c in key.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0x7fffffff;
  }
  return h;
}
