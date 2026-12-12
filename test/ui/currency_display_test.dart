import 'package:expense_tracker/app.dart';
import 'package:expense_tracker/data/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:expense_tracker/domain/currency.dart';
import 'package:expense_tracker/ui/activity/activity_screen.dart';
import 'package:expense_tracker/ui/edit_txn/edit_txn_screen.dart';
import 'package:expense_tracker/ui/home/home_screen.dart';
import 'package:expense_tracker/ui/widgets/currency_scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'ui_helpers.dart';

void main() {
  testWidgets('Home shows dollars', (t) async {
    final db = memoryDb();
    await t.runAsync(() async {
      await db.saveTxn(makeTxn(amount: 190300));
      await db.setBudget(month: 'default', amountCentavos: 2500000);
    });
    await pumpWithDb(
      t,
      db,
      const CurrencyScope(currency: Currency.usd, child: HomeScreen()),
    );
    expect(find.text('\$23,097.00'), findsOneWidget);
    expect(find.text('left of your \$25,000.00 budget'), findsOneWidget);
    expect(find.text('\$1,903.00 of \$25,000.00'), findsOneWidget);
    expect(find.textContaining('₱'), findsNothing);
  });

  testWidgets('Activity shows yen without cents', (t) async {
    final db = memoryDb();
    await t.runAsync(() => db.saveTxn(makeTxn(amount: 1235, title: 'Ramen')));
    await pumpWithDb(
      t,
      db,
      const CurrencyScope(currency: Currency.jpy, child: ActivityScreen()),
    );
    expect(find.text('\u2212\u2009¥1,235'), findsWidgets);
  });

  testWidgets('entry rejects decimals in yen and saves whole yen', (t) async {
    final db = memoryDb();
    await pumpWithDb(
      t,
      db,
      const CurrencyScope(currency: Currency.jpy, child: EditTxnScreen()),
    );
    expect(find.text('¥ '), findsOneWidget);
    await t.enterText(find.byKey(const Key('amount')), '12.5');
    await t.pump();
    expect(
      find.text('Enter an amount between ¥1 and ¥999,999,999'),
      findsOneWidget,
    );
    await t.enterText(find.byKey(const Key('amount')), '1235');
    await t.enterText(find.byKey(const Key('title')), 'Ramen');
    await t.tap(find.text('Food & Dining'));
    await t.pump();
    await t.tap(find.byKey(const Key('save')));
    await settle(t);
    final txns = await t.runAsync(() => db.watchTxns().first);
    expect(txns!.single.amountCentavos, 1235);
  });

  testWidgets('the app follows the currency setting', (t) async {
    final db = memoryDb();
    await t.runAsync(() async {
      await db.setSetting('onboarded', 'yes');
      await db.setSetting('tourDone', 'yes');
      await db.setSetting('currency', 'GBP');
      await db.setBudget(month: 'default', amountCentavos: 100000);
    });
    addTearDown(() async {
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
      await db.close();
    });
    await t.pumpWidget(
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: const ExpenseApp(),
      ),
    );
    await settle(t);
    expect(find.text('left of your £1,000.00 budget'), findsOneWidget);
  });

  testWidgets('the full app enters yen on a pushed screen', (tester) async {
    final db = memoryDb();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      await db.close();
    });
    await tester.runAsync(() async {
      await db.setSetting('onboarded', 'yes');
      await db.setSetting('tourDone', 'yes');
      await db.setSetting('currency', 'JPY');
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: const ExpenseApp(),
      ),
    );
    await settle(tester);
    await tester.tap(find.byTooltip('Add transaction'));
    await tester.pumpAndSettle();
    expect(find.text('¥ '), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amount')), '1235');
    await tester.tap(find.text('Food & Dining'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('save')));
    await settle(tester);
    await tester.pumpAndSettle();
    final txns = await tester.runAsync(() => db.watchTxns().first);
    expect(txns!.single.amountCentavos, 1235);
  });
}
