# Expense Tracker — Design

Date: 2026-12-12
Status: draft, awaiting approval

## Intent

A mobile expense tracker for people in the Philippines, published on the App Store and Google Play. Users log spending by hand or by scanning a receipt, and the app helps them (1) **know where their money went** and (2) **stop overspending**.

Visual and interaction reference (`docs/reference/reference-app.mp4`, frame sheets alongside): a screen recording of a Flutter iOS app (purple gradient, animated receipt scan, an AI card that fills in the expense fields, a monthly budget bar, banking-style home screen). We match its feel; we do **not** copy its name ("Aura") or branding. The product name is TBD by the owner.

The owner is funding this personally and cannot yet pay for store accounts, so running costs must be near zero at low user counts.

## Goals

- Log an expense in seconds: manual entry, or scan a receipt.
- Show where money went: by category, by month, with month-over-month comparison.
- Help stop overspending: monthly budget + optional per-category limits, with notifications at 80% and 100%.
- Works fully offline and without an account.
- Optional sign-in (Google / Apple) gives free cloud backup and sync across the user's own devices.
- Premium subscription unlocks AI receipt scanning.

## Non-goals (v1)

- Bank linking, real wallets, holding or moving real money.
- Recurring transactions, multiple accounts/wallets, savings goals, bill splitting.
- Currencies other than PHP (₱). Languages other than English.
- Storing receipt photos in the cloud.
- Web or desktop versions.

## Anti-goals (failure even if it works)

- A user who never signs in has any data leave their phone.
- Losing a user's data during sync or sign-in.
- The AI API key shipped inside the app, or a way to get AI scans without a subscription.
- A sign-up wall before the user can use the app.
- Running costs that grow faster than subscription revenue (e.g. paying per read for every Insights screen view).

## Constraints

- Flutter, one codebase for iOS and Android (the reference is Flutter).
- Both stores require in-app subscriptions to use their own billing.
- Philippine receipts: BIR-style formats (VAT lines, "VATable Sales", TIN, store branch), thermal paper that may be faded, PH date formats.
- Philippine Data Privacy Act applies to signed-in users' cloud data: needs a privacy policy, a way to delete the account and its cloud data (also required by both stores).
- Free tiers only at launch (Firebase Spark/Blaze free quotas, RevenueCat free tier).

## Approaches considered

- **A. Local-first + Firebase backup and AI (chosen).** Each phone holds the source of truth in SQLite (Drift). On sign-in, data syncs to Firestore. A Cloud Function gates AI scans on subscription status. Cost: custom sync code. Chosen because it is the only option that keeps data on-device for non-signed-in users and keeps costs near zero.
- **B. Firestore as the only database.** Least code (built-in offline + sync), but every user gets a hidden account and their data goes to the cloud, breaking the "phone-only unless signed in" promise, and Insights reads cost per document. Rejected.
- **C. Local-first + Supabase.** SQL suits reports, but free projects pause after a week idle, and Firebase bundles Crashlytics, Google/Apple sign-in and Gemini. Rejected.
- Native Swift + Kotlin was dropped up front: two codebases.

## Decided design

### Data model (on device, Drift/SQLite)

- **Transaction:** id (UUID), type (income | expense), amount (integer centavos), category id, merchant/title, note, date (local date + time), receipt photo path (optional, device only), items (optional list: name, amount), created/updated timestamps, deleted flag (soft delete, for sync).
- **Category:** id, name, icon, colour, type (expense | income), sort order, archived flag. Seeded with ~10–12 PH-tuned expense categories (Food & Dining, Groceries, Transport, Bills & Utilities, Load & Internet, Shopping, Health, Education, Entertainment, Personal Care, Others) and a few income categories (Salary, Freelance, Others).
- **Budget:** month (YYYY-MM) or "default"; overall amount; optional per-category amounts.
- **Settings:** budget alerts on/off, user profile basics.

Money is stored as integer centavos; never floating point.

### Balance

Balance = all income − all expenses, inside the app. The card on Home is decoration showing the user's name (no real card number). "Deposit" adds income; "Withdraw" adds a manual expense; "Scan" opens the receipt scanner.

### Screens

- **Home:** balance with this-month change; decorative card; Deposit / Scan / Withdraw; monthly budget bar (amber at 80%, red past 100%); recent transactions.
- **Activity:** all transactions grouped by day; search; filter by category, month, income/expense. Tap to edit or delete; shows the receipt photo when present.
- **Insights:** month picker; total spent; donut by category; per-category bars against their limits with "over" warnings; comparison with previous month and the biggest change.
- **Profile:** sign-in / sign-out, backup status, Premium (subscribe / manage / restore), categories, budgets, export CSV, delete account, privacy policy.
- **Floating + button:** add a transaction manually.
- **Scan flow** (as in the reference): frame + Take photo / Upload / Try a sample → scan animation → result card fills merchant, date, items, category, total → every field editable → save → "Added to your expenses" confirmation with the budget bar.

### Receipt scanning

- **Free:** on-device text recognition (Google ML Kit) plus rule-based parsing tuned for PH receipts (find TOTAL / AMOUNT DUE, date, merchant from the top lines; suggest category from merchant keywords). Lower accuracy; the user corrects in the result card.
- **Premium:** photo sent to a Firebase Cloud Function, which verifies the user's RevenueCat entitlement, calls Gemini Flash with a structured-output prompt (merchant, date, items, total, suggested category from the user's category list), and returns JSON. Premium does **not** require sign-in *(builder's call: Apple restricts forcing account creation for purchases; anonymous id + RevenueCat restore covers it)*. Uses the paid Gemini API tier *(builder's call: the free tier may let Google use submitted receipts, which conflicts with the Data Privacy Act)*.
- The scan animation runs over either path; it does not fake progress beyond what the work takes.

### Accounts, backup and sync

- No account needed to use the app. Sign-in (Google, Apple) is offered from Profile and suggested (not required) after subscribing to Premium.
- On first sign-in, local data uploads to Firestore under the user's id. If the account already has cloud data (second device), the two sets are merged (union by id).
- Sync: each record carries `updatedAt`; newest edit wins; deletes are soft so they propagate. Sync runs on app start, on resume, and after local changes when online.
- Backup is free for all signed-in users. Receipt photos stay on the device.
- *(Builder's call)* Sign-out: push any unsynced changes first (if offline, warn and let the user cancel), then clear local data. A different account signing in on the same phone therefore never sees or merges the previous user's data. Local rows are tagged with the owning user id (or "local" before sign-in) to enforce this.
- *(Builder's call)* Identity without sign-in: the app uses Firebase anonymous auth only to get a user id for RevenueCat and the scan function; **no transaction data is uploaded** for anonymous users. Signing in with Google/Apple links to the same id, so a purchase made before sign-in carries over.
- Delete account removes the Firestore data and the Firebase Auth user; local data stays unless the user also chooses to clear it.

### Premium

- Subscriptions through App Store / Google Play billing, managed with RevenueCat (one SDK for both stores; free tier).
- Premium unlocks AI scanning only. Everything else is free.
- **Scan cap: 80 AI scans per subscriber per calendar month.** The Cloud Function keeps the count (per user id, per month) and refuses past the cap. The app shows the remaining scans, and when the cap is reached the scan screen falls back to free on-device scanning.
- **Extra scans cost extra:** a one-time in-app purchase of a scan pack (e.g. +20 scans, valid until used), sold through store billing via RevenueCat. Pack size and price set by the owner, as config.
- Price, trial and monthly/annual options: left to the owner before launch; the build should make them config, not code.

### Budget alerts

Local notifications when an expense pushes the overall budget or a category past 80% and past 100% for the month, once per threshold per month.

## Build order

**Android first.** The workspace is Windows with no Mac, and no store accounts exist yet. Build and test on Android (emulator / physical phone) with one Flutter codebase; keep iOS-specific pieces (Sign in with Apple, App Store billing) in the code but untested until an Apple Developer account and a Mac or cloud Mac build (e.g. Codemagic) are available. Store purchases sit behind a flag until the store accounts exist; Premium can be tested in the meantime with a debug override.

## Left to the builder

- Flutter state management, routing, folder structure, and test approach.
- Exact Gemini model version and prompt wording.
- PH receipt parsing heuristics and the merchant → category keyword list.
- Animation details, provided the feel matches the reference.
- Sync implementation details within the rules above.
- CSV format.

## Open for the owner (before launch, not blocking the build)

- App name, icon and brand colours (reference purple is the starting point).
- Premium price and trial length; scan-pack size and price.
- Privacy policy text.
