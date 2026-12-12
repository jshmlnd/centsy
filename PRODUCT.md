# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users
People who want to keep track of their own money, first in the Philippines (₱) and, through Google Play, anywhere using one of six currencies (PHP, USD, EUR, GBP, JPY, TWD). They log spending by hand or by photographing paper receipts (fast food, supermarkets, drugstores, convenience stores), often right after paying. They don't link bank accounts.

## Product Purpose
Help people know where their money went and stop overspending. Success is a person who logs spending as it happens, sets a monthly budget, and changes behaviour when the app warns them at 80% and 100%.

## Positioning
A Philippines-first tracker built around Philippine receipts and habits: on-device receipt reading tuned for local receipt layouts (AMOUNT DUE, VATable Sales, month-first dates), local categories (Load & Internet, Transport), and no bank linking — the person stays in control of what's recorded.

## Operating Context
- Used one-handed on a phone, often at the counter or right after a purchase, sometimes outdoors.
- Entry points: manual entry (Deposit / Withdraw / +) and receipt scan (camera, gallery, or a built-in sample).
- Monthly rhythm: set a budget, get alerts, review Insights at month end, export CSV for a spreadsheet.

## Capabilities and Constraints
- Works fully offline; data is stored on the phone (SQLite). Amounts are stored as whole minor units of the person's one currency (centavos or cents; whole yen and Taiwan dollars); max 999,999,999 minor units. Changing currency relabels, never converts.
- Screens: Home (balance note, change this month, Deposit / Scan / Withdraw, budget rule, recent transactions), Activity (search, month, type and category filters, day groups), Insights (month total, spend band by category, comparisons, category limits), Profile (display name, budget alerts, budgets, categories, CSV export, privacy), Add/Edit transaction, Budgets, Categories, Scan flow (start, reading, result card, added confirmation).
- The screen structure and navigation (4 bottom tabs plus a + button) stay as built; the visual world is open for replacement.
- Copy is in English.
- Not yet built: optional sign-in with cloud backup (Plan 2); free tier plus Premium for AI scanning, 80 scans per month, paid extra scan packs (Plan 3).
- Undecided: the app's name (placeholder "Expense Tracker").

## Brand Commitments
- Must not use the name, logo, or branding of the reference app that inspired the original layout.
- No name yet; identity work stays name-agnostic until one is chosen.

## Evidence on Hand
- Reference video and frame sheets of the inspiring app: `docs/reference/` (layout reference only, not a brand to copy).
- Sample receipts used for tests and the in-app sample: `test/fixtures/receipts/`, `assets/sample_receipt.txt`.
- No users, testimonials, store listing, or pricing yet; none may be invented.

## Product Principles
1. Logging a purchase must be faster than forgetting it.
2. Money facts are exact: integer minor units, the chosen currency's formatting, no rounding surprises (cents round only when switching to or from a currency without them, and the app says so first).
3. Warn before overspending, never shame after it.
4. The person's data stays theirs: offline first, export anytime.
