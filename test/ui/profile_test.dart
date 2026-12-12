import 'package:expense_tracker/ui/home/home_screen.dart';
import 'package:expense_tracker/ui/profile/profile_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'ui_helpers.dart';

void main() {
  testWidgets('changing display name updates the Home card', (tester) async {
    final db = memoryDb();
    await pumpWithDb(
      tester,
      db,
      const Column(
        children: [
          Expanded(child: HomeScreen()),
          Expanded(child: ProfileScreen()),
        ],
      ),
    );
    expect(find.text('My Wallet'), findsWidgets);
    await tester.tap(find.byKey(const Key('display_name')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('edit_value')), 'Josh');
    await tester.tap(find.text('OK'));
    await settle(tester);
    expect(find.text('Josh'), findsWidgets);
    expect(find.text('My Wallet'), findsNothing);
  });

  testWidgets('budget alerts switch saves off', (tester) async {
    final db = memoryDb();
    await pumpWithDb(tester, db, const ProfileScreen());
    await tester.tap(find.byKey(const Key('budget_alerts')));
    await settle(tester);
    expect(await tester.runAsync(() => db.getSetting('budgetAlerts')), 'off');
  });

  testWidgets('wallet tile changes the wallet', (tester) async {
    final db = memoryDb();
    await pumpWithDb(tester, db, const ProfileScreen());
    await tester.tap(find.byKey(const Key('wallet')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('kind_digital')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('brand_gcash')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('brand_gcash')));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(
      await tester.runAsync<String?>(() => db.getSetting('walletName')),
      'GCash',
    );
    expect(find.text('GCash'), findsOneWidget);
  });

  testWidgets('replay tour clears tourDone and calls back', (tester) async {
    final db = memoryDb();
    var replayed = false;
    await tester.runAsync(() => db.setSetting('tourDone', 'yes'));
    await pumpWithDb(
      tester,
      db,
      ProfileScreen(onReplayTour: () => replayed = true),
    );
    await tester.tap(find.byKey(const Key('replay_tour')));
    await settle(tester);
    expect(
      await tester.runAsync<String?>(() => db.getSetting('tourDone')),
      'no',
    );
    expect(replayed, isTrue);
  });

  testWidgets('double-tapping Save closes only the wallet screen', (
    tester,
  ) async {
    final db = memoryDb();
    await pumpWithDb(tester, db, const ProfileScreen());
    await tester.tap(find.byKey(const Key('wallet')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('kind_cash')));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.tap(find.text('Save'), warnIfMissed: false);
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text('Profile'), findsOneWidget);
  });
}
