---
version: 1
slug: "lib-ui"
primary_target: "lib/ui"
related_targets: ["lib/scan"]
---

# Surface brief: the whole app (all screens under lib/ui and lib/scan)

Scope: every screen of the Android app. Mode: Operate. Platform: android (Material 3 components and navigation stay; brand comes through theme roles, type scale, shape, and one signature move).
Audience and task: people in the Philippines logging spending by hand or by receipt, checking budget status at a glance, reviewing the month.
Constraints: screen structure and navigation stay as built (4-tab NavigationBar, FAB, Deposit / Scan / Withdraw). English copy. No real banknote imagery: no portraits, seals, BSP marks, or note layouts; banknote language is abstract linework only.
Chosen direction: Salapi, banknote security print (decision round, card "IMPECCABLE'S PICK").
Memorable moment: the balance panel's guilloche rosette drawing itself in when Home opens.

## Direction contract

THESIS: Every amount is printed like money. The balance is a note's engraved denomination over guilloche linework, and categories carry the peso denomination colours. Refuses the purple-gradient fintech card and the white-card e-wallet default.

OWN-WORLD: Paper ground #F7F3EA, ink #14213D, rules #D9D2C2. Denomination colours as the category and data palette: orange #E4572E, red #C0392B, violet #6C4AB6, green #2E8B57, gold #D4A017, blue #1F6FB2. Figures in a high-contrast display serif with clear numerals; UI text in Roboto on the Material scale. Linework, not fills: guilloche rosettes, microprint rules, intaglio-hatched category chips. Thin ink borders, hairline dividers, no soft card shadows.

STORY: The person opens the app and reads their balance like a note in hand, sees from the microprint budget rule whether the month is safe or over, logs a purchase in a few taps or by scan, and reviews where the money went by denomination colour.

FIRST VIEWPORT: Home on paper. A banknote panel 16dp from each edge, about 228dp tall, 1dp ink border with an inner frame: guilloche rosette behind, "Balance" label, the balance as a large engraved numeral, the change line, wallet name bottom-left, the month as a red serial bottom-right. Below: "Spent this month" with amount of budget, and a microprint rule that fills and turns red when over. Then Deposit / Scan / Withdraw (outlined, filled ink, outlined), "Recent" in the display serif with View all, transaction rows with hatched denomination chips, Material NavigationBar, FAB in blue.

FORM: Salapi banknote security print; position 1 on my ordered list (shown as the pick card); seed:19149b3eed268030. Signature interaction: the guilloche rosette is drawn from the balance (ring density follows it) and draws itself in once on Home open; every state change uses one motion constant.

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
