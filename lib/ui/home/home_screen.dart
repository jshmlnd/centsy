import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/wallet_brands.dart';
import '../../theme.dart';
import '../tour/tour_targets.dart';
import '../widgets/budget_bar.dart';
import '../widgets/guilloche.dart';
import '../widgets/motion.dart';
import '../widgets/txn_tile.dart';
import '../widgets/wallet_mark.dart';
import '../widgets/currency_scope.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    this.onViewAll,
    this.onDeposit,
    this.onWithdraw,
    this.onScan,
  });
  final VoidCallback? onViewAll;
  final VoidCallback? onDeposit;
  final VoidCallback? onWithdraw;
  final VoidCallback? onScan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentTxnsProvider).value ?? const [];
    final cats = ref.watch(categoryMapProvider).value ?? const {};
    final thisMonth = ref.watch(thisMonthBudgetProvider);
    final (spent, budget) = thisMonth.value ?? (0, null);
    final income = ref.watch(thisMonthIncomeProvider).value ?? 0;
    final tour = ref.watch(tourTargetsProvider);
    final name = ref.watch(settingProvider('displayName')).value ?? 'My Wallet';
    // Set in onboarding (Cash, a digital bank or wallet, or a bank card).
    final wallet = ref.watch(settingProvider('walletName')).value ?? 'Cash';
    final kind = WalletKind.fromName(
      ref.watch(settingProvider('walletKind')).value,
    );
    final brand = brandById(ref.watch(settingProvider('walletBrand')).value);

    // The note shows what's left of this month's money: the budget (which
    // already includes income), or just the income when no budget is set.
    // Not until the budget has loaded, or the income figure flashes first.
    final funds = budget ?? (thisMonth.hasValue && income > 0 ? income : null);
    final left = funds == null ? null : funds - spent;
    // Income minus spending, as a share of the budget you set, or of the
    // income when you set none.
    final base = budget == null ? income : budget - income;
    final change =
        left != null && left >= 0 && base > 0 && (income > 0 || spent > 0)
        ? (income - spent) / base
        : null;
    final source = budget == null ? 'income' : 'budget';
    final caption = switch (left) {
      null => 'spent this month · no budget set',
      < 0 => 'over your ${context.money(funds!)} $source',
      _ => 'left of your ${context.money(funds!)} $source',
    };

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: ListView(
          controller: tour.homeScroll,
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 12),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: KeyedSubtree(
                key: tour.card,
                child: _BalanceNote(
                  amount: left ?? spent,
                  over: left != null && left < 0,
                  caption: caption,
                  change: change,
                  wallet: wallet,
                  kind: kind,
                  brand: brand,
                  name: name,
                  month: DateFormat('MMM yyyy')
                      .format(ref.watch(currentMonthProvider))
                      .toUpperCase(),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: KeyedSubtree(
                key: tour.budget,
                child: BudgetBar(spent: spent, budget: budget),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                key: tour.money,
                children: [
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.north_east,
                      label: 'Income',
                      onTap: onDeposit,
                    ),
                  ),
                  const SizedBox(width: 10),
                  _ActionButton(
                    key: tour.scan,
                    icon: Icons.document_scanner_outlined,
                    label: null,
                    onTap: onScan,
                    tooltip: 'Scan',
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.south_east,
                      label: 'Expense',
                      onTap: onWithdraw,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 8, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Recent',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  TextButton(
                    onPressed: onViewAll,
                    child: const Text('View All'),
                  ),
                ],
              ),
            ),
            if (recent.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No transactions yet. Tap + to add one, or scan a receipt.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: kInkSoft),
                ),
              ),
            for (final t in recent)
              Arrival(
                key: ValueKey(t.id),
                fresh: isFresh(t),
                child: TxnTile(txn: t, category: cats[t.categoryId]),
              ),
            const SizedBox(height: 96),
          ],
        ),
      ),
    );
  }
}

/// The balance printed as a note: ink frame, guilloche rosette, engraved figure.
class _BalanceNote extends StatelessWidget {
  const _BalanceNote({
    required this.amount,
    required this.over,
    required this.caption,
    required this.change,
    required this.wallet,
    required this.kind,
    required this.brand,
    required this.name,
    required this.month,
  });
  final int amount;
  final bool over;
  final String caption;
  final double? change;
  final String wallet;
  final WalletKind kind;
  final WalletBrand? brand;
  final String name;
  final String month;

  @override
  Widget build(BuildContext context) {
    final percent = change == null ? null : _signedPercent(change!);
    return Semantics(
      container: true,
      label: '$wallet: ${context.money(amount)} ${percent ?? caption}',
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: kNoteGround,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: kInk, width: 1.2),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(child: Guilloche(rings: guillocheRings(amount))),
            Positioned.fill(
              child: Container(
                margin: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: kInk.withValues(alpha: 0.55),
                    width: 0.6,
                  ),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Microprint(wallet),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      WalletMark(kind: kind, brand: brand, size: 22),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          wallet,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: kInkSoft,
                            fontSize: 13,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: RollingFigure(
                      context.money(amount),
                      style: figures(46, color: over ? kRed : kInk),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (percent == null)
                    Text(
                      caption,
                      style: TextStyle(
                        color: over ? kRed : kInkSoft,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  else
                    _ChangeIndicator(change: change!, label: percent),
                  const SizedBox(height: 28),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: kInk,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      // An opaque backing so the rosette doesn't eat the thin serifs.
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        color: kNoteGround,
                        child: Text(
                          month,
                          style: figures(
                            14,
                            weight: 700,
                            color: kRed,
                          ).copyWith(letterSpacing: 1.4),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _signedPercent(double change) {
  final sign = change > 0
      ? '+'
      : change < 0
      ? '-'
      : '';
  return '$sign${(change.abs() * 100).toStringAsFixed(2)}% this month';
}

class _ChangeIndicator extends StatelessWidget {
  const _ChangeIndicator({required this.change, required this.label});

  final double change;
  final String label;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = change > 0
        ? (kIncomeText, Icons.north_east)
        : change < 0
        ? (kRed, Icons.south_east)
        : (kInkSoft, Icons.east);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        border: Border.all(color: color.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A line of repeated microtext along the top of the note.
class _Microprint extends StatelessWidget {
  const _Microprint(this.name);
  final String name;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Text(
        List.filled(
          16,
          '${name.toUpperCase()} · ${context.currency.symbol} ·',
        ).join(' '),
        maxLines: 1,
        overflow: TextOverflow.clip,
        softWrap: false,
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: 5.5,
          letterSpacing: 0.8,
          color: kInk.withValues(alpha: 0.45),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.tooltip,
  });
  final IconData icon;
  final String? label;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    if (label == null) {
      final button = FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          minimumSize: const Size(72, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20),
        ),
        child: Icon(icon, size: 22),
      );
      return tooltip == null
          ? button
          : Tooltip(message: tooltip!, child: button);
    }
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label!),
    );
  }
}
