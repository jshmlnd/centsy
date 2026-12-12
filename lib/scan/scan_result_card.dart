import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/db.dart';
import '../theme.dart';
import '../ui/widgets/guilloche.dart';
import '../ui/widgets/category_icon.dart';
import 'receipt_parser.dart';
import '../ui/widgets/currency_scope.dart';

/// The editable result of a scan. Every field can be tapped to change it.
class ScanResultCard extends StatelessWidget {
  const ScanResultCard({
    super.key,
    required this.merchant,
    required this.date,
    required this.items,
    required this.category,
    required this.total,
    required this.unreadable,
    required this.onEditMerchant,
    required this.onEditDate,
    required this.onShowItems,
    required this.onEditCategory,
    required this.onEditTotal,
    required this.onSave,
    required this.onEditAll,
  });
  final String? merchant;
  final DateTime? date;
  final List<ReceiptItem> items;
  final TxnCategory? category;
  final int? total;
  final bool unreadable;
  final VoidCallback onEditMerchant,
      onEditDate,
      onShowItems,
      onEditCategory,
      onEditTotal,
      onEditAll;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: kPaper,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        12 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: kInk, width: 1.2),
                ),
                clipBehavior: Clip.antiAlias,
                child: CustomPaint(
                  painter: HatchPainter(kInk.withValues(alpha: 0.15)),
                  child: const Icon(Icons.receipt_long, size: 16, color: kInk),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Receipt',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      unreadable
                          ? "We couldn't read this receipt. Fill in the details below."
                          : 'Check the details. Tap anything to fix it.',
                      style: const TextStyle(fontSize: 12, color: kInkSoft),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _Field(
            key: const Key('field_merchant'),
            label: 'Merchant',
            value: merchant,
            onTap: onEditMerchant,
          ),
          _Field(
            key: const Key('field_date'),
            label: 'Date',
            value: date == null
                ? null
                : DateFormat('MMM d, yyyy · h:mm a').format(date!),
            onTap: onEditDate,
          ),
          _Field(
            key: const Key('field_items'),
            label: 'Items',
            value: items.isEmpty
                ? null
                : '${items.length} item${items.length == 1 ? '' : 's'}',
            onTap: onShowItems,
          ),
          _Field(
            key: const Key('field_category'),
            label: 'Category',
            onTap: onEditCategory,
            valueWidget: category == null
                ? null
                : Chip(
                    avatar: CategoryIcon(category, size: 22),
                    label: Text(category!.name),
                    visualDensity: VisualDensity.compact,
                  ),
          ),
          _Field(
            key: const Key('field_total'),
            label: 'Total',
            value: total == null ? null : context.money(total!),
            bold: true,
            onTap: onEditTotal,
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('scan_save'),
            onPressed: onSave,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: const Text('Add to expenses'),
          ),
          TextButton(onPressed: onEditAll, child: const Text('Edit all')),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    super.key,
    required this.label,
    this.value,
    this.valueWidget,
    required this.onTap,
    this.bold = false,
  });
  final String label;
  final String? value;
  final Widget? valueWidget;
  final VoidCallback onTap;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final missing = value == null && valueWidget == null;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Text(label, style: const TextStyle(color: kInkSoft)),
            const SizedBox(width: 12),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child:
                    valueWidget ??
                    Text(
                      value ?? 'Tap to add',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: bold && !missing
                          ? figures(20, weight: 700, color: kInk)
                          : TextStyle(
                              fontWeight: bold
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              fontSize: bold ? 18 : 14,
                              color: missing ? kBlue : null,
                            ),
                    ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.edit_outlined, size: 14, color: kInkSoft),
          ],
        ),
      ),
    );
  }
}
