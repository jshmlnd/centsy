import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../data/db.dart';
import '../data/providers.dart';
import '../ui/widgets/budget_bar.dart';
import '../ui/widgets/motion.dart';
import '../ui/widgets/txn_tile.dart';

/// Shown after a scan is saved. Tapping anywhere closes the scanner.
class AddedConfirmation extends ConsumerWidget {
  const AddedConfirmation({super.key, required this.txn});
  final Txn txn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoryMapProvider).value ?? const {};
    final (spent, budget) =
        ref.watch(thisMonthBudgetProvider).value ?? (0, null);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).maybePop(),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const StampIn(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle, color: kGreen),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Added to your expenses',
                        style: TextStyle(
                          color: kPaper,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: TxnTile(txn: txn, category: cats[txn.categoryId]),
              ),
              BudgetBar(spent: spent, budget: budget, onDark: true),
              const SizedBox(height: 16),
              const Text(
                'Tap anywhere to finish',
                style: TextStyle(color: kPaperMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
