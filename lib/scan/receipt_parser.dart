import '../domain/money.dart' show kMaxMinor;
import 'category_keywords.dart';

class ReceiptItem {
  const ReceiptItem(this.name, this.amountCentavos);
  final String name;
  final int amountCentavos;

  Map<String, Object> toJson() => {
    'name': name,
    'amountCentavos': amountCentavos,
  };
}

class ParsedReceipt {
  const ParsedReceipt({
    this.merchant,
    this.date,
    this.totalCentavos,
    this.items = const [],
    this.categoryId,
  });
  final String? merchant;
  final DateTime? date;
  final int? totalCentavos;
  final List<ReceiptItem> items;
  final String? categoryId;
}

final _amount = RegExp(
  r'(?:₱|PHP|P)?\s*(\d{1,3}(?:,\d{3})+|\d+)\.(\d{2})(?!\d)',
);
final _amountAtEnd = RegExp(
  r'(?:₱|PHP|P)?\s*(\d{1,3}(?:,\d{3})+|\d+)\.(\d{2})\s*$',
);

/// Anything out of the app's range comes back as `kMaxMinor + 1`: a digit run
/// of any length must not throw or overflow.
int _toCentavos(RegExpMatch m) {
  final whole = int.tryParse(m.group(1)!.replaceAll(',', ''));
  return whole == null || whole > kMaxMinor
      ? kMaxMinor + 1
      : whole * 100 + int.parse(m.group(2)!);
}

int? _lastAmount(String line) {
  final all = _amount.allMatches(line).toList();
  return all.isEmpty ? null : _toCentavos(all.last);
}

// Order matters: the more specific label wins.
const _totalLabels = [
  'TOTAL AMOUNT DUE',
  'AMOUNT DUE',
  'GRAND TOTAL',
  'TOTAL SALES',
  'TOTAL',
];
final _bareAmount = RegExp(r'^\s*(?:₱|PHP|P)?\s*[\d,]+\.\d{2}\s*$');
final _notTotal = RegExp(r'SUB|VAT|QTY|ITEM|DISCOUNT|SAVINGS');

/// Index of the total line and its amount. Never falls back to the largest number:
/// CASH and VATable Sales can be larger than the total.
(int, int?)? _findTotal(List<String> upper) {
  for (final label in _totalLabels) {
    for (var i = 0; i < upper.length; i++) {
      final line = upper[i];
      if (!line.contains(label) || _notTotal.hasMatch(line)) continue;
      // A label alone on its line takes the next line only if that is a bare
      // amount: on a tilted photo the next line can be CASH or CHANGE.
      final next = i + 1 < upper.length ? upper[i + 1] : '';
      final amount =
          _lastAmount(line) ??
          (_bareAmount.hasMatch(next) ? _lastAmount(next) : null);
      // Out of the app's range: let the person type it rather than save a misread.
      final ok = amount != null && amount > 0 && amount <= kMaxMinor;
      return (i, ok ? amount : null);
    }
  }
  return null;
}

const _months = {
  'JAN': 1, 'FEB': 2, 'MAR': 3, 'APR': 4, 'MAY': 5, 'JUN': 6, //
  'JUL': 7, 'AUG': 8, 'SEP': 9, 'OCT': 10, 'NOV': 11, 'DEC': 12,
};

final _iso = RegExp(r'(?<!\d)(\d{4})-(\d{1,2})-(\d{1,2})(?!\d)');
final _slash = RegExp(r'(?<!\d)(\d{1,2})/(\d{1,2})/(\d{4}|\d{2})(?!\d)');
final _dash = RegExp(r'(?<!\d)(\d{1,2})-(\d{1,2})-(\d{4})(?!\d)');
final _monthName = RegExp(r'\b([A-Z]{3})[A-Z]*\.?\s+(\d{1,2}),?\s+(\d{4})\b');
final _dayMonth = RegExp(r'(?<!\d)(\d{1,2})-([A-Z]{3})-(\d{4})(?!\d)');
final _time = RegExp(r'(?<!\d)(\d{1,2}):(\d{2})(?::(\d{2}))?\s*(AM|PM)?');

DateTime? _validDate(int y, int m, int d) {
  if (y < 100) y += 2000;
  if (m < 1 || m > 12 || d < 1 || d > 31) return null;
  final date = DateTime(y, m, d);
  return date.month == m ? date : null;
}

/// Numeric dates are month first (Philippine convention).
DateTime? _parseDate(String line) {
  int n(String s) => int.parse(s);
  DateTime? date;
  if (_iso.firstMatch(line) case final m?) {
    date = _validDate(n(m[1]!), n(m[2]!), n(m[3]!));
  } else if (_slash.firstMatch(line) case final m?) {
    date = _validDate(n(m[3]!), n(m[1]!), n(m[2]!));
  } else if (_dash.firstMatch(line) case final m?) {
    date = _validDate(n(m[3]!), n(m[1]!), n(m[2]!));
  } else if (_monthName.firstMatch(line) case final m?
      when _months.containsKey(m[1])) {
    date = _validDate(n(m[3]!), _months[m[1]]!, n(m[2]!));
  } else if (_dayMonth.firstMatch(line) case final m?
      when _months.containsKey(m[2])) {
    date = _validDate(n(m[3]!), _months[m[2]]!, n(m[1]!));
  }
  if (date == null) return null;
  final t = _time.firstMatch(line);
  if (t == null) return date;
  var h = n(t[1]!);
  final min = n(t[2]!), sec = t[3] == null ? 0 : n(t[3]!);
  if (t[4] == 'PM' && h < 12) h += 12;
  if (t[4] == 'AM' && h == 12) h = 0;
  if (h > 23 || min > 59 || sec > 59) return date;
  return DateTime(date.year, date.month, date.day, h, min, sec);
}

final _notMerchant = RegExp(
  r'\b(TIN|VAT|REG|ADDRESS|BRGY|CITY|TEL|MIN|S/N|OFFICIAL RECEIPT|SALES INVOICE)\b|\d{3}-\d{3}-\d{3}',
);

String _titleCase(String s) => s.replaceAllMapped(
  RegExp('[A-Za-z]+'),
  (m) => m[0]![0].toUpperCase() + m[0]!.substring(1).toLowerCase(),
);

String? _findMerchant(List<String> upper) {
  for (final line in upper.take(5)) {
    final letters = RegExp('[A-Z]').allMatches(line).length;
    final looksLikeName = letters >= 3 && line.contains(RegExp('[AEIOU]'));
    if (looksLikeName && !_notMerchant.hasMatch(line)) {
      return _titleCase(line.trim());
    }
  }
  return null;
}

final _notItem = RegExp(
  r'SUB\s*TOTAL|VAT|DISCOUNT|CASH|CHANGE|TOTAL|AMOUNT DUE',
);

List<ReceiptItem> _findItems(List<String> lines, int end) {
  final items = <ReceiptItem>[];
  for (final line in lines.take(end)) {
    final m = _amountAtEnd.firstMatch(line);
    if (m == null || _notItem.hasMatch(line.toUpperCase())) continue;
    final name = line
        .substring(0, m.start)
        .replaceFirst(RegExp(r'^\d+\s+'), '')
        .trim();
    if (!name.contains(RegExp('[A-Za-z]'))) continue;
    final amount = _toCentavos(m);
    if (amount <= kMaxMinor) items.add(ReceiptItem(name, amount));
  }
  return items;
}

/// Reads OCR lines (top to bottom) of a Philippine receipt. Never throws; anything it
/// cannot find is null so the user fills it in.
ParsedReceipt parseReceipt(List<String> lines, {DateTime? now}) {
  final upper = [for (final l in lines) l.toUpperCase()];
  final total = _findTotal(upper);
  final merchant = _findMerchant(upper);

  DateTime? date;
  for (final line in upper) {
    date = _parseDate(line);
    if (date != null) break;
  }
  final latest = (now ?? DateTime.now()).add(const Duration(days: 1));
  if (date != null && date.isAfter(latest)) date = null;

  return ParsedReceipt(
    merchant: merchant,
    date: date,
    totalCentavos: total?.$2,
    items: _findItems(lines, total?.$1 ?? lines.length),
    categoryId: merchant == null ? null : guessCategory(merchant),
  );
}
