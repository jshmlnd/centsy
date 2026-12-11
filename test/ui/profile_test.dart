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
}
