import 'package:expense_tracker/app.dart';
import 'package:expense_tracker/data/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'ui/ui_helpers.dart';

void main() {
  testWidgets('app starts on the Home tab', (tester) async {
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
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);
  });
}
