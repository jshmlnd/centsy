import 'package:expense_tracker/ui/categories/categories_screen.dart';
import 'package:expense_tracker/ui/edit_txn/edit_txn_screen.dart';
import 'package:expense_tracker/ui/widgets/txn_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'ui_helpers.dart';

void main() {
  testWidgets('archive asks to confirm and hides the category from pickers', (
    tester,
  ) async {
    final db = memoryDb();
    await pumpWithDb(tester, db, const CategoriesScreen());
    await tester.tap(find.byTooltip('Archive Education'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await settle(tester);
    final cats = await tester.runAsync(() => db.watchCategories().first);
    expect(cats!.any((c) => c.id == 'education'), isFalse);
    await tester.scrollUntilVisible(find.text('Archived'), 200);
    expect(find.text('Archived'), findsOneWidget);
  });

  testWidgets(
    'archived category hidden from picker but shown on its old transaction',
    (tester) async {
      final db = memoryDb();
      await tester.runAsync(() async {
        await db.saveTxn(
          makeTxn(amount: 500, categoryId: 'education', title: 'Books'),
        );
        await db.archiveCategory('education');
      });
      await pumpWithDb(tester, db, const EditTxnScreen());
      expect(find.widgetWithText(ChoiceChip, 'Education'), findsNothing);
      final cats = await tester.runAsync(
        () => db.watchCategories(includeArchived: true).first,
      );
      final txn = (await tester.runAsync(() => db.watchTxns().first))!.single;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TxnTile(
              txn: txn,
              category: cats!.firstWhere((c) => c.id == 'education'),
            ),
          ),
        ),
      );
      expect(find.textContaining('Education'), findsOneWidget);
    },
  );

  testWidgets('adds a new expense category', (tester) async {
    final db = memoryDb();
    await pumpWithDb(tester, db, const CategoriesScreen());
    await tester.tap(find.byTooltip('Add category'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('category_name')), 'Pets');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await settle(tester);
    final cats = await tester.runAsync(
      () => db.watchCategories(type: TxnType.expense).first,
    );
    expect(cats!.map((c) => c.name), contains('Pets'));
  });

  testWidgets('renames a category', (tester) async {
    final db = memoryDb();
    await pumpWithDb(tester, db, const CategoriesScreen());
    await tester.tap(find.text('Shopping'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('category_name')),
      'Online Shopping',
    );
    await tester.tap(find.text('Save'));
    await settle(tester);
    final cats = await tester.runAsync(() => db.watchCategories().first);
    expect(cats!.firstWhere((c) => c.id == 'shopping').name, 'Online Shopping');
  });
}
