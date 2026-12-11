import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../../domain/money.dart';
import 'category_icon.dart';

String signedAmount(Txn t) => t.type == TxnType.income
    ? '+${formatPeso(t.amountCentavos)}'
    : formatPeso(-t.amountCentavos);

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
      leading: CategoryIcon(category),
      title: Text(txn.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${category?.name ?? 'Uncategorised'} · ${DateFormat('MMM d, h:mm a').format(txn.occurredAt)}',
      ),
      trailing: Text(
        signedAmount(txn),
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: txn.type == TxnType.income ? const Color(0xFF16A34A) : null,
        ),
      ),
    );
  }
}
