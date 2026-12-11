import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/insights.dart';
import '../../domain/money.dart';
import '../../theme.dart';
import '../widgets/budget_bar.dart';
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
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: kGradient,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(32),
                ),
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                MediaQuery.paddingOf(context).top + 24,
                20,
                24,
              ),
              child: Column(
                children: [
                  const Text(
                    'Balance',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    child: Text(
                      formatPeso(balance),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 48,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          up ? Icons.north_east : Icons.south_east,
                          key: Key(up ? 'change_up' : 'change_down'),
                          size: 16,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          change,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  _WalletCard(name: name),
                ],
              ),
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: BudgetBar(spent: spent, budget: budget),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 0),
              child: Row(
                children: [
                  const Text(
                    'Recent Transactions',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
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
                  'No transactions yet. Tap + to add one.',
                  textAlign: TextAlign.center,
                ),
              ),
            for (final t in recent)
              TxnTile(txn: t, category: cats[t.categoryId]),
            const SizedBox(height: 96),
          ],
        ),
      ),
    );
  }
}

class _WalletCard extends StatelessWidget {
  const _WalletCard({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.28),
            Colors.white.withValues(alpha: 0.12),
          ],
        ),
        border: Border.all(color: Colors.white30),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          const Icon(
            Icons.account_balance_wallet_outlined,
            color: Colors.white,
            size: 32,
          ),
        ],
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
    final child = Material(
      color: Colors.white,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20),
              if (label != null) ...[
                const SizedBox(width: 8),
                Text(
                  label!,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return tooltip == null ? child : Tooltip(message: tooltip!, child: child);
  }
}
