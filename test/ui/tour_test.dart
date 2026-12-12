import 'package:expense_tracker/ui/shell.dart';
import 'package:expense_tracker/ui/widgets/budget_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'ui_helpers.dart';

Future<void> next(WidgetTester t, [int times = 1]) async {
  for (var i = 0; i < times; i++) {
    await t.tap(find.byKey(const Key('tour_next')));
    await t.pumpAndSettle();
  }
}

void main() {
  testWidgets('tour walks the stops and Done marks it seen', (t) async {
    final db = memoryDb();
    await t.runAsync(
      () => db.setBudget(month: 'default', amountCentavos: 1000000),
    );
    await pumpWithDb(t, db, const Shell());
    await t.pumpAndSettle();
    expect(find.text("What's left to spend this month."), findsOneWidget);
    expect(find.text('Step 1 of 5'), findsOneWidget);
    await next(t, 3);
    expect(
      find.text(
        "This rule fills as you spend. It turns gold at 80% and red when you're over.",
      ),
      findsOneWidget,
    );
    await next(t);
    expect(find.text('See where your money went.'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    await next(t);
    await settle(t);
    await t.pumpAndSettle();
    expect(await t.runAsync<String?>(() => db.getSetting('tourDone')), 'yes');
    expect(find.text('See where your money went.'), findsNothing);
  });

  testWidgets('no budget: the rule stop is skipped', (t) async {
    final db = memoryDb();
    await pumpWithDb(t, db, const Shell());
    await t.pumpAndSettle();
    await next(t, 2);
    expect(find.text('Log money coming in or going out.'), findsOneWidget);
    await next(t);
    expect(find.text('See where your money went.'), findsOneWidget);
    expect(find.text('Step 4 of 4'), findsOneWidget);
  });

  testWidgets('Skip ends the tour', (t) async {
    final db = memoryDb();
    await pumpWithDb(t, db, const Shell());
    await t.pumpAndSettle();
    await t.tap(find.text('Skip'));
    await settle(t);
    await t.pumpAndSettle();
    expect(await t.runAsync<String?>(() => db.getSetting('tourDone')), 'yes');
    expect(find.text('Skip'), findsNothing);
  });

  testWidgets('at 2x text the budget stop is scrolled on screen', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = memoryDb();
    await t.runAsync(
      () => db.setBudget(month: 'default', amountCentavos: 1000000),
    );
    await pumpWithDb(
      t,
      db,
      const MediaQuery(
        data: MediaQueryData(
          size: Size(360, 640),
          textScaler: TextScaler.linear(2),
        ),
        child: Shell(),
      ),
    );
    await t.pumpAndSettle();
    await next(t, 3);
    final rect = t.getRect(find.byType(BudgetBar));
    expect(rect.top, greaterThanOrEqualTo(0));
    expect(rect.bottom, lessThanOrEqualTo(640));
  });
}
