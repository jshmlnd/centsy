# Currency Throughout the App Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every amount, entry field, budget, alert and export uses the person's chosen currency (PHP, USD, EUR, GBP, JPY, TWD), and changing currency relabels without converting.

**Architecture:** Amounts stay integers in the currency's minor unit (centavos/cents; whole yen and whole Taiwan dollars). One formatter and one parser in `lib/domain/money.dart` take a `Currency`. Widgets read the currency from a `CurrencyScope` inherited widget that `AppGate` places above `Shell` (fed by the `currency` setting), so a change rebuilds every amount. Non-widget code (alerts, CSV) reads the setting or takes a parameter. One database method, `changeCurrency`, is the only way the setting changes after this plan; it rescales stored amounts when the number of decimals changes.

**Tech Stack:** Flutter 3.50, Riverpod 3.5, Drift, intl `NumberFormat`, flutter_test.

**Spec:** [docs/superpowers/specs/2026-12-12-onboarding-design.md](../specs/2026-12-12-onboarding-design.md), section "Currency" — this plan is "Build order" item 2. Builds on plan 1 (`lib/domain/currency.dart`, the onboarding currency step).

**Environment:** `source .superpowers/sdd/2026-12-12-plan-1-offline-app/env.sh` before `flutter`; Android builds and adb need the sandbox disabled.

## Global Constraints

- Display (exact), negatives keep the true minus and thin space (`'− '`) before the symbol:

  | Code | Example | Decimals |
  |---|---|---|
  | PHP | ₱1,234.56 | 2 |
  | USD | $1,234.56 | 2 |
  | EUR | €1,234.56 | 2 |
  | GBP | £1,234.56 | 2 |
  | JPY | ¥1,235 | 0 |
  | TWD | NT$1,235 | 0 |

- English number style for every currency (`,` thousands, `.` decimals). Symbol always before the number, no space.
- Storage: integer minor units, max `kMaxMinor = 999999999` in every currency. Column names (`amountCentavos`) stay as they are (no schema change).
- Changing currency: confirm first with "Amounts will be relabelled, not converted."; between a 2- and a 0-decimal currency also "Cents will be rounded." Rescale ÷100 (round half up) or ×100, clamped to `kMaxMinor`; bump `updatedAt` on every changed row.
- Category rename runs on every currency change, in both directions, and only when the name is exactly the default (`Load & Internet` ⇄ `Phone & Internet`). This widens the spec's "at onboarding only" so a person who switches later in Profile gets the same wording; a renamed category is still left alone.
- `formatPeso` / `parsePeso` are removed by the end of Task 2; nothing outside `money.dart` mentions `₱` except seed data and the receipt parser.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Do not push. Work on a branch (`onboarding-2`).

## Review Focus

1. **Round trip PHP → JPY → PHP** drops the cents (₱1,234.56 → ¥1,235 → ₱1,235.00), and the warning said so. Test in Task 4.
2. **Pasted amounts with any symbol or the wrong decimals** (`$12.50` in USD, `¥1,235` in JPY, `12.5` in JPY): symbols are stripped; decimals in a 0-decimal currency are rejected. Test in Task 1.
3. **Rescale overflow**: ¥999,999,999 → PHP would be 99,999,999,900 minor; it clamps to `kMaxMinor`. Test in Task 4.
4. **Background budget alert text** uses the chosen currency, not ₱. Test in Task 3.
5. **Existing install picking a new currency at onboarding**: its peso data is rescaled, not relabelled with a 100× error. Test in Task 4.

---

### Task 1: Format and parse money in any currency

**Files:**
- Modify: `lib/domain/currency.dart` (add `int get decimals`: 0 for `jpy`/`twd`, else 2), `lib/domain/money.dart`
- Test: `test/domain/money_test.dart`

**Interfaces:**
- Produces (in `money.dart`):
  - `const int kMaxMinor = 999999999;` (replaces `kMaxCentavos`; keep `kMaxCentavos` as a deprecated alias only until Task 2 ends, then delete).
  - `String formatMoney(int minor, Currency c)`.
  - `int? parseMoney(String input, Currency c)`: strips whitespace, `,` and every symbol/code in `Currency.values` (`₱ $ € £ ¥ NT$ PHP USD …`, case-insensitive); accepts up to `c.decimals` decimal digits (none for 0-decimal); null when invalid, zero, negative or above `kMaxMinor`.
  - `int rescaleMinor(int minor, {required Currency from, required Currency to})`: same decimals → unchanged; 2→0 → `(minor + 50) ~/ 100` for positives (round half up); 0→2 → `minor * 100`; result clamped to `kMaxMinor`.
  - `String moneyError(Currency c)` → `'Enter an amount between ${formatMoney(1, c)} and ${formatMoney(kMaxMinor, c)}'` (one minor unit is ₱0.01 or ¥1) (`₱0.01 … ₱9,999,999.99`, `¥1 … ¥999,999,999`).

- [ ] **Step 1: Write the failing tests** (replace the `formatPeso`/`parsePeso` groups in `money_test.dart`)

```dart
test('formats every currency', () {
  expect(formatMoney(123456, Currency.php), '₱1,234.56');
  expect(formatMoney(123456, Currency.usd), '\$1,234.56');
  expect(formatMoney(123456, Currency.eur), '€1,234.56');
  expect(formatMoney(123456, Currency.gbp), '£1,234.56');
  expect(formatMoney(1235, Currency.jpy), '¥1,235');
  expect(formatMoney(1235, Currency.twd), 'NT\$1,235');
  expect(formatMoney(-1903, Currency.php), '− ₱19.03');
  expect(formatMoney(-19, Currency.jpy), '− ¥19');
  expect(formatMoney(0, Currency.usd), '\$0.00');
});
test('parses per currency', () {
  expect(parseMoney('12.50', Currency.usd), 1250);
  expect(parseMoney('\$12.50', Currency.usd), 1250);
  expect(parseMoney('₱1,234.5', Currency.php), 123450);
  expect(parseMoney('¥1,235', Currency.jpy), 1235);
  expect(parseMoney('NT\$ 90', Currency.twd), 90);
  expect(parseMoney('12.5', Currency.jpy), isNull);
  expect(parseMoney('12.345', Currency.eur), isNull);
  expect(parseMoney('0', Currency.gbp), isNull);
  expect(parseMoney('1000000000', Currency.jpy), isNull);
  expect(parseMoney('999999999', Currency.jpy), 999999999);
});
test('rescales between decimal counts', () {
  expect(rescaleMinor(123456, from: Currency.php, to: Currency.jpy), 1235);
  expect(rescaleMinor(123449, from: Currency.php, to: Currency.jpy), 1234);
  expect(rescaleMinor(1235, from: Currency.jpy, to: Currency.php), 123500);
  expect(rescaleMinor(123456, from: Currency.php, to: Currency.usd), 123456);
  expect(rescaleMinor(999999999, from: Currency.jpy, to: Currency.php), kMaxMinor);
});
test('error text names the range', () {
  expect(moneyError(Currency.php), 'Enter an amount between ₱0.01 and ₱9,999,999.99');
  expect(moneyError(Currency.jpy), 'Enter an amount between ¥1 and ¥999,999,999');
});
```

Keep `formatPeso`/`parsePeso` as thin wrappers over the PHP versions so the rest of the app still compiles until Task 2.

- [ ] **Step 2: Run to verify they fail**

Run: `flutter test test/domain/money_test.dart` — Expected: FAIL, `formatMoney` not defined.

- [ ] **Step 3: Implement** with two cached `NumberFormat`s (`'#,##0.00'` and `'#,##0'`, `'en_US'`), dividing by `pow(10, c.decimals)`.

- [ ] **Step 4: Run to verify they pass**, then `flutter analyze && flutter test`. Expected: clean, all pass.

- [ ] **Step 5: Commit** — `git commit -m "feat: format, parse and rescale money in six currencies"`

---

### Task 2: Show and enter amounts in the chosen currency

**Files:**
- Create: `lib/ui/widgets/currency_scope.dart`
- Modify: `lib/app.dart` (`AppGate` wraps `Shell` in `CurrencyScope`), and every call site: `lib/ui/home/home_screen.dart` (captions, figure, semantics label, microprint `· ₱ ·` → `· <symbol> ·`), `lib/ui/widgets/budget_bar.dart`, `lib/ui/widgets/txn_tile.dart`, `lib/ui/activity/activity_screen.dart`, `lib/ui/insights/insights_screen.dart`, `lib/ui/edit_txn/edit_txn_screen.dart` (prefix, error, parse), `lib/ui/budgets/budgets_screen.dart`, `lib/ui/widgets/text_dialog.dart`, `lib/scan/scan_result_card.dart`, `lib/scan/scan_screen.dart` (items list, typed total), `lib/domain/money.dart` (delete `formatPeso`, `parsePeso`, `kMaxCentavos`)
- Test: `test/ui/currency_display_test.dart`; update tests that call removed helpers

**Interfaces:**
- Consumes: `formatMoney`, `parseMoney`, `moneyError` (Task 1).
- Produces:
  - `final currencyProvider = Provider<Currency>((ref) => Currency.fromCode(ref.watch(settingProvider('currency')).value));` in `lib/data/providers.dart`.
  - `class CurrencyScope extends InheritedWidget { final Currency currency; static Currency of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<CurrencyScope>()?.currency ?? Currency.php; }` — absent scope means PHP, so screens pumped bare in tests keep showing ₱.
  - `extension MoneyContext on BuildContext { Currency get currency => CurrencyScope.of(this); String money(int minor) => formatMoney(minor, currency); }`
  - `String signedAmount(Txn t, Currency c)` in `txn_tile.dart` (adds the parameter).
  - Money entry fields use `prefixText: '${context.currency.symbol} '`, `parseMoney(text, context.currency)`, error `moneyError(context.currency)`, and for 0-decimal currencies `keyboardType: TextInputType.number` (no decimal key).

- [ ] **Step 1: Write the failing tests** (`test/ui/currency_display_test.dart`; a helper pumps the screen inside `CurrencyScope(currency: …)` via `pumpWithDb`)

```dart
testWidgets('Home shows dollars', (t) async {
  final db = memoryDb();
  await t.runAsync(() async {
    await db.saveTxn(makeTxn(amount: 190300));
    await db.setBudget(month: 'default', amountCentavos: 2500000);
  });
  await pumpWithDb(t, db, const CurrencyScope(currency: Currency.usd, child: HomeScreen()));
  expect(find.text('\$23,097.00'), findsOneWidget);
  expect(find.text('left of your \$25,000.00 budget'), findsOneWidget);
  expect(find.text('\$1,903.00 of \$25,000.00'), findsOneWidget);
});
testWidgets('Activity shows yen without cents', (t) async {
  final db = memoryDb();
  await t.runAsync(() => db.saveTxn(makeTxn(amount: 1235, title: 'Ramen')));
  await pumpWithDb(t, db, const CurrencyScope(currency: Currency.jpy, child: ActivityScreen()));
  expect(find.text('− ¥1,235'), findsWidgets);
});
testWidgets('entry rejects decimals in yen and saves whole yen', (t) async {
  final db = memoryDb();
  await pumpWithDb(t, db, const CurrencyScope(currency: Currency.jpy, child: EditTxnScreen(type: TxnType.expense)));
  expect(find.text('¥ '), findsOneWidget);
  await t.enterText(find.byKey(const Key('amount_field')), '12.5');
  await t.pump();
  expect(find.text('Enter an amount between ¥1 and ¥999,999,999'), findsOneWidget);
  await t.enterText(find.byKey(const Key('amount_field')), '1235');
  // fill the title the screen requires, save, then:
  // expect((await db.watchTxns().first).single.amountCentavos, 1235);
});
testWidgets('the app follows the currency setting', (t) async {
  final db = memoryDb();
  await t.runAsync(() async {
    await db.setSetting('onboarded', 'yes');
    await db.setSetting('tourDone', 'yes');
    await db.setSetting('currency', 'GBP');
    await db.setBudget(month: 'default', amountCentavos: 100000);
  });
  await pumpWithDb(t, db, const AppGate());
  expect(find.text('left of your £1,000.00 budget'), findsOneWidget);
});
```

Check `edit_txn_screen.dart` for the amount field's real key and the required fields before writing the third test; complete its save steps the same way `test/ui/edit_txn_test.dart` saves.

- [ ] **Step 2: Run to verify they fail** — `flutter test test/ui/currency_display_test.dart`; Expected: FAIL (`CurrencyScope` not defined).

- [ ] **Step 3: Implement the scope, the provider and the extension; convert every call site listed above; delete `formatPeso`, `parsePeso`, `kMaxCentavos`.** `grep -rn "formatPeso\|parsePeso\|kMaxCentavos\|'₱" lib` must return only `lib/data/seed.dart` and `lib/scan/receipt_parser.dart`. Update tests that used the removed helpers to `formatMoney(x, Currency.php)`.

- [ ] **Step 4: Run** `flutter analyze && flutter test` — Expected: clean, all pass (existing tests still see ₱ because no scope means PHP).

- [ ] **Step 5: Commit** — `git commit -m "feat: amounts show and parse in the chosen currency"`

---

### Task 3: Alerts and CSV in the chosen currency

**Files:**
- Modify: `lib/domain/budget_alerts.dart`, `lib/domain/csv_export.dart`, `lib/ui/profile/profile_screen.dart` (`_export` passes the currency)
- Test: `test/domain/budget_alerts_test.dart`, `test/domain/csv_export_test.dart`

**Interfaces:**
- `checkBudgetAlerts` keeps its signature and reads `Currency.fromCode(await db.getSetting('currency'))` once, formatting every amount with `formatMoney`.
- `String buildCsv(List<Txn> txns, Map<String, TxnCategory> categories, Currency currency)`: header `date,type,category,title,amount,currency,note`; amount is the signed value with `currency.decimals` decimals (`-19.03`, `-1235`); currency column is `currency.code`.

- [ ] **Step 1: Write the failing tests**

```dart
// budget_alerts_test.dart
test('alert text uses the chosen currency', () async {
  final db = memoryDb();
  final notify = FakeNotifier();
  await db.setSetting('currency', 'USD');
  await db.setBudget(month: monthKey(DateTime.now()), amountCentavos: 10000);
  final t = makeTxn(amount: 8500);
  await db.saveTxn(t);
  await checkBudgetAlerts(db, notify, month: monthKey(DateTime.now()), categoryId: t.categoryId, addedCentavos: 8500);
  expect(notify.shown.single.$2, contains('\$85.00 of your \$100.00'));
  expect(notify.shown.single.$2, isNot(contains('₱')));
});

// csv_export_test.dart
test('CSV carries the currency and its decimals', () {
  final csv = buildCsv([makeTxn(amount: 1235, title: 'Ramen')], {}, Currency.jpy);
  final lines = csv.split('\r\n');
  expect(lines[0], 'date,type,category,title,amount,currency,note');
  expect(lines[1], endsWith(',Ramen,-1235,JPY,'));
});
```

Adjust the existing CSV tests to the new header and third argument (`Currency.php`).

- [ ] **Step 2: Run to verify they fail** — `flutter test test/domain/budget_alerts_test.dart test/domain/csv_export_test.dart`; Expected: FAIL.

- [ ] **Step 3: Implement.**

- [ ] **Step 4: Run** `flutter analyze && flutter test` — Expected: clean, all pass.

- [ ] **Step 5: Commit** — `git commit -m "feat: budget alerts and CSV export use the chosen currency"`

---

### Task 4: Changing currency (onboarding and Profile)

**Files:**
- Modify: `lib/data/db.dart` (add `changeCurrency`), `lib/ui/onboarding/currency_step.dart` (save through `changeCurrency`), `lib/ui/profile/profile_screen.dart` (Currency tile)
- Create: `lib/ui/profile/currency_screen.dart`
- Test: `test/data/db_test.dart`, `test/ui/profile_test.dart`, `test/ui/onboarding_test.dart`

**Interfaces:**
- Consumes: `rescaleMinor` (Task 1).
- Produces:
  - `Future<void> changeCurrency(Currency to)` on `AppDatabase`, in one `transaction`: `from = Currency.fromCode(await getSetting('currency'))`; if `from.decimals != to.decimals`, rescale `txns.amountCentavos`, every `amountCentavos` inside `itemsJson` (decode, map, re-encode), and `budgets.amountCentavos` for all rows (including deleted, so sync stays consistent), setting `updatedAt` to now on each changed row. Then the category rename: going to non-PHP renames category id `load` from exactly `Load & Internet` to `Phone & Internet`; going to PHP renames exactly `Phone & Internet` back. Finally `setSetting('currency', to.code)`.
  - `CurrencyScreen`: the six rows from the onboarding step (extract `_CurrencyRow` to a shared `lib/ui/widgets/currency_row.dart`), title `Main currency`, primary `Save`. Saving a different currency shows an `AlertDialog` titled `Change to <label>?` with body `Amounts will be relabelled, not converted.` plus ` Cents will be rounded.` when decimals differ, actions `Cancel` / `Change`; `Change` runs `changeCurrency` and pops.
  - Profile tile `Currency` (key `currency`, leading `Icons.currency_exchange`, subtitle `<code> · <label>`) pushes `CurrencyScreen`.
  - Onboarding currency step's save calls `db.changeCurrency(picked)` instead of `setSetting`.

- [ ] **Step 1: Write the failing tests**

```dart
// db_test.dart
test('changing to yen rescales amounts, items and budgets', () async {
  final db = memoryDb();
  await db.saveTxn(makeTxn(amount: 123456).copyWith(itemsJson: const Value('[{"name":"Tea","amountCentavos":12350}]')));
  await db.setBudget(month: 'default', amountCentavos: 2500050);
  await db.changeCurrency(Currency.jpy);
  final t = (await db.watchTxns().first).single;
  expect(t.amountCentavos, 1235);
  expect(t.itemsJson, contains('"amountCentavos":124'));
  expect(await db.effectiveBudget(monthKey(DateTime.now())), 25001);
  expect(await db.getSetting('currency'), 'JPY');
});
test('round trip to yen and back drops the cents', () async {
  final db = memoryDb();
  await db.saveTxn(makeTxn(amount: 123456));
  await db.changeCurrency(Currency.jpy);
  await db.changeCurrency(Currency.php);
  expect((await db.watchTxns().first).single.amountCentavos, 123500);
});
test('same decimals only relabels', () async {
  final db = memoryDb();
  await db.saveTxn(makeTxn(amount: 123456));
  await db.changeCurrency(Currency.usd);
  expect((await db.watchTxns().first).single.amountCentavos, 123456);
});
test('huge yen clamps when going to pesos', () async {
  final db = memoryDb();
  await db.setSetting('currency', 'JPY');
  await db.saveTxn(makeTxn(amount: 999999999));
  await db.changeCurrency(Currency.php);
  expect((await db.watchTxns().first).single.amountCentavos, kMaxMinor);
});
test('Load & Internet becomes Phone & Internet outside pesos', () async {
  final db = memoryDb();
  await db.changeCurrency(Currency.gbp);
  expect((await db.categoryMap())['load']!.name, 'Phone & Internet');
  await db.changeCurrency(Currency.php);
  expect((await db.categoryMap())['load']!.name, 'Load & Internet');
});

// profile_test.dart
testWidgets('changing currency warns, then relabels', (tester) async {
  final db = memoryDb();
  await tester.runAsync(() => db.saveTxn(makeTxn(amount: 123456)));
  await pumpWithDb(tester, db, const ProfileScreen());
  await tester.tap(find.byKey(const Key('currency')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('currency_JPY')));
  await tester.pump();
  await tester.tap(find.text('Save'));
  await tester.pumpAndSettle();
  expect(find.text('Amounts will be relabelled, not converted. Cents will be rounded.'), findsOneWidget);
  await tester.tap(find.text('Change'));
  await settle(tester);
  await tester.pumpAndSettle();
  expect(await tester.runAsync<String?>(() => db.getSetting('currency')), 'JPY');
});

// onboarding_test.dart
testWidgets('existing install picking yen at onboarding rescales its pesos', (t) async {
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
```

Use the real names of the db's category-map and budget helpers (`grep -n "Future<" lib/data/db.dart`); if `categoryMap()` doesn't exist on the db, read categories the way `categoryMapProvider` does.

- [ ] **Step 2: Run to verify they fail** — `flutter test test/data/db_test.dart test/ui/profile_test.dart test/ui/onboarding_test.dart`; Expected: FAIL (`changeCurrency` not defined).

- [ ] **Step 3: Implement** `changeCurrency`, the shared row, `CurrencyScreen`, the Profile tile and the onboarding save.

- [ ] **Step 4: Run** `flutter analyze && flutter test` — Expected: clean, all pass.

- [ ] **Step 5: Commit** — `git commit -m "feat: change currency from Profile, rescaling when decimals differ"`

---

### Task 5: Scanning outside pesos, docs, emulator check

**Files:**
- Modify: `lib/scan/receipt_parser.dart` (amount prefixes accept `\$ € £ ¥ NT\$ USD EUR GBP JPY TWD` as well as `₱ PHP P`), `lib/scan/scan_screen.dart` (note on the start stage for JPY/TWD; convert parsed totals and item amounts with `rescaleMinor(x, from: Currency.php, to: currency)` so a 0-decimal currency gets whole units), `PRODUCT.md` and `DESIGN.md` (peso-only wording → "Philippines-first; six currencies")
- Test: `test/scan/receipt_parser_test.dart`, `test/scan/scan_flow_test.dart`

**Interfaces:**
- The parser keeps returning amounts with two decimals (centavo-style minor units); the scan screen converts for the chosen currency.
- Note copy (exact), shown under the scan button on the start stage when `context.currency.decimals == 0`: `Receipts in Japanese or Chinese can't be read yet. You can still type amounts in.`

- [ ] **Step 1: Write the failing tests**

```dart
// receipt_parser_test.dart
test('reads dollar and pound totals', () {
  expect(parseReceipt(['STORE', 'TOTAL \$12.50']).totalCentavos, 1250);
  expect(parseReceipt(['SHOP', 'TOTAL £8.99']).totalCentavos, 899);
});

// scan_flow_test.dart — follow the file's existing fake-scanner setup
testWidgets('yen users see the script note', (t) async {
  // pump ScanScreen inside CurrencyScope(currency: Currency.jpy, …)
  expect(find.text("Receipts in Japanese or Chinese can't be read yet. You can still type amounts in."), findsOneWidget);
});
```

Check `parseReceipt`'s real name and result fields in `receipt_parser.dart` before writing the first test.

- [ ] **Step 2: Run to verify they fail** — `flutter test test/scan`; Expected: FAIL.

- [ ] **Step 3: Implement** the parser prefixes, the note and the conversion; update the two docs.

- [ ] **Step 4: Run** `flutter analyze && flutter test` — Expected: clean, all pass.

- [ ] **Step 5: Emulator check.** Build, `adb install -r` (no data wipe). In Profile → Currency pick USD → Change: the Home card, Activity, Insights and a new expense all show `$`. Then switch back to PHP so the person's emulator is left in pesos. `adb logcat -d | grep -E "flutter.*(Exception|══)"` must be empty.

- [ ] **Step 6: Commit** — `git commit -m "feat: scanning and docs for six currencies"`
