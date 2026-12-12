import 'dart:convert';
import 'dart:io';

import 'package:expense_tracker/ui/home/home_screen.dart';
import 'package:expense_tracker/data/providers.dart';
import 'package:expense_tracker/data/update_checker.dart';
import 'package:expense_tracker/ui/profile/profile_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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

  testWidgets('Check for Updates offers a newer APK', (tester) async {
    final db = memoryDb();
    final checker = UpdateChecker(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'tag_name': 'v1.1.0',
            'assets': [
              {
                'name': 'Centsy-1.1.0.apk',
                'browser_download_url':
                    'https://github.com/jshmlnd/centsy/releases/download/'
                    'v1.1.0/Centsy-1.1.0.apk',
              },
            ],
          }),
          200,
        ),
      ),
      currentVersion: () async => '1.0.0',
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      checker.close();
      await db.close();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          updateCheckerProvider.overrideWithValue(checker),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await settle(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pump();
    expect(find.byKey(const Key('check_for_updates')), findsOneWidget);
    await tester.tap(find.byKey(const Key('check_for_updates')));
    await tester.pump();
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Centsy 1.1.0 is available.'), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);
  });

  testWidgets('Update downloads in the app and opens the installer', (
    tester,
  ) async {
    final db = memoryDb();
    final dir = Directory.systemTemp.createTempSync('centsy_update');
    final installed = <String>[];
    final checker = UpdateChecker(
      client: MockClient((request) async {
        if (request.url.path.endsWith('.apk')) {
          return http.Response.bytes([1, 2, 3], 200);
        }
        return http.Response(
          jsonEncode({
            'tag_name': 'v1.1.0',
            'assets': [
              {
                'name': 'Centsy-1.1.0.apk',
                'browser_download_url':
                    'https://github.com/jshmlnd/centsy/releases/download/'
                    'v1.1.0/Centsy-1.1.0.apk',
              },
            ],
          }),
          200,
        );
      }),
      currentVersion: () async => '1.0.0',
      downloadDirectory: () async => dir,
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      checker.close();
      await db.close();
      dir.deleteSync(recursive: true);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dbProvider.overrideWithValue(db),
          updateCheckerProvider.overrideWithValue(checker),
          apkInstallerProvider.overrideWithValue(
            (path) async => installed.add(path),
          ),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await settle(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pump();
    await tester.tap(find.byKey(const Key('check_for_updates')));
    await settle(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update'));
    await settle(tester);
    await settle(tester);
    await tester.pumpAndSettle();

    expect(installed.single, endsWith('.apk'));
    expect(File(installed.single).readAsBytesSync(), [1, 2, 3]);
    expect(find.byType(AlertDialog), findsNothing);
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

  testWidgets('changing currency warns, then rescales', (tester) async {
    final db = memoryDb();
    await tester.runAsync(() => db.saveTxn(makeTxn(amount: 123456)));
    await pumpWithDb(tester, db, const ProfileScreen());
    expect(find.text('PHP · Philippine peso'), findsOneWidget);
    await tester.tap(find.byKey(const Key('currency')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('currency_JPY')));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Amounts will be relabelled, not converted. Cents will be rounded.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Change'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(
      await tester.runAsync<String?>(() => db.getSetting('currency')),
      'JPY',
    );
    final txns = await tester.runAsync(() => db.watchTxns().first);
    expect(txns!.single.amountCentavos, 1235);
    expect(find.text('JPY · Japanese yen'), findsOneWidget);
  });

  testWidgets('Cancel keeps the currency', (tester) async {
    final db = memoryDb();
    await pumpWithDb(tester, db, const ProfileScreen());
    await tester.tap(find.byKey(const Key('currency')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('currency_USD')));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      find.text('Amounts will be relabelled, not converted.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(
      await tester.runAsync<String?>(() => db.getSetting('currency')),
      isNull,
    );
  });
}
