---
name: Expense Tracker (working title)
description: A Philippines-first Android expense tracker printed like money; visual direction codenamed Salapi (banknote security print).
colors:
  paper: "#F7F3EA"
  paper-deep: "#F1ECE0"
  paper-lift: "#FBF8F2"
  note-ground: "#EEF3F6"
  ink: "#14213D"
  ink-soft: "#4A5468"
  rule: "#D9D2C2"
  outline: "#8A8F99"
  indicator: "#DCE6EF"
  denomination-orange: "#E4572E"
  denomination-red: "#C0392B"
  denomination-violet: "#6C4AB6"
  denomination-green: "#2E8B57"
  denomination-gold: "#D4A017"
  denomination-blue: "#1F6FB2"
  print-teal: "#1B8A8F"
  print-magenta: "#A23B72"
  print-umber: "#8C5A2B"
  print-olive: "#6B7A2E"
  print-slate: "#5B6474"
  income-text: "#1E6B43"
  warn-text: "#8A6400"
typography:
  display-large:
    fontFamily: "NotoSerifDisplay, serif"
    fontSize: "52sp"
    fontWeight: 800
  display-medium:
    fontFamily: "NotoSerifDisplay, serif"
    fontSize: "42sp"
    fontWeight: 800
  display-small:
    fontFamily: "NotoSerifDisplay, serif"
    fontSize: "34sp"
    fontWeight: 700
  headline-large:
    fontFamily: "NotoSerifDisplay, serif"
    fontSize: "30sp"
    fontWeight: 700
  headline-medium:
    fontFamily: "NotoSerifDisplay, serif"
    fontSize: "26sp"
    fontWeight: 700
  headline-small:
    fontFamily: "NotoSerifDisplay, serif"
    fontSize: "22sp"
    fontWeight: 700
  title-large:
    fontFamily: "NotoSerifDisplay, serif"
    fontSize: "20sp"
    fontWeight: 700
  figure-balance:
    fontFamily: "NotoSerifDisplay, serif"
    fontSize: "46sp"
    fontWeight: 800
    lineHeight: 1.05
    letterSpacing: "-0.2px"
    fontFeature: "\"tnum\" 1, \"lnum\" 1"
  figure-total:
    fontFamily: "NotoSerifDisplay, serif"
    fontSize: "40sp"
    fontWeight: 800
    lineHeight: 1.05
    letterSpacing: "-0.2px"
    fontFeature: "\"tnum\" 1, \"lnum\" 1"
  figure-row:
    fontFamily: "NotoSerifDisplay, serif"
    fontSize: "16.5sp"
    fontWeight: 700
    lineHeight: 1.05
    letterSpacing: "-0.2px"
    fontFeature: "\"tnum\" 1, \"lnum\" 1"
  figure-serial:
    fontFamily: "NotoSerifDisplay, serif"
    fontSize: "14sp"
    fontWeight: 700
    letterSpacing: "1.4px"
    fontFeature: "\"tnum\" 1, \"lnum\" 1"
  body:
    fontFamily: "Roboto, sans-serif"
    fontSize: "15sp"
    fontWeight: 500
  body-secondary:
    fontFamily: "Roboto, sans-serif"
    fontSize: "13sp"
    fontWeight: 400
  label-button:
    fontFamily: "Roboto, sans-serif"
    fontSize: "15sp"
    fontWeight: 600
  label-nav:
    fontFamily: "Roboto, sans-serif"
    fontSize: "12sp"
    fontWeight: 400
rounded:
  frame-inner: "3px"
  band: "4px"
  note: "6px"
  card: "8px"
  dialog: "12px"
  sheet: "28px"
  stadium: "9999px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  edge: "16px"
  inset: "20px"
  lg: "24px"
components:
  button-filled:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.paper}"
    typography: "{typography.label-button}"
    rounded: "{rounded.stadium}"
    height: "52px"
  button-outlined:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    typography: "{typography.label-button}"
    rounded: "{rounded.stadium}"
    height: "52px"
  button-text:
    textColor: "{colors.denomination-blue}"
  fab:
    backgroundColor: "{colors.denomination-blue}"
    textColor: "#FFFFFF"
  card:
    backgroundColor: "{colors.paper-lift}"
    rounded: "{rounded.card}"
  input:
    backgroundColor: "{colors.paper-lift}"
    textColor: "{colors.ink}"
    rounded: "{rounded.card}"
  chip:
    backgroundColor: "{colors.paper-lift}"
    textColor: "{colors.ink}"
    rounded: "{rounded.stadium}"
  chip-selected:
    backgroundColor: "{colors.indicator}"
    textColor: "{colors.ink}"
  navigation-bar:
    backgroundColor: "{colors.paper-deep}"
    textColor: "{colors.ink}"
    typography: "{typography.label-nav}"
  balance-note:
    backgroundColor: "{colors.note-ground}"
    textColor: "{colors.ink}"
    rounded: "{rounded.note}"
    padding: "18px 22px 16px 22px"
  category-chip:
    backgroundColor: "{colors.paper-lift}"
    rounded: "{rounded.card}"
    size: "40px"
  spend-band:
    rounded: "{rounded.band}"
    height: "36px"
  snackbar:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.paper}"
---

# Design System: Expense Tracker (working title)

The app has no name yet. "Salapi" is the codename of this visual direction, not the product name; keep it out of user-facing copy and identity work until a name is chosen.

## Overview

**Creative North Star: "Printed Like Money"**

Every amount is printed the way a banknote prints its denomination. The ground is warm paper, the text is deep navy ink, and the only colour beyond ink comes from the peso denomination colours, which carry categories, data and state. Depth comes from linework rather than fills or shadows: a guilloche rosette behind the balance, a microprint line across the top of the note, intaglio hatching inside category chips and the spend band, and a tick-rule budget meter.

Platform is Android. Material 3 navigation and controls stay as Flutter ships them (NavigationBar, FAB, ListTile, filled and outlined buttons, chips, dialogs, bottom sheets); the brand arrives through ColorScheme roles, the type scale, shape, and the signature linework. Density is calm and one-handed: one note-sized panel at the top of Home, generous row height, a 16dp screen edge.

The banknote language is abstract by rule. No real banknote imagery ships: no portraits, seals, central-bank marks, or note layouts. All linework is drawn in code; the app ships no raster art.

**Key Characteristics:**
- Warm paper ground, navy ink text, hairline rules; no white cards, no gradients.
- Figures (amounts, totals, the month serial) in an engraved display serif with tabular lining numerals; everything else in Roboto.
- Six denomination colours plus five deeper print inks as the category and data palette.
- Linework over fills: guilloche, microprint, hatching, tick rules.
- Thin ink borders; the FAB is the only shadowed element.
- One motion constant (400ms, ease-out cubic) for every state change.
- Light theme only; a dark scheme is a known gap.

## Colors

Paper and ink carry the shell; denomination colours carry meaning.

### Primary
- **Banknote Navy Ink** (ink): primary role. All body and figure text, filled button ground, the note's frame, the spend band frame, snackbars, the focus border on inputs, and the full-bleed ground of the scan flow (the ink stage).
- **Ink Soft** (ink-soft): secondary text, labels ("Balance", "Spent this month"), row subtitles, the currency prefix in the amount field.

### Secondary
- **Hundred Blue** (denomination-blue): secondary role. The FAB, text buttons ("View All"), selection handles, and the outer guilloche ring family.

### Tertiary
- **Note Red** (denomination-red): tertiary and error role. Over-budget state on the tick rule and its "over" note, negative change on the balance, and the month serial on the note.

### Denomination and print inks (category and data palette)
- **Denomination Orange, Red, Violet, Green, Gold, Blue**: the six denomination colours, used as category colours, spend-band segments and the guilloche's second ring family (green).
- **Print Teal, Magenta, Umber, Olive, Slate**: deeper inks for the long tail of categories. Print Slate is also the fallback for an uncategorised row.
- The category picker offers exactly these eleven (kCategoryPalette). Seeded categories use them: Food orange, Groceries green, Transport blue, Bills gold, Load & Internet teal, Shopping violet, Health red, Education umber, Entertainment olive, Personal Care magenta, Others slate; Salary green, Freelance blue.

### Neutral
- **Paper** (paper): scaffold, app bar, dialog and bottom-sheet ground.
- **Paper Deep** (paper-deep): NavigationBar ground and the surfaceContainer role.
- **Paper Lift** (paper-lift): cards, inputs, chips and the inside of category chips.
- **Note Ground** (note-ground): the balance note's cool tint, and the opaque backing behind the month serial.
- **Rule** (rule): hairline dividers, card and input borders, the unfilled ticks of the budget meter.
- **Indicator** (indicator): selected NavigationBar pill, selected chip, text selection, primaryContainer.
- **Outline** (outline): Material outline role only.

### Text-safe state colours
- **Income Green Text** (income-text): income amounts and positive change; 4.5:1 or better on paper.
- **Warn Gold Text** (warn-text): the 80% budget warning fill and "left" note on paper. On the ink stage the warning text uses Denomination Gold.

### Named Rules
**The Denomination Rule.** Colour other than ink means a category, a data series or a budget state. Never use a denomination colour as decoration on chrome.

**The Text-Safe Rule.** Raw denomination green and gold are fills and strokes. Text in those hues uses income-text and warn-text.

**The One Shell Rule.** There is one light scheme. A dark scheme does not exist yet; do not improvise per-screen dark styling outside the scan ink stage.

## Typography

**Display Font:** Noto Serif Display, variable weight, bundled at assets/fonts/NotoSerifDisplay.ttf under the SIL Open Font License (licence file alongside), with serif fallback.
**Body Font:** Roboto (Android system default) through the Material type scale.

**Character:** A high-contrast engraved serif speaks only for money and headings; plain Roboto does all the work of reading and tapping. The contrast is the point: figures look printed, UI text looks quiet.

### Hierarchy
- **Display / Headline / Title** (Noto Serif Display, 700 to 800, 52 down to 20sp): screen titles ("Insights"), section heads ("Recent"), the month heading on Insights, app bar and dialog titles (22sp, 700).
- **Figures** (Noto Serif Display through `figures()`, default weight 800, line-height 1.05, letter-spacing -0.2, tabular and lining numerals): the balance (46sp), the month total on Insights (40sp), the amount field on Add/Edit (36sp), the scan result total (20sp, 700), transaction amounts (16.5sp, 700).
- **Serial** (figures at 14sp, 700, letter-spacing 1.4, uppercase month): the month printed bottom-right of the note, in Note Red.
- **Body** (Roboto 15sp, 500): row titles. Subtitles at 12.5 to 13sp in ink-soft.
- **Label** (Roboto 15sp, 600 on buttons; 12sp on the NavigationBar, 600 when selected).

### Named Rules
**The Engraved Figures Rule.** Every displayed amount uses `figures()`, so numerals are tabular and lining and columns align. Signed amounts use a true minus (U+2212) or plus followed by a thin space, never a hyphen against the currency sign. Amounts format per currency (₱1,234.56, $1,234.56, ¥1,235, NT$1,235) through `context.money()`.

**The Two Voices Rule.** The display serif is for figures and headings only; never set body copy, buttons or labels in it.

## Layout

A single-column phone layout on Material scaffolds. Panels sit 16dp from each screen edge (the balance note, the action row, Insights blocks); list rows and the budget meter inset 20dp. Vertical rhythm steps through 4, 8, 12, 16 and 24dp; sections are separated by 24dp. Home reads top to bottom: balance note, budget meter, a three-button action row (Deposit outlined, Scan filled ink as an icon-only stadium at least 72dp wide, Withdraw outlined, 10dp gaps), "Recent" with View All, transaction rows, then 96dp of bottom space so the FAB never covers the last row. Large font scales are supported: the balance figure scales down inside its box rather than wrapping, and the decorative microprint is excluded from text scaling.

## Elevation & Depth

Flat. Surfaces sit at elevation 0 and separate by tone (paper, paper-deep, paper-lift, note-ground) and by 1 to 1.2dp ink or rule borders. Depth inside a surface is drawn: guilloche rings at low opacity, hatching at 15 to 35% alpha, an inner hairline frame inset 6dp on the note.

### Shadow Vocabulary
- **FAB** (Material elevation 2): the only shadowed element, kept from Material.

### Named Rules
**The Linework-Not-Shadow Rule.** Separate with an ink line, a rule or a tone step. Do not add soft card shadows or glows.

## Shapes

Small, document-like corners on printed panels and gentle stadiums on controls. The note uses 6dp outside and a 3dp inner frame; the spend band and receipt preview 4dp; cards, inputs and category chips 8dp (category chips are 20% of their size, 8dp at 40dp); dialogs 12dp; the scan result sheet 28dp at the top. Buttons and chips are stadiums. Borders are thin and inked: 1.2dp for printed panels and category chips, 1dp for rules and outlined buttons, 0.6dp for the note's inner frame, 1.5dp for a focused input.

## Components

### Buttons
- **Shape:** stadium, minimum height 52dp.
- **Filled:** ink ground, paper text, Roboto 15sp 600. Used for the primary action of a screen and the Scan action on Home.
- **Outlined:** 1dp ink stroke, ink text and icon (18dp). Deposit and Withdraw.
- **Text:** Hundred Blue, 14sp 600.
- **FAB:** Hundred Blue with white icon, Material elevation 2.

### Chips
- **Style:** paper-lift ground, 1dp rule stroke, ink 14sp text, stadium.
- **State:** selected fills with indicator.

### Cards / Containers
- **Corner Style:** 8dp.
- **Background:** paper-lift.
- **Shadow Strategy:** none (see Elevation & Depth).
- **Border:** 1dp rule.

### Inputs / Fields
- **Style:** filled paper-lift, 1dp rule border, 8dp radius.
- **Focus:** border shifts to ink at 1.5dp.

### Navigation
- **Style:** Material 3 NavigationBar, four tabs (Home, Activity, Insights, Profile), paper-deep ground, elevation 0, indicator pill in indicator colour, labels 12sp ink, 600 when selected. App bars are paper, elevation 0 including when scrolled, title in the display serif 22sp.

### Balance Note (signature)
The balance printed as a note: note-ground fill, 1.2dp ink border at 6dp radius, a guilloche rosette behind, an inner 0.6dp frame at 55% ink inset 6dp. Content from the top: a microprint line (wallet name and currency sign repeated, 5.5sp, 45% ink, unscaled, excluded from semantics), "Balance" label, the balance figure at 46sp, the change line with a north-east or south-east arrow in income-text or Note Red, then the wallet name bottom-left and the month serial bottom-right on an opaque note-ground backing so the rings never cut its serifs. The whole note reads as one semantic label.

### Guilloche Rosette (signature)
Two families of sine-modulated rings drawn at 0.7dp: Hundred Blue at 32% alpha around a centre at 80% across, Denomination Green at 24% around a second centre. Ring count follows the balance's digit count (8 plus 4 per digit, clamped 8 to 36), so a bigger balance prints denser linework. It draws itself in once when Home opens (1100ms, ease-out cubic) and appears complete when system animations are off.

### Budget Tick Rule (signature)
Spent of budget as microprint ticks every 4dp across a 14dp-tall rule: unfilled ticks are 1dp rule colour inset 3dp, filled ticks are 2dp full height. Fill is ink when safe, warn-text at 80%, Note Red when over, with an "over" or "left" note right-aligned above. Fill changes on the motion constant. Hidden when no budget is set. An on-dark variant serves the ink stage.

### Category Chip
A denomination chip: 40dp paper-lift tile, 8dp radius, 1.2dp border in the category colour, diagonal hatching in the category colour at 22% alpha, the Material icon at half size in the category colour. Leads every transaction row and every category line.

### Transaction Row
Material ListTile, 20dp horizontal inset: category chip, title in Roboto 15sp 500, subtitle "Category · MMM d, h:mm a" in ink-soft 12.5sp, signed amount in figures 16.5sp 700 (income-text for income, ink for spending).

### Spend Band
Insights' month split: a 36dp band, 1.2dp ink border, 4dp radius, one segment per category sized by amount, filled in the category colour at 85% with paper hatching at 35% alpha every 5dp. Category lines beneath carry the exact figures.

### Scan Ink Stage
The receipt scan flow inverts the shell: a full ink ground with paper text, paper-muted (78% paper) for secondary text, paper-faint (30% paper) strokes on translucent paper controls, and the receipt preview on paper at 4dp. The result rises as a paper bottom sheet with 28dp top corners, carrying an ink-ruled hatched receipt chip and the total in figures.

### Motion
One constant for state changes: 400ms, ease-out cubic (`kMotion`, `kMotionCurve`): budget tick fill and ink colour, category-limit bars, list arrivals, the scan result card, the Insights print reveal. Every primitive lives in `lib/ui/widgets/motion.dart`, and every one honours Android's Remove animations (`motionOff`): amounts change instantly, month steps crossfade without sliding, entrances appear in place.

Named signature exceptions:
- **Numbering-press roll** (focal): when the balance or a month total changes, only the changed digits roll up, the rightmost first and each column to its left ~45ms later; 700ms budget, settles to a plain Text. A change in digit count crossfades (250ms).
- **Guilloche draw-in**: 1100ms, once when Home opens.
- **Fade-through**: tab switches 260ms (from 96% scale); month steps slide 8% in the direction of travel, 300ms in / 200ms out, the old month cleared before the new one shows.
- **Stamp**: "Added to your expenses" presses in from 125% over 320ms, ease-out quart.
- **Scan**: reading line 1400ms loop (held still with animations removed), line reveal 600ms, stage crossfade 250ms.

Hidden tabs don't tick (`TickerMode`), and Home under a pushed route is muted, so entrances and rolls play when the person can see them.

## Do's and Don'ts

### Do:
- **Do** print every amount with `figures()`: tabular lining numerals, true minus with a thin space.
- **Do** keep colour meaningful: denomination colours for categories, data and budget state; ink and paper for everything else.
- **Do** use income-text and warn-text for green and gold text on paper.
- **Do** separate surfaces with 1 to 1.2dp ink or rule lines and paper tone steps.
- **Do** draw linework in code (guilloche, microprint, hatching, ticks) and keep it out of semantics.
- **Do** keep Material 3 navigation and controls and theme them through ColorScheme roles.
- **Do** use the 400ms ease-out cubic constant for state changes.

### Don't:
- **Don't** use real banknote imagery: no portraits, seals, central-bank marks or note layouts.
- **Don't** present the codename Salapi as the product name.
- **Don't** add soft card shadows, glows or gradient fills; the FAB keeps its Material elevation and nothing else gains one.
- **Don't** use white cards or a purple-gradient balance card.
- **Don't** set body copy, buttons or labels in the display serif.
- **Don't** ship raster art for linework; new linework is drawn in code.
- **Don't** improvise a dark theme per screen; the dark scheme is an open gap to design as a whole.
