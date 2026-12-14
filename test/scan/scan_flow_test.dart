import 'dart:convert';

import 'package:expense_tracker/data/providers.dart';
import 'package:expense_tracker/platform/notifications.dart';
import 'package:expense_tracker/scan/ocr.dart';
import 'package:expense_tracker/scan/photo_picker.dart';
import 'package:expense_tracker/scan/receipt_store.dart';
import 'package:expense_tracker/scan/scan_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:expense_tracker/domain/currency.dart';
import 'package:expense_tracker/ui/widgets/currency_scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/ui_helpers.dart';

class FakeReader implements TextReader {
  FakeReader(this.result);
  final Object result; // List<String> or an exception to throw
  @override
  Future<List<String>> read(String imagePath) async =>
      result is List<String> ? result as List<String> : throw result;
}

class FakePicker implements PhotoPicker {
  FakePicker(this.result);
  final Object? result; // path, null (cancelled) or an exception
  @override
  Future<String?> pick(PhotoSource source) async =>
      result is Exception ? throw result! : result as String?;
}

class FakeStore implements ReceiptStore {
  @override
  Future<String> keep(String sourcePath, String txnId) async =>
      'kept/$txnId.jpg';
}

Future<void> pumpScan(
  WidgetTester tester,
  AppDatabase db, {
  Object reader = const <String>[],
  Object? picked = 'photo.jpg',
  FakeNotifier? notify,
  Currency currency = Currency.php,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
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
        textReaderProvider.overrideWithValue(FakeReader(reader)),
        photoPickerProvider.overrideWithValue(FakePicker(picked)),
        receiptStoreProvider.overrideWithValue(FakeStore()),
      ],
      child: MaterialApp(
        home: CurrencyScope(currency: currency, child: const ScanScreen()),
      ),
    ),
  );
  await settle(tester);
}

/// Runs the reading stage until the result card shows (or ~3s pass).
Future<void> finishReading(WidgetTester tester) async {
  for (
    var i = 0;
    i < 30 && find.byKey(const Key('scan_save')).evaluate().isEmpty;
    i++
  ) {
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle(); // let the card finish sliding in
}

void main() {
  testWidgets('sample scan fills merchant, total and category', (tester) async {
    final db = memoryDb();
    await pumpScan(tester, db);
    await tester.tap(find.text('Try a sample'));
    await finishReading(tester);
    expect(find.text('Jollibee'), findsOneWidget);
    expect(find.text('₱261.00'), findsOneWidget);
    expect(find.text('Food & Dining'), findsOneWidget);
    expect(find.text('4 items'), findsOneWidget);
  });

  testWidgets(
    "OCR returns no lines → empty card with the couldn't-read message",
    (tester) async {
      final db = memoryDb();
      await pumpScan(tester, db, reader: const <String>[]);
      await tester.tap(find.text('Upload receipt'));
      await finishReading(tester);
      expect(
        find.text("We couldn't read this receipt. Fill in the details below."),
        findsOneWidget,
      );
      expect(find.text('Tap to add'), findsWidgets);
    },
  );

  testWidgets('OCR throws → same empty card, no crash', (tester) async {
    final db = memoryDb();
    await pumpScan(tester, db, reader: Exception('ml kit failed'));
    await tester.tap(find.text('Take photo'));
    await finishReading(tester);
    expect(
      find.text("We couldn't read this receipt. Fill in the details below."),
      findsOneWidget,
    );
  });

  testWidgets('picker cancelled stays on the start screen', (tester) async {
    final db = memoryDb();
    await pumpScan(tester, db, picked: null);
    await tester.tap(find.text('Upload receipt'));
    await finishReading(tester);
    expect(find.text('Scan a receipt'), findsOneWidget);
  });

  testWidgets('camera denied shows a message and stays on start', (
    tester,
  ) async {
    final db = memoryDb();
    await pumpScan(
      tester,
      db,
      picked: PlatformException(code: 'camera_access_denied'),
    );
    await tester.tap(find.text('Take photo'));
    await finishReading(tester);
    expect(
      find.text('Camera access is off. You can upload a photo instead.'),
      findsOneWidget,
    );
    expect(find.text('Scan a receipt'), findsOneWidget);
  });

  testWidgets('Save disabled until total and category set', (tester) async {
    final db = memoryDb();
    await pumpScan(tester, db, reader: const <String>[]);
    await tester.tap(find.text('Upload receipt'));
    await finishReading(tester);
    FilledButton save() =>
        tester.widget<FilledButton>(find.byKey(const Key('scan_save')));
    expect(save().onPressed, isNull);

    await tester.tap(find.byKey(const Key('field_total')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('edit_value')), '150');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(save().onPressed, isNull);

    await tester.tap(find.byKey(const Key('field_category')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Groceries'));
    await tester.pumpAndSettle();
    expect(save().onPressed, isNotNull);
  });

  testWidgets(
    "saving shows 'Added to your expenses' and the DB has the txn with itemsJson",
    (tester) async {
      final db = memoryDb();
      await pumpScan(tester, db);
      await tester.tap(find.text('Try a sample'));
      await finishReading(tester);
      await tester.tap(find.byKey(const Key('scan_save')));
      await settle(tester);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Added to your expenses'), findsOneWidget);
      final t = (await tester.runAsync(() => db.watchTxns().first))!.single;
      expect(t.amountCentavos, 26100);
      expect(t.categoryId, 'food');
      expect(t.title, 'Jollibee');
      expect((jsonDecode(t.itemsJson!) as List).length, 4);
      expect(t.receiptPath, isNull, reason: 'the sample has no photo');
    },
  );

  testWidgets('the budget bar on the Added screen is readable on ink', (
    tester,
  ) async {
    final db = memoryDb();
    await db.setBudget(month: 'default', amountCentavos: 2500000);
    await pumpScan(tester, db);
    await tester.tap(find.text('Try a sample'));
    await finishReading(tester);
    await tester.tap(find.byKey(const Key('scan_save')));
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 500));
    for (final text in ['Spent this month', '₱25,000.00']) {
      final color = tester
          .widget<Text>(find.textContaining(text))
          .style!
          .color!;
      expect(color.computeLuminance(), greaterThan(0.3), reason: text);
    }
  });

  testWidgets('a scanned photo is kept with the transaction', (tester) async {
    final db = memoryDb();
    await pumpScan(
      tester,
      db,
      reader: const ['SHELL KATIPUNAN', '12/01/2026', 'TOTAL 1,500.00'],
    );
    await tester.tap(find.text('Upload receipt'));
    await finishReading(tester);
    expect(find.text('Transport'), findsOneWidget);
    await tester.tap(find.byKey(const Key('scan_save')));
    await settle(tester);
    final t = (await tester.runAsync(() => db.watchTxns().first))!.single;
    expect(t.receiptPath, 'kept/${t.id}.jpg');
    expect(t.amountCentavos, 150000);
  });

  testWidgets('a failed save shows a message and lets you try again', (
    tester,
  ) async {
    final db = BrokenSaveDb();
    await pumpScan(tester, db, reader: ['SHELL KATIPUNAN', 'TOTAL 1,500.00']);
    await tester.tap(find.text('Upload receipt'));
    await finishReading(tester);
    await tester.tap(find.byKey(const Key('scan_save')));
    await settle(tester);
    await tester.pump();
    expect(find.text("Couldn't save. Please try again."), findsOneWidget);
    final save = tester.widget<FilledButton>(
      find.byKey(const Key('scan_save')),
    );
    expect(save.onPressed, isNotNull);
  });

  testWidgets('yen users see the script note', (tester) async {
    final db = memoryDb();
    await pumpScan(tester, db, currency: Currency.jpy);
    expect(
      find.text(
        "Receipts in Japanese or Chinese can't be read yet. You can still type amounts in.",
      ),
      findsOneWidget,
    );
  });

  testWidgets('peso users see no script note', (tester) async {
    final db = memoryDb();
    await pumpScan(tester, db);
    expect(find.textContaining("can't be read yet"), findsNothing);
  });

  testWidgets('a scan in yen becomes whole yen', (tester) async {
    final db = memoryDb();
    await pumpScan(tester, db, currency: Currency.jpy);
    await tester.tap(find.text('Try a sample'));
    await finishReading(tester);
    expect(find.text('¥261'), findsOneWidget);
  });
}
