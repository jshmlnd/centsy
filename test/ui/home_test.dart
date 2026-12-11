import 'package:expense_tracker/domain/money.dart';
import 'package:expense_tracker/ui/home/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'ui_helpers.dart';

void main() {
  testWidgets('shows balance from transactions', (tester) async {
    final db = memoryDb();
    await tester.runAsync(() async {
      await db.saveTxn(
        makeTxn(type: TxnType.income, categoryId: 'salary', amount: 1000000),
      );
      await db.saveTxn(makeTxn(amount: 1903, title: 'Blue Coffee'));
    });
    await pumpWithDb(tester, db, const HomeScreen());
    expect(find.text('₱9,980.97'), findsOneWidget);
    expect(find.text('Blue Coffee'), findsOneWidget);
  });

  testWidgets('hides budget bar when no budget is set', (tester) async {
    final db = memoryDb();
    await pumpWithDb(tester, db, const HomeScreen());
    expect(find.textContaining(' of ₱'), findsNothing);
  });

  testWidgets('shows spent of budget for this month', (tester) async {
    final db = memoryDb();
    await tester.runAsync(() async {
      await db.saveTxn(makeTxn(amount: 190300));
      await db.setBudget(
        month: monthKey(DateTime.now()),
        amountCentavos: 2500000,
      );
    });
    await pumpWithDb(tester, db, const HomeScreen());
    expect(find.text('₱1,903.00 of ₱25,000.00'), findsOneWidget);
  });

  testWidgets('balance chip shows an up arrow and % change this month', (
    tester,
  ) async {
    final db = memoryDb();
    final now = DateTime.now();
    await tester.runAsync(() async {
      await db.saveTxn(
        makeTxn(
          type: TxnType.income,
          categoryId: 'salary',
          amount: 1000000,
          at: DateTime(now.year, now.month - 1, 15),
        ),
      );
      await db.saveTxn(
        makeTxn(type: TxnType.income, categoryId: 'salary', amount: 24600),
      );
    });
    await pumpWithDb(tester, db, const HomeScreen());
    expect(find.text('2.46% this month'), findsOneWidget);
    expect(find.byIcon(Icons.north_east), findsWidgets);
    expect(find.byKey(const Key('change_up')), findsOneWidget);
  });

  testWidgets('balance chip shows a down arrow when the balance fell', (
    tester,
  ) async {
    final db = memoryDb();
    final now = DateTime.now();
    await tester.runAsync(() async {
      await db.saveTxn(
        makeTxn(
          type: TxnType.income,
          categoryId: 'salary',
          amount: 1000000,
          at: DateTime(now.year, now.month - 1, 15),
        ),
      );
      await db.saveTxn(makeTxn(amount: 50000));
    });
    await pumpWithDb(tester, db, const HomeScreen());
    expect(find.text('5.00% this month'), findsOneWidget);
    expect(find.byKey(const Key('change_down')), findsOneWidget);
  });
}
