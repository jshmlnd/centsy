import 'package:expense_tracker/data/providers.dart';
import 'package:expense_tracker/platform/notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../fakes.dart';
import '../helpers.dart';

export '../fakes.dart';
export '../helpers.dart';

/// Pumps [child] inside a MaterialApp with [db] injected. Disposes the tree at the end
/// so Drift's stream timers settle before the test finishes.
Future<void> pumpWithDb(
  WidgetTester tester,
  AppDatabase db,
  Widget child, {
  FakeNotifier? notify,
  DateTime Function()? clock,
}) async {
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    await db.close();
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        dbProvider.overrideWithValue(db),
        alertNotifierProvider.overrideWithValue(notify ?? FakeNotifier()),
        if (clock != null) clockProvider.overrideWithValue(clock),
      ],
      child: MaterialApp(home: child),
    ),
  );
  await settle(tester);
}

/// Lets Drift's async queries complete (they run outside fake async).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
}
