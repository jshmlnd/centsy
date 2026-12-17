import 'dart:math' show max;

import 'package:intl/intl.dart';

import 'currency.dart';

/// The largest amount in any currency, in minor units (₱9,999,999.99, ¥999,999,999).
const int kMaxMinor = 999999999;

final _two = NumberFormat('#,##0.00', 'en_US');
final _none = NumberFormat('#,##0', 'en_US');

/// [minor] is centavos/cents, or whole units for yen and Taiwan dollars.
/// Negatives get a true minus and a thin space: a hyphen runs into the symbol.
String formatMoney(int minor, Currency c) {
  final sign = minor < 0 ? '\u2212\u2009' : '';
  final abs = minor.abs();
  final number = c.decimals == 0 ? _none.format(abs) : _two.format(abs / 100);
  return '$sign${c.symbol}$number';
}

// Longest first, so NT$ is stripped whole before $.
final _symbols = RegExp(
  ([
    for (final c in Currency.values) ...[c.symbol, c.code],
  ]..sort((a, b) => b.length.compareTo(a.length))).map(RegExp.escape).join('|'),
  caseSensitive: false,
);
final _withCents = RegExp(r'^(\d*)(?:\.(\d{1,2}))?$');
final _whole = RegExp(r'^(\d+)$');

/// Parses what someone typed or pasted into minor units for [c]. Null when
/// invalid, zero, negative, above [kMaxMinor], or has decimals [c] doesn't use.
int? parseMoney(String input, Currency c) {
  final s = input.replaceAll(_symbols, '').replaceAll(RegExp(r'[,\s]'), '');
  if (c.decimals == 0) {
    final m = _whole.firstMatch(s);
    final v = m == null ? null : int.tryParse(m.group(1)!);
    return v == null || v <= 0 || v > kMaxMinor ? null : v;
  }
  final m = _withCents.firstMatch(s);
  if (m == null || (m.group(1)!.isEmpty && m.group(2) == null)) return null;
  final whole = int.tryParse(m.group(1)!.isEmpty ? '0' : m.group(1)!);
  // Checked before * 100, which would wrap a huge number back into range.
  if (whole == null || whole > kMaxMinor) return null;
  final cents = int.parse((m.group(2) ?? '0').padRight(2, '0'));
  final total = whole * 100 + cents;
  return total <= 0 || total > kMaxMinor ? null : total;
}

/// Moves an amount between currencies with different decimals: cents round
/// half up into whole units, whole units gain two zeros. Never above [kMaxMinor].
int rescaleMinor(int minor, {required Currency from, required Currency to}) {
  final v = switch (to.decimals - from.decimals) {
    0 => minor,
    // Never rounds a real amount to nothing: stored amounts must stay above 0.
    < 0 => minor > 0 ? max(1, (minor + 50) ~/ 100) : -((-minor + 50) ~/ 100),
    _ => minor * 100,
  };
  return v > kMaxMinor ? kMaxMinor : v;
}

/// What to put in an amount field for a stored amount (no symbol, no commas).
String inputFromMinor(int minor, Currency c) =>
    c.decimals == 0 ? '$minor' : (minor / 100).toStringAsFixed(2);

String moneyError(Currency c) =>
    'Enter an amount between ${formatMoney(1, c)} and ${formatMoney(kMaxMinor, c)}';

String monthKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}';
