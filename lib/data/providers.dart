import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/money.dart';
import 'db.dart';
import 'update_checker.dart';
import '../domain/currency.dart';

/// Overridden in tests to move time.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// First day of the current month. Moves on by itself at midnight on the 1st and
/// re-checks when the app comes back to the front, so an app left open keeps up.
final currentMonthProvider = NotifierProvider<CurrentMonth, DateTime>(
  CurrentMonth.new,
);

class CurrentMonth extends Notifier<DateTime> {
  Timer? _timer;

  @override
  DateTime build() {
    final life = AppLifecycleListener(onResume: _refresh);
    ref.onDispose(() {
      _timer?.cancel();
      life.dispose();
    });
    final month = _monthNow();
    _scheduleAfter(month);
    return month;
  }

  DateTime _monthNow() {
    final now = ref.read(clockProvider)();
    return DateTime(now.year, now.month);
  }

  void _scheduleAfter(DateTime month) {
    _timer?.cancel();
    final wait = DateTime(
      month.year,
      month.month + 1,
    ).difference(ref.read(clockProvider)());
    _timer = Timer(wait + const Duration(seconds: 1), _refresh);
  }

  void _refresh() {
    final month = _monthNow();
    if (month != state) state = month;
    _scheduleAfter(month);
  }
}

/// Overridden in tests with an in-memory database.
final dbProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

final apkInstallerProvider = Provider<Future<void> Function(String path)>(
  (ref) => installApk,
);

final updateCheckerProvider = Provider<UpdateChecker>((ref) {
  final checker = UpdateChecker();
  ref.onDispose(checker.close);
  return checker;
});

final balanceProvider = StreamProvider<int>(
  (ref) => ref.watch(dbProvider).watchBalance(),
);

/// Balance at the start of the current month, refreshed whenever transactions change.
final monthStartBalanceProvider = StreamProvider<int>((ref) {
  final db = ref.watch(dbProvider);
  final month = ref.watch(currentMonthProvider);
  return db.watchBalance().asyncMap((_) => db.balanceBefore(month));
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
  final income = ref.watch(thisMonthIncomeProvider).value ?? 0;
  final db = ref.watch(dbProvider);
  final month = monthKey(ref.watch(currentMonthProvider));
  final spent = db
      .watchTxns(month: month, type: TxnType.expense)
      .map((l) => l.fold(0, (a, t) => a + t.amountCentavos));
  return spent.asyncMap((s) async {
    final budget = await db.effectiveBudget(month);
    return (s, budget == null ? null : budget + income);
  });
});

final thisMonthIncomeProvider = StreamProvider<int>((ref) {
  final db = ref.watch(dbProvider);
  final month = monthKey(ref.watch(currentMonthProvider));
  return db
      .watchTxns(month: month, type: TxnType.income)
      .map((txns) => txns.fold(0, (total, txn) => total + txn.amountCentavos));
});

final currencyProvider = Provider<Currency>(
  (ref) => Currency.fromCode(ref.watch(settingProvider('currency')).value),
);

final settingProvider = StreamProvider.family<String?, String>(
  (ref, key) => ref.watch(dbProvider).watchSetting(key),
);
