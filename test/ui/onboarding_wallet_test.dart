import 'package:expense_tracker/app.dart';
import 'package:expense_tracker/ui/shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'ui_helpers.dart';

Future<void> go(WidgetTester t) async {
  await settle(t);
  await t.pumpAndSettle();
}

Future<String?> setting(WidgetTester t, AppDatabase db, String k) =>
    t.runAsync<String?>(() => db.getSetting(k));

void main() {
  testWidgets('cash saves Cash', (t) async {
    final db = memoryDb();
    await t.runAsync(() => db.setSetting('onboardingStep', 'wallet'));
    await pumpWithDb(t, db, const AppGate());
    await t.tap(find.byKey(const Key('kind_cash')));
    await t.pump();
    await t.tap(find.byKey(const Key('onboarding_primary')));
    await go(t);
    expect(await setting(t, db, 'walletName'), 'Cash');
    expect(await setting(t, db, 'walletKind'), 'cash');
    expect(await setting(t, db, 'walletBrand'), '');
    expect(find.text('Get a heads-up before you overspend'), findsOneWidget);
  });

  testWidgets('brand list follows the currency', (t) async {
    final db = memoryDb();
    await t.runAsync(() async {
      await db.setSetting('onboardingStep', 'wallet');
      await db.setSetting('currency', 'PHP');
    });
    await pumpWithDb(t, db, const AppGate());
    await t.tap(find.byKey(const Key('kind_digital')));
    await t.pump();
    expect(find.byKey(const Key('brand_gotyme')), findsOneWidget);
    expect(find.byKey(const Key('brand_paypal')), findsNothing);
    expect(find.text('Go'), findsOneWidget);
    await t.ensureVisible(find.byKey(const Key('brand_gotyme')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('brand_gotyme')));
    await t.pump();
    await t.tap(find.byKey(const Key('onboarding_primary')));
    await go(t);
    expect(await setting(t, db, 'walletName'), 'GoTyme');
    expect(await setting(t, db, 'walletBrand'), 'gotyme');
    expect(await setting(t, db, 'walletKind'), 'digital');
  });

  testWidgets('Other needs a non-blank name and is restored on resume', (
    t,
  ) async {
    final db = memoryDb();
    await t.runAsync(() => db.setSetting('onboardingStep', 'wallet'));
    await pumpWithDb(t, db, const AppGate());
    await t.tap(find.byKey(const Key('kind_card')));
    await t.pump();
    await t.scrollUntilVisible(find.byKey(const Key('brand_other')), 200);
    await t.tap(find.byKey(const Key('brand_other')));
    await t.pump();
    await t.enterText(find.byKey(const Key('other_field')), '   ');
    await t.pump();
    expect(
      t
          .widget<FilledButton>(find.byKey(const Key('onboarding_primary')))
          .onPressed,
      isNull,
    );
    await t.enterText(find.byKey(const Key('other_field')), 'Chase debit');
    await t.pump();
    await t.tap(find.byKey(const Key('onboarding_primary')));
    await go(t);
    expect(await setting(t, db, 'walletName'), 'Chase debit');
    expect(await setting(t, db, 'walletBrand'), 'other');
    await t.tap(find.byTooltip('Back'));
    await go(t);
    expect(find.widgetWithText(TextField, 'Chase debit'), findsOneWidget);
  });

  testWidgets('Allow asks for permission and finishes onboarding', (t) async {
    final db = memoryDb();
    final notify = FakeNotifier();
    await t.runAsync(() async {
      await db.setSetting('onboardingStep', 'alerts');
      await db.setSetting('tourDone', 'yes');
    });
    await pumpWithDb(t, db, const AppGate(), notify: notify);
    await t.tap(find.text('Allow notifications'));
    await go(t);
    expect(notify.permissionRequests, 1);
    expect(await setting(t, db, 'notificationsAsked'), 'yes');
    expect(await setting(t, db, 'onboarded'), 'yes');
    expect(find.byType(Shell), findsOneWidget);
  });

  testWidgets('Not now finishes without asking', (t) async {
    final db = memoryDb();
    final notify = FakeNotifier();
    await t.runAsync(() async {
      await db.setSetting('onboardingStep', 'alerts');
      await db.setSetting('tourDone', 'yes');
    });
    await pumpWithDb(t, db, const AppGate(), notify: notify);
    await t.tap(find.text('Not now'));
    await go(t);
    expect(notify.permissionRequests, 0);
    expect(await setting(t, db, 'notificationsAsked'), 'yes');
    expect(await setting(t, db, 'onboarded'), 'yes');
  });

  testWidgets('wallet step fits at 2x text on a small phone', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = memoryDb();
    await t.runAsync(() => db.setSetting('onboardingStep', 'wallet'));
    await pumpWithDb(
      t,
      db,
      const MediaQuery(
        data: MediaQueryData(
          size: Size(360, 640),
          textScaler: TextScaler.linear(2),
        ),
        child: AppGate(),
      ),
    );
    await t.tap(find.byKey(const Key('kind_digital')));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(
      find.byKey(const Key('onboarding_primary')).hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets("a brand from another currency isn't saved", (t) async {
    final db = memoryDb();
    await t.runAsync(() async {
      await db.setSetting('onboardingStep', 'wallet');
      await db.setSetting('currency', 'USD');
      await db.setSetting('walletKind', 'digital');
      await db.setSetting('walletBrand', 'gcash');
      await db.setSetting('walletName', 'GCash');
    });
    await pumpWithDb(t, db, const AppGate());
    expect(
      t
          .widget<FilledButton>(find.byKey(const Key('onboarding_primary')))
          .onPressed,
      isNull,
    );
  });
}
