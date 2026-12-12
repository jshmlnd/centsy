import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme.dart';
import '../../data/db.dart';
import '../../data/providers.dart';
import '../../domain/money.dart';
import '../edit_txn/edit_txn_screen.dart';
import '../widgets/motion.dart';
import '../widgets/txn_tile.dart';
import '../widgets/currency_scope.dart';

String dayLabel(DateTime d, DateTime now) {
  final day = DateTime(d.year, d.month, d.day);
  final today = DateTime(now.year, now.month, now.day);
  if (day == today) return 'Today';
  if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
  return DateFormat('MMM d, yyyy').format(d);
}

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  final _search = TextEditingController();
  late DateTime? _month = ref.read(currentMonthProvider); // null = all time
  TxnType? _type;
  int _dir = 0;
  String? _categoryId;
  late Stream<List<Txn>> _stream = _query();

  Stream<List<Txn>> _query() => ref
      .read(dbProvider)
      .watchTxns(
        search: _search.text,
        categoryId: _categoryId,
        type: _type,
        month: _month == null ? null : monthKey(_month!),
      );

  void _update(VoidCallback change) => setState(() {
    change();
    _stream = _query();
  });

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(Txn t) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => EditTxnScreen(existing: t)));

  void _showReceipt(String path) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Receipt')),
        body: InteractiveViewer(child: Center(child: Image.file(File(path)))),
      ),
    ),
  );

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
    final cats = ref.watch(categoryMapProvider).value ?? const {};
    final month = _month;
    return Scaffold(
      appBar: AppBar(title: const Text('Activity')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search transactions',
              ),
              onChanged: (_) => _update(() {}),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                if (month != null) ...[
                  IconButton(
                    tooltip: 'Previous month',
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => _update(() {
                      _dir = -1;
                      _month = DateTime(month.year, month.month - 1);
                    }),
                  ),
                  Text(DateFormat('MMMM yyyy').format(month)),
                  IconButton(
                    tooltip: 'Next month',
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => _update(() {
                      _dir = 1;
                      _month = DateTime(month.year, month.month + 1);
                    }),
                  ),
                ],
                ChoiceChip(
                  label: const Text('All time'),
                  selected: month == null,
                  onSelected: (on) => _update(() {
                    _dir = 0;
                    _month = on ? null : ref.read(currentMonthProvider);
                  }),
                ),
                const SizedBox(width: 8),
                for (final (label, type) in [
                  ('All', null),
                  ('Income', TxnType.income),
                  ('Expense', TxnType.expense),
                ]) ...[
                  ChoiceChip(
                    label: Text(label),
                    selected: _type == type,
                    onSelected: (_) => _update(() => _type = type),
                  ),
                  const SizedBox(width: 8),
                ],
                DropdownButton<String?>(
                  value: _categoryId,
                  hint: const Text('All categories'),
                  underline: const SizedBox.shrink(),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('All categories'),
                    ),
                    for (final c in cats.values.where((c) => !c.archived))
                      DropdownMenuItem(
                        value: c.id,
                        child: Text(
                          '${c.name}${c.type == TxnType.income ? ' (income)' : ''}',
                        ),
                      ),
                  ],
                  onChanged: (id) => _update(() => _categoryId = id),
                ),
              ],
            ),
          ),
          Expanded(
            child: ShiftSwitcher(
              direction: _dir,
              child: StreamBuilder<List<Txn>>(
                key: ValueKey(_month),
                stream: _stream,
                builder: (context, snap) {
                  final txns = snap.data;
                  if (txns == null) return const SizedBox.shrink();
                  if (txns.isEmpty) {
                    return const Center(
                      child: Text('No transactions yet. Tap + to add one.'),
                    );
                  }
                  final now = DateTime.now();
                  final groups = <String, List<Txn>>{};
                  for (final t in txns) {
                    groups
                        .putIfAbsent(dayLabel(t.occurredAt, now), () => [])
                        .add(t);
                  }
                  return ListView(
                    padding: const EdgeInsets.only(bottom: 96),
                    children: [
                      for (final MapEntry(key: day, value: list)
                          in groups.entries) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                          child: Row(
                            children: [
                              Text(
                                day,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                context.money(
                                  list.fold(
                                    0,
                                    (a, t) =>
                                        a +
                                        (t.type == TxnType.income
                                            ? t.amountCentavos
                                            : -t.amountCentavos),
                                  ),
                                ),
                                style: const TextStyle(color: kInkSoft),
                              ),
                            ],
                          ),
                        ),
                        for (final t in list)
                          Arrival(
                            key: ValueKey(t.id),
                            fresh: isFresh(t),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TxnTile(
                                    txn: t,
                                    category: cats[t.categoryId],
                                    onTap: () => _open(t),
                                  ),
                                ),
                                if (t.receiptPath != null)
                                  IconButton(
                                    tooltip: 'View receipt',
                                    icon: const Icon(Icons.receipt_outlined),
                                    onPressed: () =>
                                        _showReceipt(t.receiptPath!),
                                  ),
                              ],
                            ),
                          ),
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
