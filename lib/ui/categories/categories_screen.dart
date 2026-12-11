import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../data/db.dart';
import '../../data/providers.dart';
import '../widgets/category_icon.dart';

const _palette = [
  0xFFF97316, 0xFF22C55E, 0xFF3B82F6, 0xFFEAB308, 0xFF06B6D4, //
  0xFFEC4899, 0xFFEF4444, 0xFF8B5CF6, 0xFF14B8A6, 0xFF64748B,
];

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  TxnType _type = TxnType.expense;

  Future<void> _edit(TxnCategory? existing, List<TxnCategory> all) async {
    final result = await showDialog<TxnCategory>(
      context: context,
      builder: (_) => _CategoryDialog(
        existing: existing,
        type: _type,
        nextSortOrder: all.length,
      ),
    );
    if (result != null) await ref.read(dbProvider).saveCategory(result);
  }

  Future<void> _archive(TxnCategory c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Archive ${c.name}?'),
        content: const Text(
          "It won't appear when adding transactions. Past transactions keep it.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(dbProvider).archiveCategory(c.id);
  }

  @override
  Widget build(BuildContext context) {
    final all =
        (ref.watch(categoryMapProvider).value ?? const {}).values.toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final ofType = all.where((c) => c.type == _type);
    final active = ofType.where((c) => !c.archived).toList();
    final archived = ofType.where((c) => c.archived).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        actions: [
          IconButton(
            tooltip: 'Add category',
            icon: const Icon(Icons.add),
            onPressed: () => _edit(null, all),
          ),
        ],
      ),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SegmentedButton<TxnType>(
              segments: const [
                ButtonSegment(value: TxnType.expense, label: Text('Expense')),
                ButtonSegment(value: TxnType.income, label: Text('Income')),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
          ),
          for (final c in active)
            ListTile(
              leading: CategoryIcon(c),
              title: Text(c.name),
              onTap: () => _edit(c, all),
              trailing: IconButton(
                tooltip: 'Archive ${c.name}',
                icon: const Icon(Icons.archive_outlined),
                onPressed: () => _archive(c),
              ),
            ),
          if (archived.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 24, 16, 4),
              child: Text(
                'Archived',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            for (final c in archived)
              ListTile(
                leading: CategoryIcon(c),
                title: Text(
                  c.name,
                  style: const TextStyle(color: Colors.black54),
                ),
                trailing: TextButton(
                  onPressed: () => ref
                      .read(dbProvider)
                      .saveCategory(c.copyWith(archived: false)),
                  child: const Text('Restore'),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({
    required this.existing,
    required this.type,
    required this.nextSortOrder,
  });
  final TxnCategory? existing;
  final TxnType type;
  final int nextSortOrder;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late String _icon = widget.existing?.icon ?? 'more_horiz';
  late int _color = widget.existing?.colorValue ?? _palette.first;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final e = widget.existing;
    final name = _name.text.trim();
    Navigator.pop(
      context,
      e != null
          ? e.copyWith(name: name, icon: _icon, colorValue: _color)
          : TxnCategory(
              id: const Uuid().v4(),
              ownerId: 'local',
              name: name,
              icon: _icon,
              colorValue: _color,
              type: widget.type,
              sortOrder: widget.nextSortOrder,
              archived: false,
              updatedAt: DateTime.now(),
              deleted: false,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'New category' : 'Edit category'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('category_name'),
              controller: _name,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final MapEntry(key: key, value: icon)
                    in categoryIcons.entries)
                  IconButton(
                    tooltip: key,
                    isSelected: key == _icon,
                    style: IconButton.styleFrom(
                      backgroundColor: key == _icon
                          ? Color(_color).withValues(alpha: 0.18)
                          : null,
                    ),
                    icon: Icon(
                      icon,
                      color: key == _icon ? Color(_color) : null,
                    ),
                    onPressed: () => setState(() => _icon = key),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in _palette)
                  GestureDetector(
                    onTap: () => setState(() => _color = c),
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: Color(c),
                      child: c == _color
                          ? const Icon(
                              Icons.check,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _name.text.trim().isEmpty ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
