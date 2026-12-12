import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../../data/providers.dart';
import '../../domain/insights.dart';
import '../../domain/money.dart';
import '../../theme.dart';
import '../widgets/category_icon.dart';
import '../widgets/guilloche.dart';
import '../widgets/motion.dart';
import '../widgets/currency_scope.dart';

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  late DateTime _month = ref.read(currentMonthProvider);
  late Stream<MonthSummary> _stream = _query();

  Stream<MonthSummary> _query() {
    final db = ref.read(dbProvider);
    final key = monthKey(_month);
    final prevKey = monthKey(DateTime(_month.year, _month.month - 1));
    return db.watchTxns(month: key).asyncMap((txns) async {
      final cats = await db
          .watchCategories(type: TxnType.expense, includeArchived: true)
          .first;
      final limits = <String, int>{};
      for (final c in cats) {
        final l = await db.effectiveBudget(key, categoryId: c.id);
        if (l != null) limits[c.id] = l;
      }
      return summarizeMonth(
        month: txns,
        previousMonth: await db.txnsInMonth(prevKey),
        categoryLimits: limits,
      );
    });
  }

  int _dir = 0;

  void _shift(int months) => setState(() {
    _dir = months.sign;
    _month = DateTime(_month.year, _month.month + months);
    _stream = _query();
  });

  @override
  Widget build(BuildContext context) {
    // Follow the calendar into a new month, unless the person moved away from it.
    ref.listen(currentMonthProvider, (prev, next) {
      if (_month == prev) {
        setState(() {
          _dir = 1;
          _month = next;
          _stream = _query();
        });
      }
    });
    // Budget edits change the limits shown.
    ref.listen(
      budgetChangesProvider,
      (_, _) => setState(() => _stream = _query()),
    );
    final cats = ref.watch(categoryMapProvider).value ?? const {};
    final prevName = DateFormat('MMMM')
        .format(DateTime(_month.year, _month.month - 1));

    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _shift(-1),
                ),
                Text(
                  DateFormat('MMMM yyyy').format(_month),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                IconButton(
                  tooltip: 'Next month',
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => _shift(1),
                ),
              ],
            ),
          ),
          Expanded(
            child: ShiftSwitcher(
              direction: _dir,
              child: StreamBuilder<MonthSummary>(
                key: ValueKey(_month),
                stream: _stream,
                builder: (context, snap) {
                  final s = snap.data;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                    children: [
                      if (s == null)
                        const SizedBox.shrink()
                      else if (s.totalSpent == 0)
                        Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                            'Nothing spent in ${DateFormat('MMMM').format(_month)} yet.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: kInkSoft),
                          ),
                        )
                      else ...[
                        const Center(
                          child: Text(
                            'Spent',
                            style: TextStyle(color: kInkSoft),
                          ),
                        ),
                        Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: RollingFigure(
                              context.money(s.totalSpent),
                              style: figures(40),
                            ),
                          ),
                        ),
                        if (s.changePct != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'vs $prevName: ${s.changePct! >= 0 ? '+' : '−'}${s.changePct!.abs().round()}%'
                              '${s.biggestJumpCategoryId == null ? '' : ' · biggest jump: ${cats[s.biggestJumpCategoryId]?.name ?? 'Other'}'}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: kInkSoft),
                            ),
                          ),
                        const SizedBox(height: 16),
                        const SizedBox(height: 20),
                        PrintReveal(
                          child: _SpendBand(
                            parts: [
                              for (final c in s.byCategory)
                                (
                                  c.spent,
                                  Color(
                                    cats[c.categoryId]?.colorValue ??
                                        0xFF5B6474,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        for (final c in s.byCategory)
                          _CategoryRow(spend: c, category: cats[c.categoryId]),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.spend, required this.category});
  final CategorySpend spend;
  final TxnCategory? category;

  @override
  Widget build(BuildContext context) {
    final level = budgetLevel(spend.spent, spend.limit);
    final color = switch (level) {
      BudgetLevel.over => kRed,
      BudgetLevel.warning => kGold,
      _ => Color(category?.colorValue ?? 0xFF5B6474),
    };
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: kRule)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Column(
          children: [
            Row(
              children: [
                CategoryIcon(category, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    category?.name ?? 'Other',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (spend.over)
                  const Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.error_outline, size: 16, color: kRed),
                        SizedBox(width: 3),
                        Text(
                          'Over',
                          style: TextStyle(
                            color: kRed,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                Text(
                  spend.limit == null
                      ? context.money(spend.spent)
                      : '${context.money(spend.spent)} of ${context.money(spend.limit!)}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            if (spend.limit != null && spend.limit! > 0) ...[
              const SizedBox(height: 8),
              TweenAnimationBuilder<double>(
                tween: Tween(end: (spend.spent / spend.limit!).clamp(0.0, 1.0)),
                duration: motionOff(context) ? Duration.zero : kMotion,
                curve: kMotionCurve,
                builder: (_, v, _) => LinearProgressIndicator(
                  value: v,
                  minHeight: 4,
                  color: color,
                  backgroundColor: kRule,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Where the month went: one ink-ruled band, hatched segments in category colours.
class _SpendBand extends StatelessWidget {
  const _SpendBand({required this.parts});
  final List<(int, Color)> parts;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          border: Border.all(color: kInk, width: 1.2),
          borderRadius: BorderRadius.circular(4),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (amount, color) in parts)
              Expanded(
                // Flex is whole centavos, scaled down to stay inside int range.
                flex: (amount ~/ 100).clamp(1, 1 << 30),
                child: Container(
                  color: color.withValues(alpha: 0.85),
                  child: CustomPaint(
                    painter: HatchPainter(
                      kPaper.withValues(alpha: 0.35),
                      gap: 5,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
