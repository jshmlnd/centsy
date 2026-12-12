import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/insights.dart';
import '../../domain/money.dart';
import '../../theme.dart';
import '../widgets/budget_bar.dart';
import '../widgets/guilloche.dart';
import '../widgets/motion.dart';
import '../widgets/txn_tile.dart';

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
    final balance = ref.watch(balanceProvider).value ?? 0;
    final start = ref.watch(monthStartBalanceProvider).value ?? 0;
    final recent = ref.watch(recentTxnsProvider).value ?? const [];
    final cats = ref.watch(categoryMapProvider).value ?? const {};
    final (spent, budget) =
        ref.watch(thisMonthBudgetProvider).value ?? (0, null);
    final name = ref.watch(settingProvider('displayName')).value ?? 'My Wallet';

    final pct = balanceChangePct(
      balanceNow: balance,
      balanceAtMonthStart: start,
    );
    final net = balance - start;
    final up = net >= 0;
    // No % in a wallet's first month: the start balance is ₱0, so show pesos.
    final change = pct != null
        ? '${pct.abs().toStringAsFixed(2)}% this month'
        : '${formatPeso(net.abs())} this month';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: ListView(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 12),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _BalanceNote(
                balance: balance,
                change: change,
                up: up,
                name: name,
                month: DateFormat('MMM yyyy')
                    .format(ref.watch(currentMonthProvider))
                    .toUpperCase(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: BudgetBar(spent: spent, budget: budget),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.north_east,
                      label: 'Deposit',
                      onTap: onDeposit,
                    ),
                  ),
                  const SizedBox(width: 10),
                  _ActionButton(
                    icon: Icons.document_scanner_outlined,
                    label: null,
                    onTap: onScan,
                    tooltip: 'Scan',
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.south_east,
                      label: 'Withdraw',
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
                  Text('Recent', style: Theme.of(context).textTheme.titleLarge),
                  const Spacer(),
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
    required this.balance,
    required this.change,
    required this.up,
    required this.name,
    required this.month,
  });
  final int balance;
  final String change;
  final bool up;
  final String name;
  final String month;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Balance ${formatPeso(balance)}, ${up ? 'up' : 'down'} $change',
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
            Positioned.fill(child: Guilloche(rings: guillocheRings(balance))),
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
                  _Microprint(name),
                  const SizedBox(height: 14),
                  const Text(
                    'Balance',
                    style: TextStyle(
                      color: kInkSoft,
                      fontSize: 13,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: RollingFigure(
                      formatPeso(balance),
                      style: figures(46, color: kInk),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        up ? Icons.north_east : Icons.south_east,
                        key: Key(up ? 'change_up' : 'change_down'),
                        size: 16,
                        color: up ? kIncomeText : kRed,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          change,
                          style: TextStyle(
                            color: up ? kIncomeText : kRed,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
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

/// A line of repeated microtext along the top of the note.
class _Microprint extends StatelessWidget {
  const _Microprint(this.name);
  final String name;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Text(
        List.filled(16, '${name.toUpperCase()} · ₱ ·').join(' '),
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
