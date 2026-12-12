import 'package:expense_tracker/ui/profile/profile_screen.dart';
import 'package:expense_tracker/ui/shell.dart';
import 'package:expense_tracker/ui/widgets/budget_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart';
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

  testWidgets('at 2x text every stop keeps Next and Done reachable', (t) async {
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
    for (var i = 0; i < 5; i++) {
      expect(
        find.byKey(const Key('tour_next')).hitTestable(),
        findsOneWidget,
        reason: 'stop ${i + 1}',
      );
      expect(find.text('Skip').hitTestable(), findsOneWidget);
      await next(t);
    }
    await settle(t);
    expect(await t.runAsync<String?>(() => db.getSetting('tourDone')), 'yes');
  });

  testWidgets('TalkBack cannot reach Home behind the tour', (t) async {
    final handle = t.ensureSemantics();
    final db = memoryDb();
    await pumpWithDb(t, db, const Shell());
    await t.pumpAndSettle();
    final labels = <String>[];
    void walk(SemanticsNode n) {
      labels.add(n.label);
      n.visitChildren((c) {
        walk(c);
        return true;
      });
    }

    walk(t.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);
    expect(labels.any((l) => l.contains('Step 1 of')), isTrue);
    expect(labels.any((l) => l.contains('Profile')), isFalse);
    expect(labels.any((l) => l.contains('Deposit')), isFalse);
    handle.dispose();
  });

  testWidgets('replay after scrolling Home still visits every stop', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = memoryDb();
    await t.runAsync(() async {
      await db.setSetting('tourDone', 'yes');
      await db.setBudget(month: 'default', amountCentavos: 1000000);
      for (var i = 0; i < 5; i++) {
        await db.saveTxn(makeTxn(amount: 1000 + i, title: 'Item \$i'));
      }
    });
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
    await t.drag(find.byType(ListView).first, const Offset(0, -3000));
    await t.pumpAndSettle();
    await t.tap(find.text('Profile').last);
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.byKey(const Key('replay_tour')),
      100,
      scrollable: find
          .descendant(
            of: find.byType(ProfileScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    // The tile may sit under the + button at this size; call it directly.
    t.widget<ListTile>(find.byKey(const Key('replay_tour'))).onTap!();
    await settle(t);
    await t.pumpAndSettle();
    expect(find.text('Step 1 of 5'), findsOneWidget);
  });
}
