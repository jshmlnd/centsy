import 'package:material_ui/material_ui.dart';

import '../../domain/insights.dart';
import '../../domain/money.dart';
import '../../theme.dart';

class BudgetBar extends StatelessWidget {
  const BudgetBar({
    super.key,
    required this.spent,
    required this.budget,
    this.label = 'Spent this month',
  });
  final int spent;
  final int? budget;
  final String label;

  @override
  Widget build(BuildContext context) {
    final level = budgetLevel(spent, budget);
    if (level == BudgetLevel.none) return const SizedBox.shrink();
    final color = switch (level) {
      BudgetLevel.over => kRed,
      BudgetLevel.warning => kAmber,
      _ => kPurple,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(label, style: const TextStyle(color: Colors.black54)),
                const Spacer(),
                Text(
                  '${formatPeso(spent)} of ${formatPeso(budget!)}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (spent / budget!).clamp(0.0, 1.0),
                minHeight: 8,
                color: color,
                backgroundColor: color.withValues(alpha: 0.15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
