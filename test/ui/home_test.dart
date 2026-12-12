import 'package:expense_tracker/domain/money.dart';
import 'package:expense_tracker/ui/home/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ui_helpers.dart';

void main() {
  testWidgets('note shows what is left of the monthly budget', (tester) async {
    final db = memoryDb();
    await tester.runAsync(() async {
      await db.saveTxn(
        makeTxn(type: TxnType.income, categoryId: 'salary', amount: 1000000),
      );
      await db.saveTxn(makeTxn(amount: 190300, title: 'Blue Coffee'));
      await db.setBudget(month: 'default', amountCentavos: 2500000);
    });
    await pumpWithDb(tester, db, const HomeScreen());
    expect(find.text('₱23,097.00'), findsOneWidget);
    expect(find.text('left of your ₱25,000.00 budget'), findsOneWidget);
    expect(find.text('Blue Coffee'), findsOneWidget);
  });

  testWidgets('note shows how far over the budget you are', (tester) async {
    final db = memoryDb();
    await tester.runAsync(() async {
      await db.saveTxn(makeTxn(amount: 1076100));
      await db.setBudget(month: 'default', amountCentavos: 1000000);
    });
    await pumpWithDb(tester, db, const HomeScreen());
    expect(find.text('\u2212\u2009₱761.00'), findsOneWidget);
    expect(find.text('over your ₱10,000.00 budget'), findsOneWidget);
  });

  testWidgets('without a budget the note shows spent this month', (
    tester,
  ) async {
    final db = memoryDb();
    await tester.runAsync(() => db.saveTxn(makeTxn(amount: 1903)));
    await pumpWithDb(tester, db, const HomeScreen());
    expect(find.text('₱19.03'), findsOneWidget);
    expect(find.text('spent this month · no budget set'), findsOneWidget);
  });

  testWidgets('note is labelled with the wallet name, Cash by default', (
    tester,
  ) async {
    final db = memoryDb();
    await pumpWithDb(tester, db, const HomeScreen());
    expect(find.text('Cash'), findsOneWidget);
    expect(find.text('Balance'), findsNothing);

    final db2 = memoryDb();
    await tester.runAsync(() => db2.setSetting('walletName', 'GCash'));
    await pumpWithDb(tester, db2, const HomeScreen());
    expect(find.text('GCash'), findsOneWidget);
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

  testWidgets('Home moves to the new month at midnight on the 1st', (
    tester,
  ) async {
    var now = DateTime(2026, 11, 30, 23, 59, 58);
    final db = memoryDb();
    await tester.runAsync(() async {
      await db.saveTxn(makeTxn(amount: 900000, at: DateTime(2026, 11, 10)));
      await db.setBudget(month: 'default', amountCentavos: 1000000);
    });
    await pumpWithDb(tester, db, const HomeScreen(), clock: () => now);
    expect(find.text('₱9,000.00 of ₱10,000.00'), findsOneWidget);

    now = DateTime(2026, 12, 1, 0, 0, 1);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    expect(find.text('₱0.00 of ₱10,000.00'), findsOneWidget);
  });

  testWidgets('card shows the wallet mark', (tester) async {
    final db = memoryDb();
    await tester.runAsync(() async {
      await db.setSetting('walletKind', 'digital');
      await db.setSetting('walletBrand', 'gotyme');
      await db.setSetting('walletName', 'GoTyme');
    });
    await pumpWithDb(tester, db, const HomeScreen());
    expect(find.text('GoTyme'), findsOneWidget);
    expect(find.text('Go'), findsOneWidget);
  });
}
