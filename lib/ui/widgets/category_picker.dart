import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../../data/providers.dart';
import '../../theme.dart';
import 'category_icon.dart';

/// Chips of non-archived categories of [type].
class CategoryPicker extends ConsumerWidget {
  const CategoryPicker({
    super.key,
    required this.type,
    required this.selectedId,
    required this.onSelected,
  });
  final TxnType type;
  final String? selectedId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats =
        (ref.watch(categoryMapProvider).value ?? const {}).values
            .where((c) => c.type == type && !c.archived)
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final c in cats)
          ChoiceChip(
            avatar: Icon(
              categoryIcons[c.icon] ?? Icons.label,
              size: 18,
              color: Color(c.colorValue),
            ),
            label: Text(c.name),
            selected: c.id == selectedId,
            // The checkmark would be drawn over the category icon.
            showCheckmark: false,
            side: BorderSide(
              color: c.id == selectedId ? kInk : kRule,
              width: c.id == selectedId ? 1.5 : 1,
            ),
            onSelected: (_) => onSelected(c.id),
          ),
      ],
    );
  }
}
