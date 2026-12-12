import 'package:material_ui/material_ui.dart';

import '../../domain/insights.dart';
import '../../domain/money.dart';
import '../../theme.dart';

/// Spent of budget as a microprint rule: fine ticks that fill in the state's
/// colour. Hidden when there is no budget.
class BudgetBar extends StatelessWidget {
  const BudgetBar({
    super.key,
    required this.spent,
    required this.budget,
    this.label = 'Spent this month',
    this.onDark = false,
  });
  final int spent;
  final int? budget;
  final String label;

  /// For the scan screen's ink stage.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final level = budgetLevel(spent, budget);
    if (level == BudgetLevel.none) return const SizedBox.shrink();
    final (fill, note) = switch (level) {
      BudgetLevel.over => (kRed, '${formatPeso(spent - budget!)} over'),
      BudgetLevel.warning => (kWarnText, '${formatPeso(budget! - spent)} left'),
      _ => (onDark ? kPaper : kInk, null),
    };
    final ink = onDark ? kPaper : kInk;
    final soft = onDark ? kPaper.withValues(alpha: 0.75) : kInkSoft;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: soft, fontSize: 13),
                ),
              ),
              Text(
                '${formatPeso(spent)} of ${formatPeso(budget!)}',
                style: TextStyle(color: ink, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          if (note != null)
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                note,
                style: TextStyle(
                  color: level == BudgetLevel.warning
                      ? (onDark ? kGold : kWarnText)
                      : (onDark ? const Color(0xFFFF8A7A) : kRed),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          const SizedBox(height: 8),
          TweenAnimationBuilder<double>(
            tween: Tween(end: (spent / budget!).clamp(0.0, 1.0)),
            duration: kMotion,
            curve: kMotionCurve,
            builder: (_, v, _) => CustomPaint(
              size: const Size.fromHeight(14),
              painter: _TickRule(
                fraction: v,
                fill: fill,
                track: onDark ? kPaper.withValues(alpha: 0.25) : kRule,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TickRule extends CustomPainter {
  _TickRule({required this.fraction, required this.fill, required this.track});
  final double fraction;
  final Color fill, track;

  @override
  void paint(Canvas canvas, Size size) {
    final trackPaint = Paint()..color = track..strokeWidth = 1;
    final fillPaint = Paint()..color = fill..strokeWidth = 2;
    final edge = size.width * fraction;
    for (var x = 0.5; x < size.width; x += 4) {
      final on = x <= edge;
      canvas.drawLine(
        Offset(x, on ? 0 : 3),
        Offset(x, on ? size.height : size.height - 3),
        on ? fillPaint : trackPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_TickRule old) =>
      old.fraction != fraction || old.fill != fill || old.track != track;
}
