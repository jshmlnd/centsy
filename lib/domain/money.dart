import 'package:intl/intl.dart';

/// ₱9,999,999.99
const int kMaxCentavos = 999999999;

final _fmt = NumberFormat('#,##0.00', 'en_US');

/// Negative amounts get a true minus and a thin space: a hyphen runs into the
/// peso sign's bars.
String formatPeso(int centavos) {
  final sign = centavos < 0 ? '\u2212\u2009' : '';
  return '$sign₱${_fmt.format(centavos.abs() / 100)}';
}

final _amount = RegExp(r'^(\d*)(?:\.(\d{1,2}))?$');

/// Parses user input into centavos. Null when invalid, zero, negative or above [kMaxCentavos].
int? parsePeso(String input) {
  final s = input.replaceAll(RegExp(r'[₱,\s]'), '');
  final m = _amount.firstMatch(s);
  if (m == null || (m.group(1)!.isEmpty && m.group(2) == null)) return null;
  final whole = int.tryParse(m.group(1)!.isEmpty ? '0' : m.group(1)!);
  if (whole == null) return null;
  final cents = int.parse((m.group(2) ?? '0').padRight(2, '0'));
  final total = whole * 100 + cents;
  return total <= 0 || total > kMaxCentavos ? null : total;
}

String monthKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}';
