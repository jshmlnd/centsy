# Plan 1 — Offline App with Free Scanning: Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A complete, offline, no-account Android build of the expense tracker: manual income/expense entry, free on-device receipt scanning, Activity, Insights, budgets with alerts, categories and CSV export, with the reference app's look.

**Architecture:** One Flutter app. A local SQLite database (Drift) is the single source of truth; screens watch Drift streams through Riverpod providers. Pure Dart modules hold the logic worth testing (money, receipt parsing, insights, budget thresholds). Sync fields (`ownerId`, `updatedAt`, `deleted`) exist from day one so Plan 2 needs no migration.

**Tech Stack:** Flutter (stable), Dart 3, drift + drift_flutter + build_runner, flutter_riverpod, uuid, intl, fl_chart, google_mlkit_text_recognition, image_picker, flutter_local_notifications, share_plus, path_provider.

**Spec:** `docs/superpowers/specs/2026-12-12-expense-tracker-design.md`

**Scope:** This is plan 1 of 3. Plan 2 = sign-in, cloud backup and sync. Plan 3 = Premium (RevenueCat, Cloud Function, Gemini, 80-scan cap, scan packs). Nothing in this plan talks to a network.

## Global Constraints

- Android first; app must build and run on an Android emulator from Windows. `minSdk 24`.
- Currency PHP only, shown as `₱1,234.56`. English only.
- Money is stored as integer centavos (`int`), never `double`.
- No account, no network calls, no data leaves the phone in this plan.
- Receipt photos stay on the device (app documents directory).
- Budget bar: amber at ≥80%, red at >100%. Alerts at 80% and 100%, once per threshold per month, per budget (overall or category).
- Seed expense categories: Food & Dining, Groceries, Transport, Bills & Utilities, Load & Internet, Shopping, Health, Education, Entertainment, Personal Care, Others. Seed income categories: Salary, Freelance, Others.
- Do not use the reference app's name ("Aura") or branding anywhere. App display name placeholder: `Expense Tracker`. AI card label in the scan result: `Receipt` (no AI branding; free scanning is not AI).
- Look: purple gradient (start `#2B1AA8`, end `#6B4BFF`, matching the frames in `docs/reference/`), white rounded cards, large balance number, bottom tab bar Home / Activity / Insights / Profile with a floating `+` button.
- The scan animation shows real stages only; never a fake percentage.

## Review Focus

1. **Receipts where CASH / CHANGE / VATable Sales amounts are larger than the total.** The parser must pick AMOUNT DUE / TOTAL, never cash tendered. → tests in Task 9.
2. **Odd amount input** (`1,234.5`, `.50`, `0`, empty, `12.345`, letters, above ₱9,999,999.99). Expected: valid inputs parse, everything else is rejected with a message, never saved. → tests in Task 1 and Task 5.
3. **Month edges.** A transaction at 23:59 on the last day belongs to that month; months with no transactions or no budget show zero / hide the bar without dividing by zero. → tests in Task 3.
4. **Archiving a category that has transactions.** Transactions keep showing their category name and colour; the category disappears from pickers only. → test in Task 8.
5. **Scanning fails** (camera denied, OCR finds no text, no total found). Expected: the user lands on the result card with empty fields to fill in by hand, never a crash or dead end. → tests in Task 10.

---

### Task 0: Install Flutter and create the project

Flutter is **not installed** on this PC (the Android SDK is, at `%LOCALAPPDATA%\Android\Sdk`, with platforms 35–37 and system images).

**Files:**
- Create: Flutter project in repo root (`pubspec.yaml`, `lib/`, `android/`, `ios/`, `test/`)
- Create: `lib/main.dart`, `lib/app.dart`, `lib/theme.dart`
- Test: `test/smoke_test.dart`

**Interfaces:**
- Produces: `class ExpenseApp extends StatelessWidget` in `lib/app.dart` (MaterialApp with `appTheme` and a placeholder home); `ThemeData appTheme` and `const kGradient` (`LinearGradient` with the two colours above) in `lib/theme.dart`.

- [ ] **Step 1:** Install Flutter stable (e.g. `git clone https://github.com/flutter/flutter.git -b stable C:\src\flutter`), add `C:\src\flutter\bin` to the user PATH, run `flutter doctor --android-licenses` and `flutter doctor`. Expected: Flutter and Android toolchain checks pass (Visual Studio / Chrome warnings are fine).
- [ ] **Step 2:** In the repo root run `flutter create --org com.expensetracker --project-name expense_tracker --platforms android,ios .` Set `minSdk = 24` in `android/app/build.gradle(.kts)`. Set the Android label to `Expense Tracker`.
- [ ] **Step 3:** Add dependencies: `flutter pub add drift drift_flutter flutter_riverpod uuid intl fl_chart google_mlkit_text_recognition image_picker flutter_local_notifications share_plus path_provider` and `flutter pub add dev:drift_dev dev:build_runner`.
- [ ] **Step 4: Write the smoke test** `test/smoke_test.dart`: `testWidgets('app starts', ...)` pumps `ProviderScope(child: ExpenseApp())` and expects `find.byType(MaterialApp)` to find one widget.
- [ ] **Step 5:** Implement `lib/theme.dart` and `lib/app.dart`, wire `lib/main.dart` to `runApp(ProviderScope(child: ExpenseApp()))`. Delete the generated counter test.
- [ ] **Step 6:** Run `flutter test` → PASS. Run `flutter analyze` → no issues. Run `flutter run` on an Android emulator → app opens.
- [ ] **Step 7:** Add a Flutter `.gitignore` (the generated one is fine) and commit: `chore: scaffold Flutter app`.

---

### Task 1: Money

**Files:**
- Create: `lib/domain/money.dart`
- Test: `test/domain/money_test.dart`

**Interfaces:**
- Produces:
  - `String formatPeso(int centavos)` → `'₱1,234.56'`, negatives as `'-₱19.03'`.
  - `int? parsePeso(String input)` → centavos, or `null` when invalid.
  - `const int kMaxCentavos = 999999999` (₱9,999,999.99).
  - `String monthKey(DateTime d)` → `'2026-12'` (local time).

- [ ] **Step 1: Write the failing tests:**
  - `formatPeso(123456) == '₱1,234.56'`, `formatPeso(0) == '₱0.00'`, `formatPeso(-1903) == '-₱19.03'`, `formatPeso(5) == '₱0.05'`.
  - `parsePeso('1,234.5') == 123450`, `parsePeso('.50') == 50`, `parsePeso('₱ 19.03') == 1903`, `parsePeso('20') == 2000`.
  - `parsePeso` returns `null` for `''`, `'abc'`, `'12.345'`, `'-5'`, `'0'`, `'0.00'`, `'10000000'`.
  - `monthKey(DateTime(2026, 1, 31, 23, 59)) == '2026-01'`.
- [ ] **Step 2:** `flutter test test/domain/money_test.dart` → FAIL (undefined).
- [ ] **Step 3:** Implement with `intl` `NumberFormat('#,##0.00')`; parse by stripping `₱`, spaces and commas, then matching `^\d*(\.\d{1,2})?$` and doing integer maths (no `double`). Zero and over-max are invalid because a transaction of ₱0 is meaningless.
- [ ] **Step 4:** Run → PASS.
- [ ] **Step 5:** Commit `feat: money formatting and parsing`.

---

### Task 2: Local database

**Files:**
- Create: `lib/data/db.dart` (tables, queries), `lib/data/seed.dart` (seed categories), `lib/data/providers.dart`
- Generated: `lib/data/db.g.dart`
- Test: `test/data/db_test.dart`

**Interfaces:**
- Consumes: `monthKey` (Task 1).
- Produces (all in `lib/data/db.dart` unless noted):
  - `enum TxnType { income, expense }` stored as text.
  - Table `Txns` with `@DataClassName('Txn')`: `id` text PK (uuid v4), `ownerId` text default `'local'`, `type` (TxnType), `amountCentavos` int (> 0), `categoryId` text, `title` text, `note` text nullable, `occurredAt` DateTime, `receiptPath` text nullable, `itemsJson` text nullable (JSON list of `{name, amountCentavos}`), `createdAt`, `updatedAt` DateTime, `deleted` bool default false.
  - Table `Categories` with `@DataClassName('TxnCategory')`: `id` text PK, `ownerId`, `name`, `icon` text (Material icon name key), `colorValue` int, `type` (TxnType), `sortOrder` int, `archived` bool, `updatedAt`, `deleted`.
  - Table `Budgets`: `id` text PK = `'$month:${categoryId ?? 'all'}'` where `month` is `'default'` or `'YYYY-MM'`; `ownerId`, `month` text, `categoryId` text nullable, `amountCentavos` int, `updatedAt`, `deleted`.
  - Table `AlertLog`: `key` text PK (e.g. `'2026-12:all:80'`).
  - Table `Settings`: `key` text PK, `value` text.
  - `class AppDatabase` with constructor `AppDatabase(QueryExecutor e)` and `AppDatabase.open()` (uses `driftDatabase(name: 'expense_tracker')`). On create, inserts `seedCategories` from `lib/data/seed.dart` (stable ids like `'food'`, `'groceries'`, `'transport'`, `'bills'`, `'load'`, `'shopping'`, `'health'`, `'education'`, `'entertainment'`, `'personal_care'`, `'other_expense'`, `'salary'`, `'freelance'`, `'other_income'`).
  - Methods:
    - `Future<void> saveTxn(Txn t)` — insert or replace; sets `updatedAt = now`.
    - `Future<void> deleteTxn(String id)` — soft delete (`deleted = true`, `updatedAt = now`).
    - `Stream<List<Txn>> watchTxns({String? search, String? categoryId, TxnType? type, String? month})` — not deleted, newest `occurredAt` first; `search` matches title or note, case-insensitive.
    - `Future<List<Txn>> txnsInMonth(String month)` — not deleted.
    - `Stream<int> watchBalance()` — sum(income) − sum(expense), not deleted.
    - `Future<int> balanceBefore(DateTime t)`.
    - `Stream<List<TxnCategory>> watchCategories({TxnType? type, bool includeArchived = false})`.
    - `Future<void> saveCategory(TxnCategory c)`; `Future<void> archiveCategory(String id)`.
    - `Future<int?> effectiveBudget(String month, {String? categoryId})` — the `month` row if present, else the `'default'` row, else `null`.
    - `Future<void> setBudget({required String month, String? categoryId, required int? amountCentavos})` — `null` amount soft-deletes the row.
    - `Future<bool> markAlertSent(String key)` — `true` only the first time.
  - In `lib/data/providers.dart`: `final dbProvider = Provider<AppDatabase>(...)` (overridable in tests with `AppDatabase(NativeDatabase.memory())`).

- [ ] **Step 1: Write the failing tests** (in-memory DB):
  - `seeds 14 categories on create` — 11 expense + 3 income.
  - `balance is income minus expenses and ignores deleted` — add income 100000, expense 1903, expense 5999 then delete it → `watchBalance().first == 98097`.
  - `watchTxns filters by search, category, type and month`.
  - `txn at 23:59 on Jan 31 is in 2026-01, not 2026-02`.
  - `effectiveBudget prefers month row over default, and returns null with neither`.
  - `setBudget null removes it`.
  - `markAlertSent returns true once then false`.
- [ ] **Step 2:** `dart run build_runner build -d` then `flutter test test/data/db_test.dart` → FAIL.
- [ ] **Step 3:** Implement tables, seed and methods. Store `month` for filtering by comparing `occurredAt` against local month start/end, not string-formatting in SQL.
- [ ] **Step 4:** Regenerate and run → PASS.
- [ ] **Step 5:** Commit `feat: local database with seed categories`.

---

### Task 3: Insights and balance maths

**Files:**
- Create: `lib/domain/insights.dart`
- Test: `test/domain/insights_test.dart`

**Interfaces:**
- Consumes: `Txn`, `TxnType` (Task 2).
- Produces:
  - `class CategorySpend { final String categoryId; final int spent; final int? limit; bool get over => limit != null && spent > limit!; }`
  - `class MonthSummary { final int totalSpent; final int totalIncome; final List<CategorySpend> byCategory /* spent desc, zero-spend categories omitted */; final int? prevTotalSpent; final double? changePct /* null when prev is 0 */; final String? biggestJumpCategoryId; }`
  - `MonthSummary summarizeMonth({required List<Txn> month, required List<Txn> previousMonth, required Map<String, int> categoryLimits})`
  - `enum BudgetLevel { none, ok, warning, over }` and `BudgetLevel budgetLevel(int spent, int? budget)` — `none` if budget null or 0; `warning` at ≥80%; `over` at >100%.
  - `double? balanceChangePct({required int balanceNow, required int balanceAtMonthStart})` — `null` when start is 0 (Home then shows the net amount instead of a %).

- [ ] **Step 1: Write the failing tests:**
  - empty month → `totalSpent == 0`, `byCategory` empty, `changePct == null`.
  - food 6200 of limit 7000, transport 3100 of limit 3000 → transport `over == true`, food `over == false`, sorted food first.
  - prev 16429, now 18400 → `changePct` ≈ 12.0; biggest jump category correct.
  - `budgetLevel(0, 25000) == ok`, `(20000, 25000) == warning`, `(25000, 25000) == warning`, `(25001, 25000) == over`, `(100, null) == none`, `(100, 0) == none`.
  - `balanceChangePct(balanceNow: 1266139, balanceAtMonthStart: 1235700)` ≈ 2.46; start 0 → `null`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement as plain functions over the lists.
- [ ] **Step 4:** Run → PASS.
- [ ] **Step 5:** Commit `feat: month summary and budget levels`.

---

### Task 4: App shell and Home screen

**Files:**
- Create: `lib/ui/shell.dart` (bottom tabs + floating `+`), `lib/ui/home/home_screen.dart`, `lib/ui/widgets/budget_bar.dart`, `lib/ui/widgets/txn_tile.dart`
- Modify: `lib/app.dart` (home = `Shell`)
- Test: `test/ui/home_test.dart`

**Interfaces:**
- Consumes: `dbProvider`, `formatPeso`, `budgetLevel`, `balanceChangePct`, `effectiveBudget`.
- Produces:
  - `class Shell` — tabs Home / Activity / Insights / Profile (Activity, Insights, Profile are placeholder `Center(Text(...))` until their tasks). The `+`, Deposit and Withdraw buttons are present but wired in Task 5; Scan is wired in Task 10.
  - `class BudgetBar extends StatelessWidget { BudgetBar({required int spent, required int? budget}) }` — hidden when `budgetLevel == none`; label `'₱18,400.00 of ₱25,000.00'`; colour by level.
  - `class TxnTile extends StatelessWidget { TxnTile({required Txn txn, required TxnCategory category, VoidCallback? onTap}) }` — category icon, title, date/time, signed amount (`-₱19.03` expense, `+₱500.00` income).

Home layout (top to bottom, gradient behind the top half, as in `docs/reference/sheet_02.png`): "Balance" label, big balance, change chip (`↗ 2.46% this month` or `+₱1,200.00 this month` when no %), decorative card (user's display name from Settings key `displayName`, default `"My Wallet"`, `VISA`-style mark replaced with a neutral wallet icon), three buttons Deposit / Scan / Withdraw, `BudgetBar` for this month's overall budget, "Recent Transactions" (latest 5) with "View All" switching to the Activity tab.

- [ ] **Step 1: Write the failing widget tests** (in-memory DB override):
  - `shows balance from transactions` → income 1000000 + expense 1903 → finds `'₱9,980.97'`.
  - `hides budget bar when no budget is set`; `shows '₱1,903.00 of ₱25,000.00' when budget is 2500000`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run → PASS; `flutter run` and compare against `docs/reference/sheet_02.png`.
- [ ] **Step 5:** Commit `feat: app shell and home screen`.

---

### Task 5: Add / edit transaction

**Files:**
- Create: `lib/ui/edit_txn/edit_txn_screen.dart`, `lib/ui/widgets/category_picker.dart`
- Test: `test/ui/edit_txn_test.dart`

**Interfaces:**
- Consumes: `parsePeso`, `saveTxn`, `deleteTxn`, `watchCategories`.
- Produces: `class EditTxnScreen extends ConsumerStatefulWidget { EditTxnScreen({TxnType type = TxnType.expense, Txn? existing}) }` — returns the saved `Txn` via `Navigator.pop`. Task 10 adds `ParsedReceipt? prefill` and `String? receiptPath`.
- Modify: `lib/ui/shell.dart`, `lib/ui/home/home_screen.dart` — wire `+` and Withdraw to `EditTxnScreen(type: expense)`, Deposit to `EditTxnScreen(type: income)`.
- `class CategoryPicker` — chips of non-archived categories of the given type.

Fields: amount (big numeric field), title/merchant, category, date + time (default now), note. Income/expense toggle at top. Save disabled until amount valid and category chosen. Delete button only when editing, with a confirm dialog. Invalid amount shows `'Enter an amount between ₱0.01 and ₱9,999,999.99'`.

- [ ] **Step 1: Write the failing tests:**
  - `saves an expense` → type `1,234.50`, pick Food & Dining, title `Jollibee`, Save → DB has one expense of 123450.
  - `rejects 12.345 and 0` → error text shown, nothing saved.
  - `editing keeps the id and changes the amount`.
  - `delete asks to confirm then soft-deletes`.
  - `Deposit opens income entry, Withdraw and + open expense entry` (Home widget test).
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run → PASS.
- [ ] **Step 5:** Commit `feat: add and edit transactions`.

---

### Task 6: Activity screen

**Files:**
- Create: `lib/ui/activity/activity_screen.dart`
- Modify: `lib/ui/shell.dart` (use it)
- Test: `test/ui/activity_test.dart`

**Interfaces:**
- Consumes: `watchTxns`, `TxnTile`, `EditTxnScreen`.

List grouped by day with headers `Today`, `Yesterday`, else `Dec 10, 2026`, each with the day's net. Search field (title/note). Filter chips: month (default this month, with "All time"), category, type (All / Income / Expense). Tap opens `EditTxnScreen(existing: ...)`; if `receiptPath` exists, a thumbnail opens full screen. Empty state: `'No transactions yet. Tap + to add one.'`

- [ ] **Step 1: Write the failing tests:** `groups by day with Today/Yesterday headers`; `search 'jolli' shows only Jollibee`; `Income filter hides expenses`; `empty state text`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run → PASS.
- [ ] **Step 5:** Commit `feat: activity screen`.

---

### Task 7: Budgets and alerts

**Files:**
- Create: `lib/ui/budgets/budgets_screen.dart`, `lib/domain/budget_alerts.dart`, `lib/platform/notifications.dart`
- Modify: the save path in `EditTxnScreen` (call `checkBudgetAlerts` after saving an expense)
- Test: `test/domain/budget_alerts_test.dart`, `test/ui/budgets_test.dart`

**Interfaces:**
- Consumes: `effectiveBudget`, `setBudget`, `markAlertSent`, `txnsInMonth`, `budgetLevel`.
- Produces:
  - `List<int> crossedThresholds({required int before, required int after, required int budget})` — subset of `[80, 100]` crossed going from `before` to `after` (100 means strictly over).
  - `Future<void> checkBudgetAlerts(AppDatabase db, AlertNotifier notify, {required String month, required String categoryId, required int addedCentavos})` — does nothing when Settings `budgetAlerts` is `'off'` (default on). For the overall budget and that category: `after` = spent this month now, `before` = `after - addedCentavos`; for each crossed threshold whose `markAlertSent('$month:${cat ?? 'all'}:$t')` is true, calls `notify.show`.
  - `abstract class AlertNotifier { Future<void> show(String title, String body); }` (not `Notifier`, which clashes with Riverpod) with `LocalAlertNotifier` (flutter_local_notifications) in `lib/platform/notifications.dart`; tests use a fake.

Copy: 80% → title `'Budget at 80%'`, body `'You've used ₱20,000.00 of your ₱25,000.00 monthly budget.'`; over → `'Over budget'`, `'Transport is ₱100.00 over its ₱3,000.00 limit.'`

Budgets screen: overall monthly amount + optional per-category limits; each has a switch "Every month / This month only" (writes `'default'` or `'YYYY-MM'`). Request Android notification permission when the first budget is saved.

- [ ] **Step 1: Write the failing tests:**
  - `crossedThresholds(before: 19000, after: 21000, budget: 25000) == [80]`; `(before: 19000, after: 26000) == [80, 100]`; `(before: 21000, after: 22000) == []`; `(before: 25000, after: 25000) == []`.
  - `alert fires once per month`: two expenses both above 80% → fake notifier called once.
  - `no budget, no alert`; `budgetAlerts off, no alert`.
  - Budgets screen: `saving 'This month only' writes the YYYY-MM row`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run → PASS.
- [ ] **Step 5:** Commit `feat: budgets and overspending alerts`.

---

### Task 8: Insights screen and categories

**Files:**
- Create: `lib/ui/insights/insights_screen.dart`, `lib/ui/categories/categories_screen.dart`
- Modify: `lib/ui/shell.dart`
- Test: `test/ui/insights_test.dart`, `test/ui/categories_test.dart`

**Interfaces:**
- Consumes: `summarizeMonth`, `txnsInMonth`, `effectiveBudget`, `watchCategories`, `saveCategory`, `archiveCategory`, `fl_chart` `PieChart` (donut via `centerSpaceRadius`).

Insights: month picker (‹ December 2026 ›), total spent, donut by category, list of category rows with bars against their limits and `⚠ over` when over, then `vs November: +12% · biggest jump: Transport`. Hide the comparison line when `changePct == null`. Empty month: `'Nothing spent in December yet.'`

Categories (opened from Profile in Task 11): list by type, add / rename / change icon & colour, archive (no hard delete). Archived categories disappear from `CategoryPicker` but existing transactions still show their name and colour.

- [ ] **Step 1: Write the failing tests:** `shows over warning for Transport`; `hides comparison when previous month empty`; `empty month text`; `archived category hidden from picker but shown on its old transaction`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run → PASS.
- [ ] **Step 5:** Commit `feat: insights and category management`.

---

### Task 9: Receipt parser (Philippine receipts)

**Files:**
- Create: `lib/scan/receipt_parser.dart`, `lib/scan/category_keywords.dart`
- Create: `test/fixtures/receipts/*.txt` (at least: `jollibee.txt`, `sm_supermarket.txt`, `mercury_drug.txt`, `seven_eleven.txt`, `cash_bigger_than_total.txt`, `no_total.txt`, `garbage.txt`) — OCR-style text, one line per receipt line, written by hand in the style of BIR receipts (business name, address, `VAT REG TIN 000-000-000-000`, items, `SUBTOTAL`, `VATable Sales`, `VAT Amount`, `TOTAL` / `AMOUNT DUE`, `CASH`, `CHANGE`, date/time).
- Test: `test/scan/receipt_parser_test.dart`

**Interfaces:**
- Produces:
  - `class ReceiptItem { final String name; final int amountCentavos; }`
  - `class ParsedReceipt { final String? merchant; final DateTime? date; final int? totalCentavos; final List<ReceiptItem> items; final String? categoryId; }`
  - `ParsedReceipt parseReceipt(List<String> lines)`
  - `String? guessCategory(String merchant)` in `category_keywords.dart` — keyword map to seed ids, e.g. `jollibee|mcdo|mcdonald|chowking|greenwich|mang inasal|starbucks|coffee` → `food`; `sm supermarket|puregold|savemore|robinsons supermarket|landers|s&r` → `groceries`; `7-eleven|ministop|alfamart|uncle john` → `food`; `mercury drug|watsons|southstar|generika` → `health`; `petron|shell|caltex|seaoil|grab|angkas|beep|lrt|mrt` → `transport`; `meralco|maynilad|manila water|pldt|converge` → `bills`; `globe|smart|tnt|dito|gomo` → `load`.

Rules the implementer cannot guess:
- **Amount pattern:** `(?:₱|PHP|P)?\s*(\d{1,3}(?:,\d{3})+|\d+)\.(\d{2})` — take the last match on a line.
- **Total:** search labels in priority order `AMOUNT DUE`, `TOTAL AMOUNT DUE`, `GRAND TOTAL`, `TOTAL SALES`, `TOTAL`; skip lines also containing `SUB`, `VAT`, `QTY`, `ITEM`, `DISCOUNT`, `SAVINGS`. Amount on the same line, else the next line. **Never** fall back to the largest number (CASH and VATable Sales can be larger). No label found → `totalCentavos = null`.
- **Date:** first match of `MM/DD/YYYY`, `MM/DD/YY`, `YYYY-MM-DD`, `MM-DD-YYYY`, `Mon DD, YYYY`, `DD-Mon-YYYY`; numeric dates are **month first** (PH convention). Optional time `HH:MM(:SS)? ?(AM|PM)?` on the same line. Reject dates more than 1 day in the future.
- **Merchant:** first of the top 5 lines with ≥3 letters that does not match `TIN|VAT|REG|ADDRESS|BRGY|CITY|TEL|MIN|S/N|OFFICIAL RECEIPT|SALES INVOICE|\d{3}-\d{3}-\d{3}`; title-cased.
- **Items:** lines above the total line with text and an amount at the end, excluding `SUBTOTAL`, `VAT`, `VATABLE`, `DISCOUNT`, `CASH`, `CHANGE`, `TOTAL` lines.

- [ ] **Step 1: Write the failing tests**, one per fixture, asserting merchant, date, total, item count and category; plus:
  - `cash_bigger_than_total.txt` → total is the AMOUNT DUE (e.g. 32750), not CASH (50000).
  - `no_total.txt` → `totalCentavos == null`, merchant still found.
  - `garbage.txt` and `[]` → all fields null, items empty, no throw.
  - `'03/04/2026'` → March 4, not April 3.
  - `guessCategory('JOLLIBEE - SM NORTH') == 'food'`, `guessCategory('Unknown Store') == null`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run → PASS.
- [ ] **Step 5:** Commit `feat: Philippine receipt parser`.

---

### Task 10: Scan flow

**Files:**
- Create: `lib/scan/scan_screen.dart`, `lib/scan/ocr.dart`, `lib/scan/receipt_view.dart` (draws a receipt from text lines for "Try a sample"), `lib/scan/scan_result_card.dart`, `lib/scan/added_confirmation.dart`
- Create: `assets/sample_receipt.txt` (copy of `test/fixtures/receipts/jollibee.txt`), register in `pubspec.yaml`
- Modify: Home Scan button and the Shell to open `ScanScreen`
- Test: `test/scan/scan_flow_test.dart`

**Interfaces:**
- Consumes: `parseReceipt`, `guessCategory`, `saveTxn`, `checkBudgetAlerts`, `BudgetBar`, `formatPeso`.
- Modifies `EditTxnScreen` (Task 5): adds `ParsedReceipt? prefill` and `String? receiptPath`.
- Produces:
  - `abstract class TextReader { Future<List<String>> read(String imagePath); }` with `MlKitTextReader` (google_mlkit_text_recognition, Latin script; lines sorted top-to-bottom by bounding box) in `ocr.dart`; tests inject a fake through `final textReaderProvider = Provider<TextReader>(...)`.
  - `class ScanScreen extends ConsumerStatefulWidget`.

Flow (match `docs/reference/sheet_01.png`):
1. **Start:** gradient screen, corner-bracket frame, "Scan a receipt" + subtitle `'We'll pick out the shop, date, items and total for you.'`, buttons Upload receipt (gallery), Take photo (camera), Try a sample.
2. **Reading:** the photo (or `ReceiptView` for the sample) inside the frame with a moving scan line; status chip shows the real stage: `'Reading text…'` while `TextReader.read` runs, then `'Finding the total…'` while parsing. Then each detected line highlights top-to-bottom quickly (≤600 ms total) as a reveal of what was read.
3. **Result card** slides up (white, rounded): Merchant, Date, Items (count, expandable), Category (chip), Total — each tappable to edit inline; missing values show a `'Tap to add'` placeholder. Save is disabled until total and category are set. A small `'Edit all'` link opens `EditTxnScreen(prefill: ..., receiptPath: ...)`.
4. **Save:** copy the photo into the app documents dir under `receipts/<txnId>.jpg`, save the `Txn` (`itemsJson` filled), run `checkBudgetAlerts`, then show **Added confirmation**: check icon + `'Added to your expenses'`, the transaction tile, and `BudgetBar` for this month (hidden when no budget). Tap anywhere → back to Home.

Failure handling: picker cancelled → stay on Start. Camera permission denied → snackbar `'Camera access is off. You can upload a photo instead.'` OCR throws or returns no lines → skip to the result card with all fields empty and `'We couldn't read this receipt. Fill in the details below.'`

- [ ] **Step 1: Write the failing widget tests** (fake `TextReader`, fake image picking via a provider):
  - `sample scan fills merchant, total and category` → Jollibee, `₱`-total from the fixture, Food & Dining.
  - `OCR returns no lines → empty card with the couldn't-read message`.
  - `OCR throws → same empty card, no crash`.
  - `Save disabled until total and category set`.
  - `saving shows 'Added to your expenses' and the DB has the txn with itemsJson`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement. Android needs no extra permission for `image_picker` camera intent; add the ML Kit `com.google.mlkit.vision.DEPENDENCIES` meta-data (`ocr`) to `AndroidManifest.xml` so the model downloads at install.
- [ ] **Step 4:** Run → PASS. On the emulator, scan a real printed or on-screen receipt photo and the sample; compare to `docs/reference/sheet_01.png`.
- [ ] **Step 5:** Commit `feat: receipt scan flow with on-device text recognition`.

---

### Task 11: Profile and CSV export

**Files:**
- Create: `lib/ui/profile/profile_screen.dart`, `lib/domain/csv_export.dart`
- Modify: `lib/ui/shell.dart`
- Test: `test/domain/csv_export_test.dart`, `test/ui/profile_test.dart`

**Interfaces:**
- Consumes: `watchTxns`, `watchCategories`, `BudgetsScreen`, `CategoriesScreen`, `share_plus`.
- Produces: `String buildCsv(List<Txn> txns, Map<String, TxnCategory> categories)` — header `date,type,category,title,amount,note`; date `yyyy-MM-dd HH:mm`; amount as plain decimal pesos (`1234.50`, expenses negative); fields with commas, quotes or newlines quoted per RFC 4180.

Profile rows: display name (edits Settings `displayName`, used on the Home card), Budget alerts on/off switch (Settings `budgetAlerts`), Budgets, Categories, Export CSV (writes `expenses-YYYY-MM-DD.csv` to a temp file and opens the share sheet), Privacy policy (opens a placeholder in-app text page: `'Your data stays on this phone.'`). Sign-in and Premium rows are **not** added here; Plans 2 and 3 add them.

- [ ] **Step 1: Write the failing tests:** `csv quotes a title containing a comma`; `expense amount is negative, income positive`; `deleted txns excluded`; `changing display name updates the Home card`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run → PASS.
- [ ] **Step 5:** Commit `feat: profile and CSV export`.

---

### Task 12: Whole-app check

- [ ] **Step 1:** `flutter analyze` → no issues. `flutter test` → all pass.
- [ ] **Step 2:** `flutter build apk --debug` → succeeds.
- [ ] **Step 3:** On the emulator, walk through: Deposit ₱25,000 → set a ₱10,000 budget → add expenses until the 80% and 100% notifications appear (once each) → scan the sample → check Activity, Insights, CSV export → restart the app and confirm data persisted.
- [ ] **Step 4:** Commit any fixes: `fix: issues found in whole-app check`.
