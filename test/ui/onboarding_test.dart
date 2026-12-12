import 'package:expense_tracker/app.dart';
import 'package:expense_tracker/ui/shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'ui_helpers.dart';

Future<void> go(WidgetTester t) async {
  await settle(t);
  await t.pumpAndSettle();
}

FilledButton primary(WidgetTester t) =>
    t.widget<FilledButton>(find.byKey(const Key('onboarding_primary')));

void main() {
  testWidgets('fresh install opens on Welcome; offline goes to Name', (
    t,
  ) async {
    final db = memoryDb();
    await pumpWithDb(t, db, const AppGate());
    expect(find.text('Know where your money went.'), findsOneWidget);
    final google = t.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Continue with Google'),
    );
    expect(google.onPressed, isNull);
    await t.tap(find.text('Continue offline'));
    await go(t);
    expect(find.text('What should we call you?'), findsOneWidget);
    expect(await t.runAsync(() => db.getSetting('onboardingStep')), 'name');
  });

  testWidgets('blank name keeps Continue disabled; a name saves and moves on', (
    t,
  ) async {
    final db = memoryDb();
    await t.runAsync(() => db.setSetting('onboardingStep', 'name'));
    await pumpWithDb(t, db, const AppGate());
    await t.enterText(find.byKey(const Key('name_field')), '   ');
    await t.pump();
    expect(primary(t).onPressed, isNull);
    await t.enterText(find.byKey(const Key('name_field')), '  Ana  ');
    await t.pump();
    await t.tap(find.byKey(const Key('onboarding_primary')));
    await go(t);
    expect(await t.runAsync(() => db.getSetting('displayName')), 'Ana');
    expect(find.text('Choose your main currency'), findsOneWidget);
  });

  testWidgets('double-tapping Continue moves exactly one step', (t) async {
    final db = memoryDb();
    await t.runAsync(() => db.setSetting('onboardingStep', 'name'));
    await pumpWithDb(t, db, const AppGate());
    await t.enterText(find.byKey(const Key('name_field')), 'Ana');
    await t.pump();
    await t.tap(find.byKey(const Key('onboarding_primary')));
    await t.tap(
      find.byKey(const Key('onboarding_primary')),
      warnIfMissed: false,
    );
    await go(t);
    expect(await t.runAsync(() => db.getSetting('onboardingStep')), 'currency');
  });

  testWidgets('currency saves the chosen code; Back returns to Name', (
    t,
  ) async {
    final db = memoryDb();
    await t.runAsync(() => db.setSetting('onboardingStep', 'currency'));
    await pumpWithDb(t, db, const AppGate());
    await t.tap(find.byKey(const Key('currency_JPY')));
    await t.pump();
    await t.tap(find.byKey(const Key('onboarding_primary')));
    await go(t);
    expect(await t.runAsync(() => db.getSetting('currency')), 'JPY');
    expect(find.byKey(const Key('step_wallet')), findsOneWidget);
    await t.tap(find.byTooltip('Back'));
    await go(t);
    expect(find.text('Choose your main currency'), findsOneWidget);
    await t.tap(find.byTooltip('Back'));
    await go(t);
    expect(find.text('What should we call you?'), findsOneWidget);
  });

  testWidgets('existing install: name prefilled, currency set to PHP', (
    t,
  ) async {
    final db = memoryDb();
    await t.runAsync(() async {
      await db.saveTxn(makeTxn(amount: 1903));
      await db.setSetting('displayName', 'Joshua');
    });
    await pumpWithDb(t, db, const AppGate());
    expect(await t.runAsync(() => db.getSetting('currency')), 'PHP');
    await t.tap(find.text('Continue offline'));
    await go(t);
    expect(find.widgetWithText(TextField, 'Joshua'), findsOneWidget);
  });

  testWidgets('onboarded goes straight to the app', (t) async {
    final db = memoryDb();
    await t.runAsync(() async {
      await db.setSetting('onboarded', 'yes');
      await db.setSetting('tourDone', 'yes');
    });
    await pumpWithDb(t, db, const AppGate());
    expect(find.byType(Shell), findsOneWidget);
  });

  testWidgets('Android back goes to the previous step', (t) async {
    final db = memoryDb();
    await t.runAsync(() => db.setSetting('onboardingStep', 'currency'));
    await pumpWithDb(t, db, const AppGate());
    await t.binding.handlePopRoute();
    await go(t);
    expect(find.text('What should we call you?'), findsOneWidget);
  });

  testWidgets('the primary button grows with large text', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final db = memoryDb();
    await t.runAsync(() => db.setSetting('onboardingStep', 'alerts'));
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
    final button = t.getSize(find.byKey(const Key('onboarding_primary')));
    final label = t.getSize(find.text('Allow notifications'));
    expect(button.height, greaterThanOrEqualTo(label.height + 16));
  });

  testWidgets('existing install picking yen at onboarding rescales its pesos', (
    t,
  ) async {
    final db = memoryDb();
    await t.runAsync(() async {
      await db.saveTxn(makeTxn(amount: 123456));
      await db.setSetting('displayName', 'Joshua');
      await db.setSetting('onboardingStep', 'currency');
      await db.setSetting('currency', 'PHP');
    });
    await pumpWithDb(t, db, const AppGate());
    await t.tap(find.byKey(const Key('currency_JPY')));
    await t.pump();
    await t.tap(find.byKey(const Key('onboarding_primary')));
    await go(t);
    final txns = await t.runAsync(() => db.watchTxns().first);
    expect(txns!.single.amountCentavos, 1235);
  });
}
