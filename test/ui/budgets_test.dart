import 'package:expense_tracker/domain/money.dart';
import 'package:expense_tracker/platform/notifications.dart';
import 'package:expense_tracker/ui/budgets/budgets_screen.dart';
import 'package:expense_tracker/data/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'ui_helpers.dart';

Future<FakeNotifier> pumpBudgets(WidgetTester tester, AppDatabase db) async {
  final notify = FakeNotifier();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await db.close();
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        dbProvider.overrideWithValue(db),
        alertNotifierProvider.overrideWithValue(notify),
      ],
      child: const MaterialApp(home: BudgetsScreen()),
    ),
  );
  await settle(tester);
  return notify;
}

void main() {
  final thisMonth = monthKey(DateTime.now());

  testWidgets('saving unchanged keeps a one-month budget off every month', (
    tester,
  ) async {
    final db = memoryDb();
    await tester.runAsync(() async {
      await db.setBudget(month: 'default', amountCentavos: 2500000);
      await db.setBudget(month: thisMonth, amountCentavos: 3500000);
    });
    await pumpBudgets(tester, db);
    await tester.tap(find.byKey(const Key('save')));
    await settle(tester);
    expect(await tester.runAsync(() => db.effectiveBudget('2099-01')), 2500000);
    expect(await tester.runAsync(() => db.effectiveBudget(thisMonth)), 3500000);
  });

  testWidgets("saving 'This month only' writes the YYYY-MM row", (
    tester,
  ) async {
    final db = memoryDb();
    final notify = await pumpBudgets(tester, db);
    await tester.enterText(find.byKey(const Key('budget_all')), '25000');
    await tester.tap(find.text('This month only'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('save')));
    await settle(tester);
    expect(await tester.runAsync(() => db.effectiveBudget(thisMonth)), 2500000);
    expect(await tester.runAsync(() => db.effectiveBudget('2099-01')), isNull);
    expect(notify.permissionRequests, 1);
  });

  testWidgets('every month writes the default row, and a category limit', (
    tester,
  ) async {
    final db = memoryDb();
    await pumpBudgets(tester, db);
    await tester.enterText(find.byKey(const Key('budget_all')), '25,000');
    await tester.enterText(find.byKey(const Key('budget_transport')), '3000');
    await tester.tap(find.byKey(const Key('save')));
    await settle(tester);
    expect(await tester.runAsync(() => db.effectiveBudget('2099-01')), 2500000);
    expect(
      await tester.runAsync(
        () => db.effectiveBudget('2099-01', categoryId: 'transport'),
      ),
      300000,
    );
  });

  testWidgets('clearing a field removes the budget', (tester) async {
    final db = memoryDb();
    await tester.runAsync(
      () => db.setBudget(month: 'default', amountCentavos: 2500000),
    );
    await pumpBudgets(tester, db);
    expect(find.text('25000.00'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('budget_all')), '');
    await tester.tap(find.byKey(const Key('save')));
    await settle(tester);
    expect(await tester.runAsync(() => db.effectiveBudget(thisMonth)), isNull);
  });

  testWidgets('invalid amount blocks saving', (tester) async {
    final db = memoryDb();
    await pumpBudgets(tester, db);
    await tester.enterText(find.byKey(const Key('budget_all')), 'abc');
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('save'))).onPressed,
      isNull,
    );
  });
}
