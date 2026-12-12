import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../data/db.dart';
import '../../data/providers.dart';
import '../../domain/budget_alerts.dart';
import '../../domain/money.dart';
import '../../platform/notifications.dart';
import '../../scan/receipt_parser.dart';
import '../../scan/receipt_store.dart';
import '../../theme.dart';
import '../widgets/category_picker.dart';
import '../widgets/currency_scope.dart';

class EditTxnScreen extends ConsumerStatefulWidget {
  const EditTxnScreen({
    super.key,
    this.type = TxnType.expense,
    this.existing,
    this.prefill,
    this.receiptPath,
  });
  final TxnType type;
  final Txn? existing;

  /// From a scan: fills the fields of a new expense.
  final ParsedReceipt? prefill;

  /// From a scan: photo to keep with the new transaction.
  final String? receiptPath;

  @override
  ConsumerState<EditTxnScreen> createState() => _EditTxnScreenState();
}

class _EditTxnScreenState extends ConsumerState<EditTxnScreen> {
  late TxnType _type = widget.existing?.type ?? widget.type;
  late final _amount = TextEditingController(
    text: switch (widget.existing?.amountCentavos ??
        widget.prefill?.totalCentavos) {
      final c? => inputFromMinor(c, CurrencyScope.read(context)),
      null => '',
    },
  );
  late final _title = TextEditingController(
    text: widget.existing?.title ?? widget.prefill?.merchant ?? '',
  );
  late final _note = TextEditingController(text: widget.existing?.note ?? '');
  late String? _categoryId =
      widget.existing?.categoryId ?? widget.prefill?.categoryId;
  late DateTime _when =
      widget.existing?.occurredAt ?? widget.prefill?.date ?? DateTime.now();
  bool _saving = false;

  int? get _parsed => parseMoney(_amount.text, context.currency);
  bool get _canSave => !_saving && _parsed != null && _categoryId != null;

  @override
  void dispose() {
    _amount.dispose();
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _when,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_when),
    );
    setState(
      () => _when = DateTime(
        d.year,
        d.month,
        d.day,
        t?.hour ?? _when.hour,
        t?.minute ?? _when.minute,
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final db = ref.read(dbProvider);
    final cats = ref.read(categoryMapProvider).value ?? const {};
    final now = DateTime.now();
    final title = _title.text.trim().isEmpty
        ? (cats[_categoryId]?.name ?? 'Expense')
        : _title.text.trim();
    final note = _note.text.trim().isEmpty ? null : _note.text.trim();
    final id = widget.existing?.id ?? const Uuid().v4();
    final items = widget.prefill?.items ?? const [];
    String? receipt;
    if (widget.existing == null && widget.receiptPath != null) {
      try {
        receipt = await ref
            .read(receiptStoreProvider)
            .keep(widget.receiptPath!, id);
      } catch (_) {
        // The expense matters more than the photo; save without it.
      }
    }
    final base =
        widget.existing ??
        Txn(
          id: id,
          receiptPath: receipt,
          itemsJson: items.isEmpty
              ? null
              : jsonEncode([for (final i in items) i.toJson()]),
          ownerId: 'local',
          type: _type,
          amountCentavos: 0,
          categoryId: _categoryId!,
          title: title,
          occurredAt: _when,
          createdAt: now,
          updatedAt: now,
          deleted: false,
        );
    final txn = base.copyWith(
      type: _type,
      amountCentavos: _parsed!,
      categoryId: _categoryId!,
      title: title,
      note: Value(note),
      occurredAt: _when,
    );
    try {
      await db.saveTxn(txn);
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't save. Please try again.")),
        );
      }
      return;
    }
    // Alerts only for spending in the current month; an edit counts only the increase.
    final old = widget.existing;
    final added =
        txn.amountCentavos -
        (old != null &&
                old.type == TxnType.expense &&
                monthKey(old.occurredAt) == monthKey(txn.occurredAt)
            ? old.amountCentavos
            : 0);
    if (txn.type == TxnType.expense &&
        monthKey(txn.occurredAt) == monthKey(now)) {
      await checkBudgetAlerts(
        db,
        ref.read(alertNotifierProvider),
        month: monthKey(txn.occurredAt),
        categoryId: txn.categoryId,
        addedCentavos: added,
      );
    }
    if (mounted) Navigator.of(context).maybePop(txn);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete this transaction?'),
        content: const Text('It will be removed from your history and totals.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(dbProvider).deleteTxn(widget.existing!.id);
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final showError = _amount.text.isNotEmpty && _parsed == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing != null
              ? 'Edit transaction'
              : _type == TxnType.income
              ? 'New income'
              : 'New expense',
        ),
        actions: [
          if (widget.existing != null)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SegmentedButton<TxnType>(
            segments: const [
              ButtonSegment(value: TxnType.expense, label: Text('Expense')),
              ButtonSegment(value: TxnType.income, label: Text('Income')),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() {
              _type = s.first;
              _categoryId = null;
            }),
          ),
          const SizedBox(height: 20),
          TextField(
            key: const Key('amount'),
            controller: _amount,
            autofocus: widget.existing == null,
            keyboardType: TextInputType.numberWithOptions(
              decimal: context.currency.decimals > 0,
            ),
            style: figures(36, color: kInk),
            decoration: InputDecoration(
              prefixText: '${context.currency.symbol} ',
              prefixStyle: figures(36, color: kInkSoft),
              hintText: context.currency.decimals > 0 ? '0.00' : '0',
              errorText: showError ? moneyError(context.currency) : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const Key('title'),
            controller: _title,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Title or shop (optional)',
            ),
          ),
          const SizedBox(height: 20),
          Text('Category', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          CategoryPicker(
            type: _type,
            selectedId: _categoryId,
            onSelected: (id) => setState(() => _categoryId = id),
          ),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event),
            title: Text(DateFormat('EEE, MMM d, yyyy · h:mm a').format(_when)),
            onTap: _pickDate,
          ),
          TextField(
            controller: _note,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Note (optional)'),
          ),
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
