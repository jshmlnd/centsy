# Onboarding, Wallet and Spotlight Tour Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A first-time person goes Welcome → Name → Currency → Wallet → Alerts, lands on Home and gets a spotlight tour; Continue offline works end to end, Google/Apple show disabled.

**Architecture:** An `AppGate` in `app.dart` shows `OnboardingFlow` until the `onboarded` setting is `yes`, then `Shell`. The flow is one stateful widget that switches step widgets with the existing `ShiftSwitcher`, saving each answer to the Drift settings table as it goes (so it resumes). Wallet brands are static data plus a `WalletMark` roundel. The tour is an overlay inside `Shell` that reads `GlobalKey`s the real Home/Shell widgets carry.

**Tech Stack:** Flutter 3.50 (`package:material_ui/material_ui.dart`), Riverpod 3.5, Drift settings table (`getSetting` / `watchSetting` / `setSetting`, `settingProvider(key)`), flutter_test.

**Spec:** [docs/superpowers/specs/2026-12-12-onboarding-design.md](../specs/2026-12-12-onboarding-design.md) — this plan is its "Build order" item 1. Read both.

**Environment:** run `source .superpowers/sdd/2026-12-12-plan-1-offline-app/env.sh` before `flutter`; Android builds and adb need the sandbox disabled. Tests: `flutter test <path>`.

## Global Constraints

- Settings keys (exact strings): `onboarded` (`yes`), `onboardingStep` (`welcome|name|currency|wallet|alerts`), `tourDone` (`yes`/`no`), `currency` (`PHP|USD|EUR|GBP|JPY|TWD`), `walletKind` (`cash|digital|card`), `walletBrand` (brand id, `other`, or empty), `walletName`, `displayName`, `notificationsAsked` (`yes`).
- No schema change. Every amount still shows ₱ in this plan (currency is stored only).
- No real brand logos; brands are a 1–2 letter monogram roundel. GoTyme's monogram is `Go`.
- Name: trimmed, 1–30 characters. "Other" wallet name: trimmed, 1–24 characters.
- Salapi look only: tokens from `lib/theme.dart` (`kPaper`, `kInk`, `kInkSoft`, `kRule`, `figures()`, `kMotion`, `kMotionCurve`). All motion honours `motionOff(context)` from `lib/ui/widgets/motion.dart`.
- English copy, sentence case. Never use the reference app's name; "Salapi" is a codename and never appears in the UI.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Do not push.

## Review Focus

1. **Text scale 2.0 on a 360×640 screen**: every onboarding step scrolls instead of overflowing; the primary button stays reachable. Test in Task 3 (wallet step, the longest).
2. **Double-tap on Continue**: lands exactly one step forward. Test in Task 2.
3. **Whitespace-only names** (`"   "`) for the person or an "Other" wallet: Continue stays disabled. Tests in Tasks 2 and 3.
4. **Killed mid-onboarding**: reopening resumes at the saved step with earlier answers still selected when going Back. Tests in Tasks 2 and 3.
5. **Tour target missing or off-screen** (no budget set → empty rule; large text pushes the rule down): missing stops are skipped, present ones are scrolled into view. Test in Task 4.

---

### Task 1: Currency choice and wallet brands data

**Files:**
- Create: `lib/domain/currency.dart`, `lib/domain/wallet_brands.dart`, `lib/ui/widgets/wallet_mark.dart`
- Test: `test/domain/currency_test.dart`, `test/domain/wallet_brands_test.dart`, `test/ui/wallet_mark_test.dart`

**Interfaces:**
- Produces:
  - `enum Currency { php, usd, eur, gbp, jpy, twd }` with getters `String code` (`'PHP'`…), `String symbol` (`₱ $ € £ ¥ NT$`), `String label` (`Philippine peso, US dollar, Euro, British pound, Japanese yen, New Taiwan dollar`); `static Currency fromCode(String? code)` (unknown/null → `php`).
  - `Currency defaultCurrencyFor(String? countryCode)`: `US→usd`, `GB→gbp`, `JP→jpy`, `TW→twd`, eurozone (`AT BE CY DE EE ES FI FR GR HR IE IT LT LU LV MT NL PT SI SK`) `→eur`, anything else `→php`.
  - `enum WalletKind { cash, digital, card }` with `static WalletKind fromName(String? s)` (unknown → `cash`).
  - `class WalletBrand { final String id, name, monogram; final Color color; }` (const constructor).
  - `List<WalletBrand> brandsFor(Currency c, WalletKind k)` (cash → `[]`), `WalletBrand? brandById(String? id)` (searches all lists).
  - `WalletMark({required WalletKind kind, WalletBrand? brand, double size = 28})`: a circle with a 1.4px ring and the monogram in `figures()` weight 700, both in `brand.color`, on `brand.color` at 10% alpha. No brand: the kind icon (`Icons.payments_outlined` cash, `Icons.smartphone` digital, `Icons.credit_card` card) in `kInk`.

- [ ] **Step 1: Write the failing tests**

```dart
// test/domain/currency_test.dart
test('region picks the default currency', () {
  expect(defaultCurrencyFor('US'), Currency.usd);
  expect(defaultCurrencyFor('DE'), Currency.eur);
  expect(defaultCurrencyFor('JP'), Currency.jpy);
  expect(defaultCurrencyFor('TW'), Currency.twd);
  expect(defaultCurrencyFor('GB'), Currency.gbp);
  expect(defaultCurrencyFor('PH'), Currency.php);
  expect(defaultCurrencyFor(null), Currency.php);
  expect(defaultCurrencyFor('BR'), Currency.php);
});
test('codes round-trip', () {
  for (final c in Currency.values) {
    expect(Currency.fromCode(c.code), c);
  }
  expect(Currency.fromCode('XYZ'), Currency.php);
  expect(Currency.twd.symbol, 'NT\$');
});

// test/domain/wallet_brands_test.dart
test('every currency and kind has at least 6 brands', () {
  for (final c in Currency.values) {
    for (final k in [WalletKind.digital, WalletKind.card]) {
      expect(brandsFor(c, k).length, greaterThanOrEqualTo(6), reason: '$c $k');
    }
    expect(brandsFor(c, WalletKind.cash), isEmpty);
  }
});
test('ids are unique per list and monograms are 1-2 characters', () {
  for (final c in Currency.values) {
    for (final k in [WalletKind.digital, WalletKind.card]) {
      final list = brandsFor(c, k);
      expect(list.map((b) => b.id).toSet().length, list.length);
      for (final b in list) {
        expect(b.monogram.length, inInclusiveRange(1, 2), reason: b.name);
        expect(b.id, isNot('other'));
      }
    }
  }
});
test('GoTyme reads Go, GCash reads G', () {
  expect(brandById('gotyme')!.monogram, 'Go');
  expect(brandById('gcash')!.monogram, 'G');
});
test('brand colours read on paper (contrast >= 4.5)', () {
  double lum(Color c) => c.computeLuminance();
  for (final c in Currency.values) {
    for (final k in [WalletKind.digital, WalletKind.card]) {
      for (final b in brandsFor(c, k)) {
        final ratio = (lum(kPaper) + 0.05) / (lum(b.color) + 0.05);
        expect(ratio, greaterThanOrEqualTo(4.5), reason: b.name);
      }
    }
  }
});

// test/ui/wallet_mark_test.dart
testWidgets('brand shows its monogram, no brand shows the kind icon', (t) async {
  await t.pumpWidget(MaterialApp(home: WalletMark(kind: WalletKind.digital, brand: brandById('gotyme'))));
  expect(find.text('Go'), findsOneWidget);
  await t.pumpWidget(const MaterialApp(home: WalletMark(kind: WalletKind.card)));
  expect(find.byIcon(Icons.credit_card), findsOneWidget);
});
```

- [ ] **Step 2: Run them to verify they fail**

Run: `flutter test test/domain/currency_test.dart test/domain/wallet_brands_test.dart test/ui/wallet_mark_test.dart`
Expected: FAIL, compile errors (`Currency`, `brandsFor`, `WalletMark` not defined).

- [ ] **Step 3: Implement the three files**

Brand lists are the spec's table ("Wallet" section), in that order, ids lowercase with spaces and punctuation removed (`security-bank` style hyphens for multi-word: `bank-of-america`, `chase-uk`, `santander-uk`). Where a name appears in two currencies (PayPal, Revolut, LINE Pay, Wise), give the second a currency suffix id (`paypal-eur`, `line-pay-twd`) so `brandById` stays unambiguous. Colours: close to each brand's own, darkened until the contrast test passes. Monograms: the brand's initial, or two letters where an initial alone is ambiguous or the brand is known by them (`Go` GoTyme, `BD` BDO, `BP` BPI, `UB` UnionBank, `LB` Landbank, `PN` PNB, `RC` RCBC).

- [ ] **Step 4: Run them to verify they pass**

Run: same command. Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add lib/domain/currency.dart lib/domain/wallet_brands.dart lib/ui/widgets/wallet_mark.dart test/domain/currency_test.dart test/domain/wallet_brands_test.dart test/ui/wallet_mark_test.dart
git commit -m "feat: currencies, wallet brand lists and monogram marks"
```

---

### Task 2: Onboarding gate, Welcome, Name and Currency steps

**Files:**
- Create: `lib/ui/onboarding/onboarding_flow.dart`, `lib/ui/onboarding/step_scaffold.dart`, `lib/ui/onboarding/welcome_step.dart`, `lib/ui/onboarding/name_step.dart`, `lib/ui/onboarding/currency_step.dart`
- Modify: `lib/app.dart` (home becomes `AppGate`), `test/smoke_test.dart` (seed `onboarded=yes`, `tourDone=yes` before pumping)
- Test: `test/ui/onboarding_test.dart`

**Interfaces:**
- Consumes: `Currency`, `defaultCurrencyFor` (Task 1); `ShiftSwitcher(direction:, child:)` from `lib/ui/widgets/motion.dart`.
- Produces:
  - `class AppGate extends ConsumerWidget` (in `app.dart`): watches `settingProvider('onboarded')`; loading → empty `Scaffold` on `kPaper`; `'yes'` → `Shell()`; else `OnboardingFlow()`.
  - `enum OnboardingStep { welcome, name, currency, wallet, alerts }`.
  - `class OnboardingFlow extends ConsumerStatefulWidget` with `State` methods `Future<void> next()` and `void back()`. On start it reads `onboardingStep` (resume) and, for an **existing install** (no `onboardingStep` saved and either a transaction exists or `displayName` is set), saves `currency=PHP` if unset. Every `next()` saves `onboardingStep` to the new step before switching. A `_busy` flag makes `next()` a no-op while one is running. Finishing (from `alerts`) sets `onboarded=yes`. The flow wraps every step in `KeyedSubtree(key: Key('step_<name>'))` (e.g. `step_wallet`), which tests rely on. Task 3 adds the wallet and alerts step widgets; until then those two render a placeholder `Text`.
  - `StepScaffold({required int? index, required String title, String? subtitle, required Widget body, required String primaryLabel, required VoidCallback? onPrimary, VoidCallback? onBack, Widget? secondary})`: `index` 1–4 draws a thin progress rule (4 segments, filled up to `index`, `kInk` on `kRule`) above a Back `IconButton` (tooltip `Back`) when `onBack` is set; title in `figures(30)`; body in a `SingleChildScrollView`; primary `FilledButton` (key `onboarding_primary`) and optional `secondary` pinned to the bottom inside `SafeArea`.
  - Step widgets take `onNext`/`onBack` callbacks and read/write their own setting.

Copy (exact):
- Welcome: title `Know where your money went.`, subtitle `Log spending by hand or scan a receipt. Your data stays on this phone unless you sign in.`; buttons `Continue with Google`, `Continue with Apple` (both `OutlinedButton`, `onPressed: null`), a line `Sign-in and cloud backup are coming soon.`, primary `Continue offline`.
- Name: title `What should we call you?`, field label `Your name` (key `name_field`, `maxLength: 30`), initial value from `displayName`, primary `Continue`.
- Currency: title `Choose your main currency`, subtitle `Every amount and budget uses it.`, six selectable rows (key `currency_<CODE>`) showing symbol, code and label; initial selection is the saved `currency`, else `defaultCurrencyFor(PlatformDispatcher.instance.locale.countryCode)`; primary `Continue` saves `currency`.

- [ ] **Step 1: Write the failing tests** (`test/ui/onboarding_test.dart`; pump `const AppGate()` with `pumpWithDb`)

```dart
testWidgets('fresh install opens on Welcome; offline goes to Name', (t) async {
  final db = memoryDb();
  await pumpWithDb(t, db, const AppGate());
  expect(find.text('Know where your money went.'), findsOneWidget);
  final google = t.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Continue with Google'));
  expect(google.onPressed, isNull);
  await t.tap(find.text('Continue offline'));
  await settle(t); await t.pumpAndSettle();
  expect(find.text('What should we call you?'), findsOneWidget);
  expect(await t.runAsync(() => db.getSetting('onboardingStep')), 'name');
});

testWidgets('blank name keeps Continue disabled; a name saves and moves on', (t) async {
  final db = memoryDb();
  await t.runAsync(() => db.setSetting('onboardingStep', 'name'));
  await pumpWithDb(t, db, const AppGate());
  await t.enterText(find.byKey(const Key('name_field')), '   ');
  await t.pump();
  expect(t.widget<FilledButton>(find.byKey(const Key('onboarding_primary'))).onPressed, isNull);
  await t.enterText(find.byKey(const Key('name_field')), '  Ana  ');
  await t.pump();
  await t.tap(find.byKey(const Key('onboarding_primary')));
  await settle(t); await t.pumpAndSettle();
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
  await t.tap(find.byKey(const Key('onboarding_primary')), warnIfMissed: false);
  await settle(t); await t.pumpAndSettle();
  expect(await t.runAsync(() => db.getSetting('onboardingStep')), 'currency');
});

testWidgets('currency saves the chosen code; Back returns to Name', (t) async {
  final db = memoryDb();
  await t.runAsync(() => db.setSetting('onboardingStep', 'currency'));
  await pumpWithDb(t, db, const AppGate());
  await t.tap(find.byKey(const Key('currency_JPY')));
  await t.pump();
  await t.tap(find.byKey(const Key('onboarding_primary')));
  await settle(t); await t.pumpAndSettle();
  expect(await t.runAsync(() => db.getSetting('currency')), 'JPY');
  expect(find.byKey(const Key('step_wallet')), findsOneWidget);
  await t.tap(find.byTooltip('Back'));
  await t.pumpAndSettle();
  expect(find.text('Choose your main currency'), findsOneWidget);
});

testWidgets('existing install: name prefilled, currency set to PHP', (t) async {
  final db = memoryDb();
  await t.runAsync(() async {
    await db.saveTxn(makeTxn(amount: 1903));
    await db.setSetting('displayName', 'Joshua');
  });
  await pumpWithDb(t, db, const AppGate());
  expect(await t.runAsync(() => db.getSetting('currency')), 'PHP');
  await t.tap(find.text('Continue offline'));
  await settle(t); await t.pumpAndSettle();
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
```

- [ ] **Step 2: Run to verify they fail**

Run: `flutter test test/ui/onboarding_test.dart`
Expected: FAIL, `AppGate` not defined.

- [ ] **Step 3: Implement the gate, `StepScaffold`, the flow and the three steps** per the Interfaces and copy above. The flow passes `direction: 1` to `ShiftSwitcher` on `next()` and `-1` on `back()`, keyed `ValueKey(step)`. Back on `name` returns to `welcome`.

- [ ] **Step 4: Update `test/smoke_test.dart`** to seed `onboarded=yes` and `tourDone=yes` (inside `tester.runAsync`) before pumping `ExpenseApp`, keeping its `find.text('Cash')` expectation.

- [ ] **Step 5: Run the suite**

Run: `flutter analyze && flutter test`
Expected: `No issues found!` and all tests pass.

- [ ] **Step 6: Commit**

```bash
git add lib/app.dart lib/ui/onboarding test/ui/onboarding_test.dart test/smoke_test.dart
git commit -m "feat: onboarding gate with welcome, name and currency steps"
```

---

### Task 3: Wallet and Alerts steps

**Files:**
- Create: `lib/ui/onboarding/wallet_picker.dart`, `lib/ui/onboarding/alerts_step.dart`
- Modify: `lib/ui/onboarding/onboarding_flow.dart` (replace the two placeholders)
- Test: `test/ui/onboarding_wallet_test.dart`

**Interfaces:**
- Consumes: `WalletKind`, `WalletBrand`, `brandsFor`, `brandById`, `Currency.fromCode`, `WalletMark` (Task 1); `StepScaffold`, `OnboardingFlow.next/back` (Task 2); `alertNotifierProvider` and `AlertNotifier.requestPermission()` (`lib/platform/notifications.dart`).
- Produces:
  - `WalletPicker({required VoidCallback onDone, VoidCallback? onBack, int? index, String primaryLabel = 'Continue'})`: a `StepScaffold` titled `Set up your first wallet`, subtitle `Just a name and a mark. It doesn't connect to anything.` Three kind tiles (keys `kind_cash`, `kind_digital`, `kind_card`; labels `Cash`, `Digital bank or wallet`, `Bank card`). For digital/card, below the tiles: the brand rows for the saved `currency` (key `brand_<id>`, `WalletMark` + name), then `Other` (key `brand_other`) which reveals a field (key `other_field`, label `Wallet name`, `maxLength: 24`). Primary enabled when cash, a brand, or Other with a non-blank name. On primary it saves `walletKind`, `walletBrand` (`''` for cash, `other`, or the id) and `walletName` (`Cash`, the brand name, or the trimmed typed name), then calls `onDone`. Initial state comes from the saved settings (so Back/resume keeps the choice; Other restores `walletName` into the field). Task 5 reuses this from Profile with `index: null`, `primaryLabel: 'Save'`.
  - `AlertsStep({required VoidCallback onDone, required VoidCallback onBack})`: title `Get a heads-up before you overspend`, two lines `At 80% of a budget, a gentle warning.` and `At 100%, a note that you're over.`, primary `Allow notifications` → `requestPermission()`, secondary `TextButton` `Not now`; both set `notificationsAsked=yes` then `onDone`.
  - In the flow, finishing `alerts` sets `onboarded=yes` (the gate then shows `Shell`).

- [ ] **Step 1: Write the failing tests**

```dart
testWidgets('cash saves Cash', (t) async {
  final db = memoryDb();
  await t.runAsync(() => db.setSetting('onboardingStep', 'wallet'));
  await pumpWithDb(t, db, const AppGate());
  await t.tap(find.byKey(const Key('kind_cash')));
  await t.pump();
  await t.tap(find.byKey(const Key('onboarding_primary')));
  await settle(t); await t.pumpAndSettle();
  expect(await t.runAsync(() => db.getSetting('walletName')), 'Cash');
  expect(await t.runAsync(() => db.getSetting('walletKind')), 'cash');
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
  expect(find.text('Go'), findsOneWidget);
  await t.tap(find.byKey(const Key('brand_gotyme')));
  await t.pump();
  await t.tap(find.byKey(const Key('onboarding_primary')));
  await settle(t); await t.pumpAndSettle();
  expect(await t.runAsync(() => db.getSetting('walletName')), 'GoTyme');
  expect(await t.runAsync(() => db.getSetting('walletBrand')), 'gotyme');
});

testWidgets('Other needs a non-blank name and is restored on resume', (t) async {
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
  expect(t.widget<FilledButton>(find.byKey(const Key('onboarding_primary'))).onPressed, isNull);
  await t.enterText(find.byKey(const Key('other_field')), 'Chase debit');
  await t.pump();
  await t.tap(find.byKey(const Key('onboarding_primary')));
  await settle(t); await t.pumpAndSettle();
  await t.tap(find.byTooltip('Back'));
  await t.pumpAndSettle();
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
  await settle(t); await t.pumpAndSettle();
  expect(notify.permissionRequests, 1);
  expect(await t.runAsync(() => db.getSetting('notificationsAsked')), 'yes');
  expect(await t.runAsync(() => db.getSetting('onboarded')), 'yes');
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
  await settle(t); await t.pumpAndSettle();
  expect(notify.permissionRequests, 0);
  expect(await t.runAsync(() => db.getSetting('notificationsAsked')), 'yes');
});

testWidgets('wallet step fits at 2x text on a small phone', (t) async {
  t.view.physicalSize = const Size(360, 640);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final db = memoryDb();
  await t.runAsync(() => db.setSetting('onboardingStep', 'wallet'));
  await pumpWithDb(t, db, MediaQuery(
    data: const MediaQueryData(size: Size(360, 640), textScaler: TextScaler.linear(2)),
    child: const AppGate(),
  ));
  await t.tap(find.byKey(const Key('kind_digital')));
  await t.pumpAndSettle();
  expect(t.takeException(), isNull);
  expect(find.byKey(const Key('onboarding_primary')).hitTestable(), findsOneWidget);
});
```

- [ ] **Step 2: Run to verify they fail**

Run: `flutter test test/ui/onboarding_wallet_test.dart`
Expected: FAIL (no `kind_cash` key; placeholders still render).

- [ ] **Step 3: Implement `WalletPicker` and `AlertsStep`, wire them into the flow** at progress indices 3 and 4 (name 1, currency 2).

- [ ] **Step 4: Run the suite**

Run: `flutter analyze && flutter test`
Expected: clean, all pass.

- [ ] **Step 5: Commit**

```bash
git add lib/ui/onboarding test/ui/onboarding_wallet_test.dart
git commit -m "feat: wallet and notification steps finish onboarding"
```

---

### Task 4: Spotlight tour on Home

**Files:**
- Create: `lib/ui/tour/tour_targets.dart`, `lib/ui/tour/spotlight_tour.dart`
- Modify: `lib/ui/home/home_screen.dart` (wrap the note, scan button, Deposit/Withdraw row and the `BudgetBar` itself (inside its `Padding`, so no budget measures 0×0) in `KeyedSubtree`s), `lib/ui/shell.dart` (key the Insights destination icon; stack the tour over the scaffold body + nav bar)
- Test: `test/ui/tour_test.dart`

**Interfaces:**
- Produces:
  - `class TourTargets { final card = GlobalKey(); final scan = GlobalKey(); final money = GlobalKey(); final budget = GlobalKey(); final insights = GlobalKey(); }` and `final tourTargetsProvider = Provider<TourTargets>((ref) => TourTargets());`
  - `class TourStop { const TourStop(this.target, this.text); final GlobalKey target; final String text; }`
  - `List<TourStop> homeTourStops(TourTargets t)` returning, in order:
    1. card — `What's left to spend this month.`
    2. scan — `Scan a receipt to add it in seconds.`
    3. money — `Log money coming in or going out.`
    4. budget — `This rule fills as you spend. It turns gold at 80% and red when you're over.`
    5. insights — `See where your money went.`
  - `SpotlightTour({required List<TourStop> stops, required VoidCallback onFinish})`: on each stop, if the target has no context or its size is under 1×1, it moves on; otherwise it calls `Scrollable.ensureVisible(ctx)` and measures the target's global rect. Paints `kInk` at 70% alpha over everything with a rounded hole (rect inflated by 8, radius 12); a paper card (max width 320) holds the line, `Step n of m`, `Skip` (`TextButton`) and `Next` / `Done` on the last (`FilledButton`, key `tour_next`). The card sits below the hole, or above when the hole is in the lower half. The hole tweens between stops over `kMotion` (zero when `motionOff`). The card is a `Semantics(liveRegion: true, label: 'Step n of m. <text>')`. Skip and Done call `onFinish`. Taps on the dim area do nothing.
  - In `Shell`: when `settingProvider('tourDone')` is not `'yes'` and `_tab == 0`, the tour overlays the screen (above the nav bar, so wrap the `Scaffold` in a `Stack`); `onFinish` sets `tourDone=yes`.

- [ ] **Step 1: Write the failing tests** (pump `const Shell()` with `pumpWithDb`)

```dart
testWidgets('tour walks the stops and Done marks it seen', (t) async {
  final db = memoryDb();
  await t.runAsync(() => db.setBudget(month: 'default', amountCentavos: 1000000));
  await pumpWithDb(t, db, const Shell());
  await t.pumpAndSettle();
  expect(find.text("What's left to spend this month."), findsOneWidget);
  expect(find.text('Step 1 of 5'), findsOneWidget);
  for (var i = 0; i < 4; i++) {
    await t.tap(find.byKey(const Key('tour_next')));
    await t.pumpAndSettle();
  }
  expect(find.text('See where your money went.'), findsOneWidget);
  expect(find.text('Done'), findsOneWidget);
  await t.tap(find.byKey(const Key('tour_next')));
  await settle(t); await t.pumpAndSettle();
  expect(await t.runAsync(() => db.getSetting('tourDone')), 'yes');
  expect(find.text('See where your money went.'), findsNothing);
});

testWidgets('no budget: the rule stop is skipped', (t) async {
  final db = memoryDb();
  await pumpWithDb(t, db, const Shell());
  await t.pumpAndSettle();
  for (var i = 0; i < 2; i++) {
    await t.tap(find.byKey(const Key('tour_next')));
    await t.pumpAndSettle();
  }
  expect(find.text('Log money coming in or going out.'), findsOneWidget);
  await t.tap(find.byKey(const Key('tour_next')));
  await t.pumpAndSettle();
  expect(find.text('See where your money went.'), findsOneWidget);
  expect(find.text('Step 4 of 4'), findsOneWidget);
});

testWidgets('Skip ends the tour', (t) async {
  final db = memoryDb();
  await pumpWithDb(t, db, const Shell());
  await t.pumpAndSettle();
  await t.tap(find.text('Skip'));
  await settle(t); await t.pumpAndSettle();
  expect(await t.runAsync(() => db.getSetting('tourDone')), 'yes');
});

testWidgets('at 2x text the budget stop is scrolled on screen', (t) async {
  t.view.physicalSize = const Size(360, 640);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final db = memoryDb();
  await t.runAsync(() => db.setBudget(month: 'default', amountCentavos: 1000000));
  await pumpWithDb(t, db, const MediaQuery(
    data: MediaQueryData(size: Size(360, 640), textScaler: TextScaler.linear(2)),
    child: Shell(),
  ));
  await t.pumpAndSettle();
  for (var i = 0; i < 3; i++) {
    await t.tap(find.byKey(const Key('tour_next')));
    await t.pumpAndSettle();
  }
  final rect = t.getRect(find.byType(BudgetBar));
  expect(rect.top, greaterThanOrEqualTo(0));
  expect(rect.bottom, lessThanOrEqualTo(640));
});
```

"Step n of m" counts only the stops whose targets are present, so with no budget it reads `of 4`: compute the present stops once when the tour starts.

- [ ] **Step 2: Run to verify they fail**

Run: `flutter test test/ui/tour_test.dart`
Expected: FAIL, no tour text found.

- [ ] **Step 3: Implement the targets, the overlay and the Home/Shell wiring.** Home reads keys with `ref.watch(tourTargetsProvider)`; the Insights key wraps the destination's `icon` and `selectedIcon` (`KeyedSubtree`), so remove `const` from that destinations list.

- [ ] **Step 4: Run the suite**

Run: `flutter analyze && flutter test`
Expected: clean, all pass (the smoke test seeds `tourDone=yes`).

- [ ] **Step 5: Commit**

```bash
git add lib/ui/tour lib/ui/home/home_screen.dart lib/ui/shell.dart test/ui/tour_test.dart
git commit -m "feat: spotlight tour of Home on first visit"
```

---

### Task 5: Wallet mark on the Home card, Profile entries, emulator check

**Files:**
- Modify: `lib/ui/home/home_screen.dart` (`_BalanceNote` gets a `WalletMark` before the wallet name label), `lib/ui/profile/profile_screen.dart`, `lib/ui/shell.dart` (pass `onReplayTour`)
- Test: `test/ui/home_test.dart`, `test/ui/profile_test.dart`

**Interfaces:**
- Consumes: `WalletMark`, `WalletKind.fromName`, `brandById` (Task 1); `WalletPicker` (Task 3).
- Produces: `ProfileScreen({super.key, this.onReplayTour})` with `final VoidCallback? onReplayTour`. Profile changes: `Display name` tile becomes `Your name` (same key `display_name`); new tile `Wallet` (key `wallet`, leading `WalletMark` size 24, subtitle `walletName ?? 'Cash'`) pushes a route with `WalletPicker(index: null, primaryLabel: 'Save', onDone: pop)`; new tile `Replay tour` (key `replay_tour`) sets `tourDone=no` then calls `onReplayTour`. Shell passes `onReplayTour: () => _go(0)`.

- [ ] **Step 1: Write the failing tests**

```dart
// test/ui/home_test.dart
testWidgets('card shows the wallet mark', (tester) async {
  final db = memoryDb();
  await tester.runAsync(() async {
    await db.setSetting('walletKind', 'digital');
    await db.setSetting('walletBrand', 'gotyme');
    await db.setSetting('walletName', 'GoTyme');
  });
  await pumpWithDb(tester, db, const HomeScreen());
  expect(find.text('GoTyme'), findsOneWidget);
  expect(find.text('Go'), findsOneWidget);
});

// test/ui/profile_test.dart
testWidgets('wallet tile changes the wallet', (tester) async {
  final db = memoryDb();
  await pumpWithDb(tester, db, const ProfileScreen());
  await tester.tap(find.byKey(const Key('wallet')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('kind_digital')));
  await tester.pump();
  await tester.tap(find.byKey(const Key('brand_gcash')));
  await tester.pump();
  await tester.tap(find.text('Save'));
  await settle(tester); await tester.pumpAndSettle();
  expect(await tester.runAsync(() => db.getSetting('walletName')), 'GCash');
  expect(find.text('GCash'), findsOneWidget);
});

testWidgets('replay tour clears tourDone and calls back', (tester) async {
  final db = memoryDb();
  var replayed = false;
  await tester.runAsync(() => db.setSetting('tourDone', 'yes'));
  await pumpWithDb(tester, db, ProfileScreen(onReplayTour: () => replayed = true));
  await tester.tap(find.byKey(const Key('replay_tour')));
  await settle(tester);
  expect(await tester.runAsync(() => db.getSetting('tourDone')), 'no');
  expect(replayed, isTrue);
});
```

- [ ] **Step 2: Run to verify they fail**

Run: `flutter test test/ui/home_test.dart test/ui/profile_test.dart`
Expected: the three new tests FAIL; existing ones pass (update the existing display-name test's label lookups if it finds `Display name` by text).

- [ ] **Step 3: Implement** the mark on the card (size 22, before the wallet label, 8px gap) and the Profile tiles.

- [ ] **Step 4: Run the suite**

Run: `flutter analyze && flutter test`
Expected: clean, all pass.

- [ ] **Step 5: Check on the emulator**

Build and install (`flutter build apk --debug`, `adb install -r`), then `adb shell pm clear com.expensetracker.expense_tracker` for a fresh install and walk: Welcome → Continue offline → name → PHP → Digital → GoTyme → Not now → tour (all five stops, then Done). Screenshot each step; confirm no overflow stripes, the card reads "GoTyme" with the `Go` roundel, and `adb logcat -d | grep -E "flutter.*(Exception|══)"` is empty. Repeat once with Settings → Display → Font size at its largest. **`pm clear` wipes the emulator's data; ask the user before running it.**

- [ ] **Step 6: Commit**

```bash
git add lib/ui/home/home_screen.dart lib/ui/profile/profile_screen.dart lib/ui/shell.dart test/ui/home_test.dart test/ui/profile_test.dart
git commit -m "feat: wallet mark on the card; Profile edits wallet and replays the tour"
```
