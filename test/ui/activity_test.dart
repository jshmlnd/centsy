import 'package:expense_tracker/ui/activity/activity_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'ui_helpers.dart';

void main() {
  testWidgets('groups by day with Today/Yesterday headers', (tester) async {
    final db = memoryDb();
    final now = DateTime.now();
    await tester.runAsync(() async {
      await db.saveTxn(makeTxn(amount: 100, title: 'Jollibee', at: now));
      await db.saveTxn(
        makeTxn(
          amount: 200,
          title: 'Grab',
          at: now.subtract(const Duration(days: 1)),
        ),
      );
    });
    await pumpWithDb(tester, db, const ActivityScreen());
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Jollibee'), findsOneWidget);
    expect(find.text('Grab'), findsOneWidget);
  });

  testWidgets("search 'jolli' shows only Jollibee", (tester) async {
    final db = memoryDb();
    await tester.runAsync(() async {
      await db.saveTxn(makeTxn(amount: 100, title: 'Jollibee'));
      await db.saveTxn(makeTxn(amount: 200, title: 'Grab'));
    });
    await pumpWithDb(tester, db, const ActivityScreen());
    await tester.enterText(find.byType(TextField), 'jolli');
    await settle(tester);
    expect(find.text('Jollibee'), findsOneWidget);
    expect(find.text('Grab'), findsNothing);
  });

  testWidgets('Income filter hides expenses', (tester) async {
    final db = memoryDb();
    await tester.runAsync(() async {
      await db.saveTxn(makeTxn(amount: 100, title: 'Jollibee'));
      await db.saveTxn(
        makeTxn(
          amount: 5000,
          title: 'Payday',
          type: TxnType.income,
          categoryId: 'salary',
        ),
      );
    });
    await pumpWithDb(tester, db, const ActivityScreen());
    await tester.tap(find.widgetWithText(ChoiceChip, 'Income'));
    await settle(tester);
    expect(find.text('Payday'), findsOneWidget);
    expect(find.text('Jollibee'), findsNothing);
  });

  testWidgets('last month is hidden by default and shown with All time', (
    tester,
  ) async {
    final db = memoryDb();
    final now = DateTime.now();
    await tester.runAsync(
      () => db.saveTxn(
        makeTxn(
          amount: 100,
          title: 'Old one',
          at: DateTime(now.year, now.month - 1, 15),
        ),
      ),
    );
    await pumpWithDb(tester, db, const ActivityScreen());
    expect(find.text('Old one'), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'All time'));
    await settle(tester);
    expect(find.text('Old one'), findsOneWidget);
  });

  testWidgets('empty state text', (tester) async {
    final db = memoryDb();
    await pumpWithDb(tester, db, const ActivityScreen());
    expect(find.text('No transactions yet. Tap + to add one.'), findsOneWidget);
  });

  testWidgets('follows the new month at midnight on the 1st', (tester) async {
    var now = DateTime(2026, 11, 30, 23, 59, 58);
    final db = memoryDb();
    await pumpWithDb(tester, db, const ActivityScreen(), clock: () => now);
    expect(find.text('November 2026'), findsOneWidget);
    now = DateTime(2026, 12, 1, 0, 0, 1);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    expect(find.text('December 2026'), findsOneWidget);
  });
}
