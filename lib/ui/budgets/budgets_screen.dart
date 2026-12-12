import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../../data/providers.dart';
import '../../domain/money.dart';
import '../../platform/notifications.dart';
import '../widgets/category_icon.dart';
import '../widgets/currency_scope.dart';

class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key});

  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  final _month = monthKey(DateTime.now());

  /// Key null = overall budget.
  final _fields = <String?, TextEditingController>{};
  List<TxnCategory> _cats = const [];
  bool _thisMonthOnly = false;
  bool _loaded = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final currency = CurrencyScope.read(context);
    final db = ref.read(dbProvider);
    final cats = await db.watchCategories(type: TxnType.expense).first;
    String text(int? c) => c == null ? '' : inputFromMinor(c, currency);
    _fields[null] = TextEditingController(
      text: text(await db.effectiveBudget(_month)),
    );
    for (final c in cats) {
      _fields[c.id] = TextEditingController(
        text: text(await db.effectiveBudget(_month, categoryId: c.id)),
      );
    }
    // Fields show this month's one-off values, so saving must keep them one-off.
    final monthOnly = await db.hasMonthBudgets(_month);
    if (mounted) {
      setState(() {
        _thisMonthOnly = monthOnly;
        _cats = cats;
        _loaded = true;
      });
    }
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool _invalid(TextEditingController c) =>
      c.text.trim().isNotEmpty && parseMoney(c.text, context.currency) == null;
  bool get _canSave => _loaded && !_saving && !_fields.values.any(_invalid);

  Future<void> _save() async {
    setState(() => _saving = true);
    final currency = context.currency;
    final db = ref.read(dbProvider);
    final scope = _thisMonthOnly ? _month : 'default';
    var anySet = false;
    for (final MapEntry(key: cat, value: c) in _fields.entries) {
      final amount = c.text.trim().isEmpty
          ? null
          : parseMoney(c.text, currency);
      anySet |= amount != null;
      await db.setBudget(month: scope, categoryId: cat, amountCentavos: amount);
      // An every-month budget replaces any one-off override for this month.
      if (scope == 'default') {
        await db.setBudget(
          month: _month,
          categoryId: cat,
          amountCentavos: null,
        );
      }
    }
    if (anySet && await db.getSetting('notificationsAsked') == null) {
      await db.setSetting('notificationsAsked', 'yes');
      await ref.read(alertNotifierProvider).requestPermission();
    }
    if (mounted) Navigator.of(context).maybePop();
  }

  Widget _field(String? key, String label, Widget leading) {
    final c = _fields[key]!;
    return ListTile(
      leading: leading,
      title: Text(label),
      trailing: SizedBox(
        width: 140,
        child: TextField(
          key: Key('budget_${key ?? 'all'}'),
          controller: c,
          textAlign: TextAlign.end,
          keyboardType: TextInputType.numberWithOptions(
            decimal: context.currency.decimals > 0,
          ),
          decoration: InputDecoration(
            prefixText: '${context.currency.symbol} ',
            hintText: 'No limit',
            errorText: _invalid(c) ? 'Invalid' : null,
          ),
          onChanged: (_) => setState(() {}),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Budgets')),
      body: !_loaded
          ? const SizedBox.shrink()
          : ListView(
              children: [
                _field(
                  null,
                  'Monthly budget',
                  const Icon(Icons.account_balance_wallet_outlined),
                ),
                SwitchListTile(
                  title: const Text('This month only'),
                  subtitle: Text(
                    _thisMonthOnly
                        ? 'Applies to this month only'
                        : 'Applies every month',
                  ),
                  value: _thisMonthOnly,
                  onChanged: (v) => setState(() => _thisMonthOnly = v),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Text(
                    'Category limits (optional)',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                for (final c in _cats)
                  _field(c.id, c.name, CategoryIcon(c, size: 32)),
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(
            key: const Key('save'),
            onPressed: _canSave ? _save : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: const Text('Save'),
          ),
        ),
      ),
    );
  }
}
