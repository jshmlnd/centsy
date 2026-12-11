import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../../data/providers.dart';
import '../../domain/insights.dart';
import '../../domain/money.dart';
import '../../theme.dart';
import '../widgets/category_icon.dart';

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

  void _shift(int months) => setState(() {
    _month = DateTime(_month.year, _month.month + months);
    _stream = _query();
  });

  @override
  Widget build(BuildContext context) {
    // Follow the calendar into a new month, unless the person moved away from it.
    ref.listen(currentMonthProvider, (prev, next) {
      if (_month == prev) {
        setState(() {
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
      body: StreamBuilder<MonthSummary>(
        stream: _stream,
        builder: (context, snap) {
          final s = snap.data;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Previous month',
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => _shift(-1),
                  ),
                  Text(
                    DateFormat('MMMM yyyy').format(_month),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  IconButton(
                    tooltip: 'Next month',
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => _shift(1),
                  ),
                ],
              ),
              if (s == null)
                const SizedBox.shrink()
              else if (s.totalSpent == 0)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    'Nothing spent in ${DateFormat('MMMM').format(_month)} yet.',
                    textAlign: TextAlign.center,
                  ),
                )
              else ...[
                const Center(
                  child: Text('Spent', style: TextStyle(color: Colors.black54)),
                ),
                Center(
                  child: Text(
                    formatPeso(s.totalSpent),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (s.changePct != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'vs $prevName: ${s.changePct! >= 0 ? '+' : '-'}${s.changePct!.abs().round()}%'
                      '${s.biggestJumpCategoryId == null ? '' : ' · biggest jump: ${cats[s.biggestJumpCategoryId]?.name ?? 'Other'}'}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.black54),
                    ),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 200,
                  child: PieChart(
                    PieChartData(
                      centerSpaceRadius: 60,
                      sectionsSpace: 2,
                      sections: [
                        for (final c in s.byCategory)
                          PieChartSectionData(
                            value: c.spent.toDouble(),
                            color: Color(
                              cats[c.categoryId]?.colorValue ?? 0xFF64748B,
                            ),
                            radius: 28,
                            showTitle: false,
                          ),
                      ],
                    ),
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
      BudgetLevel.warning => kAmber,
      _ => Color(category?.colorValue ?? 0xFF64748B),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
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
                    child: Text(
                      '⚠ over',
                      style: TextStyle(
                        color: kRed,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                Text(
                  spend.limit == null
                      ? formatPeso(spend.spent)
                      : '${formatPeso(spend.spent)} of ${formatPeso(spend.limit!)}',
                ),
              ],
            ),
            if (spend.limit != null && spend.limit! > 0) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (spend.spent / spend.limit!).clamp(0.0, 1.0),
                  minHeight: 6,
                  color: color,
                  backgroundColor: color.withValues(alpha: 0.15),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
