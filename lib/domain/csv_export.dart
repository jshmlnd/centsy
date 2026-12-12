import 'package:intl/intl.dart';

import '../data/db.dart';
import 'currency.dart';

/// RFC 4180 CSV of [txns], oldest first as given. Expenses are negative;
/// amounts carry [currency]'s decimals and its code in their own column.
String buildCsv(
  List<Txn> txns,
  Map<String, TxnCategory> categories,
  Currency currency,
) {
  final date = DateFormat('yyyy-MM-dd HH:mm');
  final out = StringBuffer('date,type,category,title,amount,currency,note\r\n');
  for (final t in txns.where((t) => !t.deleted)) {
    final signed = t.type == TxnType.expense
        ? -t.amountCentavos
        : t.amountCentavos;
    out.write(
      [
        date.format(t.occurredAt),
        t.type.name,
        categories[t.categoryId]?.name ?? t.categoryId,
        t.title,
        currency.decimals == 0 ? '$signed' : (signed / 100).toStringAsFixed(2),
        currency.code,
        t.note ?? '',
      ].map(_field).join(','),
    );
    out.write('\r\n');
  }
  return out.toString();
}

String _field(String v) =>
    v.contains(RegExp('[,"\r\n]')) ? '"${v.replaceAll('"', '""')}"' : v;
