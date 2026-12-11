import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/money.dart';
import 'db.dart';

/// Overridden in tests with an in-memory database.
final dbProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

final balanceProvider = StreamProvider<int>(
  (ref) => ref.watch(dbProvider).watchBalance(),
);

/// Balance at the start of the current month, refreshed whenever transactions change.
final monthStartBalanceProvider = StreamProvider<int>((ref) {
  final db = ref.watch(dbProvider);
  final now = DateTime.now();
  return db.watchBalance().asyncMap(
    (_) => db.balanceBefore(DateTime(now.year, now.month)),
  );
});

final recentTxnsProvider = StreamProvider<List<Txn>>(
  (ref) => ref.watch(dbProvider).watchTxns().map((l) => l.take(5).toList()),
);

/// All categories including archived ones, for displaying existing transactions.
final categoryMapProvider = StreamProvider<Map<String, TxnCategory>>(
  (ref) => ref
      .watch(dbProvider)
      .watchCategories(includeArchived: true)
      .map((l) => {for (final c in l) c.id: c}),
);

final budgetChangesProvider = StreamProvider<void>(
  (ref) => ref.watch(dbProvider).watchBudgetChanges(),
);

/// (spent, budget) for the overall budget of the current month.
final thisMonthBudgetProvider = StreamProvider<(int, int?)>((ref) {
  ref.watch(budgetChangesProvider);
  final db = ref.watch(dbProvider);
  final month = monthKey(DateTime.now());
  final spent = db
      .watchTxns(month: month, type: TxnType.expense)
      .map((l) => l.fold(0, (a, t) => a + t.amountCentavos));
  return spent.asyncMap((s) async => (s, await db.effectiveBudget(month)));
});

final settingProvider = StreamProvider.family<String?, String>(
  (ref, key) => ref.watch(dbProvider).watchSetting(key),
);
