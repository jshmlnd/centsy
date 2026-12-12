import 'package:expense_tracker/app.dart';
import 'package:expense_tracker/data/providers.dart';
import 'package:expense_tracker/domain/money.dart';
import 'package:expense_tracker/scan/receipt_parser.dart';
import 'package:expense_tracker/scan/receipt_store.dart';
import 'package:expense_tracker/ui/edit_txn/edit_txn_screen.dart';
import 'package:expense_tracker/platform/notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'ui_helpers.dart';

Future<List<Txn>> allTxns(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(() => db.watchTxns().first))!;

class _Store implements ReceiptStore {
  @override
  Future<String> keep(String sourcePath, String txnId) async =>
      'kept/$txnId.jpg';
}

void main() {
  testWidgets(
    'prefill from a scan fills the fields and keeps items and photo',
    (tester) async {
      final db = memoryDb();
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
        await db.close();
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dbProvider.overrideWithValue(db),
            alertNotifierProvider.overrideWithValue(FakeNotifier()),
            receiptStoreProvider.overrideWithValue(_Store()),
          ],
          child: MaterialApp(
            home: EditTxnScreen(
              prefill: ParsedReceipt(
                merchant: 'Jollibee',
                date: DateTime(2026, 12, 10, 12, 41),
                totalCentavos: 26100,
                items: const [ReceiptItem('Chickenjoy', 9900)],
                categoryId: 'food',
              ),
              receiptPath: 'photo.jpg',
            ),
          ),
        ),
      );
      await settle(tester);
      expect(find.text('261.00'), findsOneWidget);
      expect(find.text('Jollibee'), findsOneWidget);
      await tester.tap(find.byKey(const Key('save')));
      await settle(tester);
      final t = (await allTxns(tester, db)).single;
      expect(t.amountCentavos, 26100);
      expect(t.occurredAt, DateTime(2026, 12, 10, 12, 41));
      expect(t.receiptPath, 'kept/${t.id}.jpg');
      expect(t.itemsJson, contains('Chickenjoy'));
    },
  );

  testWidgets('saves an expense', (tester) async {
    final db = memoryDb();
    await pumpWithDb(tester, db, const EditTxnScreen());
    expect(find.text('New expense'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amount')), '1,234.50');
    await tester.enterText(find.byKey(const Key('title')), 'Jollibee');
    await tester.tap(find.text('Food & Dining'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('save')));
    await settle(tester);
    final txns = await allTxns(tester, db);
    expect(txns.single.amountCentavos, 123450);
    expect(txns.single.type, TxnType.expense);
    expect(txns.single.categoryId, 'food');
    expect(txns.single.title, 'Jollibee');
  });

  testWidgets(
    'saving an expense that crosses 80% of the budget shows an alert',
    (tester) async {
      final db = memoryDb();
      final notify = FakeNotifier();
      await tester.runAsync(
        () => db.setBudget(
          month: monthKey(DateTime.now()),
          amountCentavos: 100000,
        ),
      );
      await pumpWithDb(tester, db, const EditTxnScreen(), notify: notify);
      await tester.enterText(find.byKey(const Key('amount')), '850');
      await tester.tap(find.text('Food & Dining'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('save')));
      await settle(tester);
      expect(notify.shown.single.$1, 'Budget at 80%');
    },
  );

  testWidgets('rejects 12.345 and 0', (tester) async {
    final db = memoryDb();
    await pumpWithDb(tester, db, const EditTxnScreen());
    await tester.tap(find.text('Food & Dining'));
    for (final bad in ['12.345', '0']) {
      await tester.enterText(find.byKey(const Key('amount')), bad);
      await tester.pump();
      expect(
        find.text('Enter an amount between ₱0.01 and ₱9,999,999.99'),
        findsOneWidget,
        reason: bad,
      );
      expect(
        tester.widget<FilledButton>(find.byKey(const Key('save'))).onPressed,
        isNull,
        reason: bad,
      );
    }
    expect(await allTxns(tester, db), isEmpty);
  });

  testWidgets('blank title defaults to the category name', (tester) async {
    final db = memoryDb();
    await pumpWithDb(tester, db, const EditTxnScreen());
    await tester.enterText(find.byKey(const Key('amount')), '50');
    await tester.tap(find.text('Transport'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('save')));
    await settle(tester);
    expect((await allTxns(tester, db)).single.title, 'Transport');
  });

  testWidgets('editing keeps the id and changes the amount', (tester) async {
    final db = memoryDb();
    final t = makeTxn(id: 'abc', amount: 1000, title: 'Grab');
    await tester.runAsync(() => db.saveTxn(t));
    await pumpWithDb(tester, db, EditTxnScreen(existing: t));
    expect(find.text('Edit transaction'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('amount')), '25');
    await tester.pump();
    await tester.tap(find.byKey(const Key('save')));
    await settle(tester);
    final txns = await allTxns(tester, db);
    expect(txns.single.id, 'abc');
    expect(txns.single.amountCentavos, 2500);
  });

  testWidgets('delete asks to confirm then soft-deletes', (tester) async {
    final db = memoryDb();
    final t = makeTxn(id: 'abc', amount: 1000);
    await tester.runAsync(() => db.saveTxn(t));
    await pumpWithDb(tester, db, EditTxnScreen(existing: t));
    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete this transaction?'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await settle(tester);
    expect(await allTxns(tester, db), isEmpty);
  });

  testWidgets('Deposit opens income entry, Withdraw and + open expense entry', (
    tester,
  ) async {
    final db = memoryDb();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      await db.close();
    });
    await tester.runAsync(() async {
      await db.setSetting('onboarded', 'yes');
      await db.setSetting('tourDone', 'yes');
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dbProvider.overrideWithValue(db)],
        child: const ExpenseApp(),
      ),
    );
    await settle(tester);

    for (final (button, title) in [
      (find.text('Deposit'), 'New income'),
      (find.text('Withdraw'), 'New expense'),
      (find.byTooltip('Add transaction'), 'New expense'),
    ]) {
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a failed save shows a message and lets you try again', (
    tester,
  ) async {
    final db = BrokenSaveDb();
    await pumpWithDb(tester, db, const EditTxnScreen());
    await tester.enterText(find.byKey(const Key('amount')), '150');
    await tester.tap(find.text('Transport'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('save')));
    await settle(tester);
    await tester.pump();
    expect(find.text("Couldn't save. Please try again."), findsOneWidget);
    expect(find.byType(EditTxnScreen), findsOneWidget);
  });
}
