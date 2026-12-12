import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../../domain/money.dart';
import '../../theme.dart';
import 'category_icon.dart';

// A true minus and a thin space: a hyphen runs into the peso sign's bars.
String signedAmount(Txn t) => t.type == TxnType.income
    ? '+\u2009${formatPeso(t.amountCentavos)}'
    : '\u2212\u2009${formatPeso(t.amountCentavos)}';

class TxnTile extends StatelessWidget {
  const TxnTile({
    super.key,
    required this.txn,
    required this.category,
    this.onTap,
  });
  final Txn txn;
  final TxnCategory? category;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      leading: CategoryIcon(category),
      title: Text(
        txn.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        '${category?.name ?? 'Uncategorised'} · ${DateFormat('MMM d, h:mm a').format(txn.occurredAt)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12.5, color: kInkSoft),
      ),
      trailing: Text(
        signedAmount(txn),
        style: figures(
          16.5,
          weight: 700,
          color: txn.type == TxnType.income ? kIncomeText : kInk,
        ),
      ),
    );
  }
}
