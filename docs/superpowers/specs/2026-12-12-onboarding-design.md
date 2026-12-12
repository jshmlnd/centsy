# Onboarding, wallet, currency and cloud backup: design

Date: 2026-12-12. Status: approved in conversation, pending written review.

## Intent

A first-time person sets up the app in under a minute: choose whether to sign in, say what to be called, pick a currency and a first wallet, allow budget alerts, then learn Home on Home itself. The app is published on Google Play for anyone: **Philippines-first, not Philippines-only.**

## Goals

- Six steps, each one decision, each skippable where it makes sense.
- Signing in with Google turns on cloud backup; Continue offline keeps everything on the phone.
- One main currency per person, shown correctly everywhere (PHP, USD, EUR, GBP, JPY, TWD).
- The first wallet has a recognisable name and mark (GCash, Chase, Cash) on the Home card.
- People learn the real buttons where they use them.

## Non-goals

- More than one wallet, or a balance per wallet. The wallet is a name and a mark only; it connects to nothing.
- Currency conversion, or mixing currencies.
- Real brand logos (trademark risk on Google Play; DESIGN.md forbids copied artwork).
- Translating the app. It stays in English, with English number style (1,234.56) for every currency.
- Apple sign-in working before an Apple Developer account exists.

## Anti-goals

- Onboarding that blocks someone who only wants to log one expense: Continue offline plus the defaults must reach Home in a few taps.
- Losing or mixing data at sign-in or sign-out (carried over from the main spec).
- Pretending to convert money when the currency changes.

## The flow

```
1 Welcome    Continue with Google · Continue with Apple · Continue offline
2 Name       "What should we call you?"           [ text field ]   Continue
3 Currency   PHP · USD · EUR · GBP · JPY · TWD    (preselected from the phone's region, else PHP)
4 Wallet     Cash · Digital bank/wallet · Bank card
               └ digital / card → brand list for the chosen currency, "Other" last → type a name
5 Alerts     what the 80% / 100% alerts do → Allow notifications (system prompt) · Not now
6 Home       spotlight tour
```

- Steps 2–5 have Back. Step 1 has no Back.
- Name: required, 1–30 characters, trimmed. After Google sign-in it is prefilled with the account's first name.
- Progress is saved per step (`onboardingStep`). If the app is closed mid-way it resumes at that step. Finishing sets `onboarded = yes`.
- Existing installs (already holding data, no `onboarded` setting) see onboarding once, with the name prefilled from `displayName` and the currency fixed to PHP and shown as already chosen.
- Look: the Salapi world (paper ground, ink, Noto Serif Display headings, denomination colours). One step per screen, a thin progress rule at the top, the primary button at the bottom within thumb reach. Step changes use the existing month-shift motion (`ShiftSwitcher`, direction of travel) and honour Remove animations.

## Sign-in and backup

Built in plan 3. Follows "Accounts, backup and sync" in [the main spec](2026-12-12-expense-tracker-design.md) unchanged:

- Firebase Auth (Google; Apple later). On first sign-in, local data uploads to Firestore under the user id; if the account already has data from another phone, the two are merged (union by id).
- Every record carries `updatedAt`; newest edit wins; deletes are soft so they propagate. Sync on app start, on resume, and after local changes when online.
- Receipt photos stay on the phone.
- Sign-out pushes unsynced changes first (warn if offline, allow cancel), then clears the phone. Local rows are tagged with the owning user id.
- Profile gains: Sign in (for people who started offline), backup status ("Backed up 2 min ago" / "Waiting for connection"), Sign out.
- Settings (name, currency, wallet) sync with the data, so a second phone skips steps 2–4 after sign-in.

Until plan 3 ships, the Google button shows but is disabled with "Backup is coming soon"; Apple stays "Coming soon" until an Apple Developer account exists. **The owner creates the Firebase project** (free; steps provided in plan 3).

## Currency

Built in plan 2.

- Setting `currency`: one of `PHP USD EUR GBP JPY TWD`, default PHP.
- Storage stays integer minor units. For JPY and TWD the minor unit is the whole yen/dollar (no cents); amounts entered for them have no decimal part.
- Display, via one formatter replacing `formatPeso` (true minus and thin space kept):

  | Code | Example | Decimals |
  |---|---|---|
  | PHP | ₱1,234.56 | 2 |
  | USD | $1,234.56 | 2 |
  | EUR | €1,234.56 | 2 |
  | GBP | £1,234.56 | 2 |
  | JPY | ¥1,235 | 0 |
  | TWD | NT$1,235 | 0 |

- Everything uses it: amounts, budgets, Insights, alerts, CSV export (CSV gains a currency column).
- Changing currency in Profile asks first: "Amounts will be relabelled, not converted." For a switch between a 2-decimal and a 0-decimal currency, stored values are rescaled (÷100 or ×100, rounding half up) so ₱1,234.56 becomes ¥1,235, not ¥123,456.
- The "Load & Internet" category is named "Phone & Internet" for non-PHP currencies (rename at onboarding only; a renamed category is left alone).
- The free receipt scanner reads Latin script only, so it works for English receipts but not Japanese or Chinese ones. Manual entry works for everyone; the scan screen says so for JPY/TWD.

## Wallet

Built in plan 1.

- Settings: `walletKind` (`cash | digital | card`), `walletBrand` (brand id, or `other`, or empty for cash), `walletName` (display name; "Cash" for cash).
- Brand data lives in one file, `lib/domain/wallet_brands.dart`: per currency, per kind, a list of `(id, name, monogram, colour)`. Monograms are 1–2 letters chosen per brand ("Go" for GoTyme). Colours are close to each brand's, drawn as a printed roundel in the Salapi style. Starting lists, editable any time:

  | Currency | Digital bank / wallet | Bank card |
  |---|---|---|
  | PHP | GCash, Maya, GoTyme, SeaBank, CIMB, ShopeePay, Tonik, UnionDigital | BDO, BPI, Metrobank, Security Bank, UnionBank, RCBC, Landbank, PNB |
  | USD | PayPal, Cash App, Venmo, Chime, Apple Cash, Zelle | Chase, Bank of America, Wells Fargo, Capital One, Citi, Discover |
  | EUR | Revolut, N26, PayPal, Wise, bunq, Lydia | BNP Paribas, Santander, Deutsche Bank, ING, Société Générale, UniCredit |
  | GBP | Monzo, Revolut, Starling, PayPal, Wise, Chase UK | Barclays, HSBC, Lloyds, NatWest, Santander UK, Nationwide |
  | JPY | PayPay, LINE Pay, Rakuten Pay, d Barai, au PAY, Merpay | MUFG, SMBC, Mizuho, Japan Post Bank, Rakuten Bank, Resona |
  | TWD | LINE Pay, JKOPAY, Pi Wallet, iPASS MONEY, Easy Wallet, PX Pay | CTBC, Cathay United, Fubon, E.SUN, Taishin, Mega |

- "Other" ends every list: a text field (1–24 characters) and the generic icon for the kind (phone for digital, card for bank card).
- Cash uses a banknote icon.
- The wallet name labels the Home card (as now, via `walletName`) and the card's microprint; a small roundel sits beside the name. The person's name (`displayName`) stays at the bottom of the card.
- Profile → Wallet reopens the same picker.

## Notifications

Built in plan 1.

- Step 5 explains the alerts in one line each (80%: heads-up, 100%: over), then calls the existing `AlertNotifier.requestPermission()` and sets `notificationsAsked = yes` so the Budgets screen doesn't ask again.
- "Not now" sets `notificationsAsked = yes` without prompting. Alerts can be turned on later from Profile (existing `budgetAlerts` switch).

## Spotlight tour

Built in plan 1.

- Runs the first time Home shows after onboarding (`tourDone` not set). The screen dims; a ring cuts out one target at a time with one line of text and "Next"; "Skip" on every stop; "Done" on the last.
- Stops: the Home card ("What's left to spend this month"), the scan button, Deposit / Withdraw, the budget rule, the Insights tab.
- Targets are found by `GlobalKey`s on the real widgets; the ring follows their measured rect, so text scaling and small screens work. If a target is missing (no budget set → no rule), that stop is skipped.
- The ring moves between stops with `kMotion`; with Remove animations it jumps. TalkBack reads each stop's line and announces "Step 2 of 5".
- Profile → "Replay tour" clears `tourDone` and returns to Home.

## Data changes

- New settings keys: `onboarded`, `onboardingStep`, `tourDone`, `currency`, `walletKind`, `walletBrand`. Existing keys reused: `displayName` (the person's name), `walletName`, `notificationsAsked`, `budgetAlerts`.
- No schema change in plan 1. Plan 2 may rescale stored amounts on a decimal-count switch. Plan 3 adds the owner user id to rows (per the main spec).

## Build order

1. **Onboarding, wallet and tour.** All six screens; Offline works; Google and Apple show but are disabled. Wallet brands and roundels, notifications step, spotlight tour, Profile entries (name, wallet, replay tour). Currency is chosen and stored but every amount still shows ₱.
2. **Currency throughout the app.** Formatter, entry fields, rescaling on change, category rename, CSV column, scanner note.
3. **Firebase sign-in and cloud backup.** Owner sets up the Firebase project; Google button goes live; sync, Profile backup status, sign-out.

Each plan is shipped and tested on the emulator before the next starts.

## Testing

- Widget tests for each step (validation, Back, resume at the saved step, existing-install prefill).
- Brand list: every currency × kind has at least 6 brands, unique ids, monograms of 1–2 characters.
- Formatter tests for all six currencies, negatives and zero-decimal rounding; rescale tests.
- Tour: stops skip missing targets; Skip and Done set `tourDone`.
- Sync (plan 3): merge by id, newest wins, soft deletes, sign-out clears local data, a second account never sees the first's rows.
