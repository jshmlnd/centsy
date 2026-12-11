import 'package:expense_tracker/ui/insights/insights_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import 'ui_helpers.dart';

void main() {
  final now = DateTime.now();
  final thisMonthDay = DateTime(now.year, now.month, 1, 12);
  final lastMonthDay = DateTime(now.year, now.month - 1, 10);

  testWidgets('shows over warning for Transport', (tester) async {
    final db = memoryDb();
    await tester.runAsync(() async {
      await db.setBudget(
        month: 'default',
        categoryId: 'transport',
        amountCentavos: 300000,
      );
      await db.saveTxn(
        makeTxn(amount: 310000, categoryId: 'transport', at: thisMonthDay),
      );
      await db.saveTxn(
        makeTxn(amount: 5000, categoryId: 'food', at: thisMonthDay),
      );
    });
    await pumpWithDb(tester, db, const InsightsScreen());
    expect(find.text('₱3,150.00'), findsOneWidget, reason: 'total spent');
    expect(find.text('⚠ over'), findsOneWidget);
    expect(find.text('₱3,100.00 of ₱3,000.00'), findsOneWidget);
  });

  testWidgets('hides comparison when previous month empty', (tester) async {
    final db = memoryDb();
    await tester.runAsync(
      () => db.saveTxn(makeTxn(amount: 100, at: thisMonthDay)),
    );
    await pumpWithDb(tester, db, const InsightsScreen());
    expect(find.textContaining('vs '), findsNothing);
  });

  testWidgets('shows comparison with previous month', (tester) async {
    final db = memoryDb();
    await tester.runAsync(() async {
      await db.saveTxn(
        makeTxn(amount: 10000, categoryId: 'food', at: thisMonthDay),
      );
      await db.saveTxn(
        makeTxn(amount: 8400, categoryId: 'transport', at: thisMonthDay),
      );
      await db.saveTxn(
        makeTxn(amount: 10429, categoryId: 'food', at: lastMonthDay),
      );
      await db.saveTxn(
        makeTxn(amount: 6000, categoryId: 'transport', at: lastMonthDay),
      );
    });
    await pumpWithDb(tester, db, const InsightsScreen());
    expect(
      find.text(
        'vs ${DateFormat('MMMM').format(lastMonthDay)}: +12% · biggest jump: Transport',
      ),
      findsOneWidget,
    );
  });

  testWidgets('empty month text', (tester) async {
    final db = memoryDb();
    await pumpWithDb(tester, db, const InsightsScreen());
    expect(
      find.text('Nothing spent in ${DateFormat('MMMM').format(now)} yet.'),
      findsOneWidget,
    );
  });

  testWidgets('previous month button shows last month', (tester) async {
    final db = memoryDb();
    await tester.runAsync(
      () => db.saveTxn(makeTxn(amount: 4200, at: lastMonthDay)),
    );
    await pumpWithDb(tester, db, const InsightsScreen());
    await tester.tap(find.byTooltip('Previous month'));
    await settle(tester);
    expect(
      find.text(DateFormat('MMMM yyyy').format(lastMonthDay)),
      findsOneWidget,
    );
    expect(find.text('₱42.00'), findsWidgets);
  });

  testWidgets('follows the new month at midnight on the 1st', (tester) async {
    var now = DateTime(2026, 11, 30, 23, 59, 58);
    final db = memoryDb();
    await pumpWithDb(tester, db, const InsightsScreen(), clock: () => now);
    expect(find.text('November 2026'), findsOneWidget);
    now = DateTime(2026, 12, 1, 0, 0, 1);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    expect(find.text('December 2026'), findsOneWidget);
  });
}
