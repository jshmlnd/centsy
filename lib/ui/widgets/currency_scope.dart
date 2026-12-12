import 'package:material_ui/material_ui.dart';

import '../../domain/currency.dart';
import '../../domain/money.dart';

/// The person's currency for everything below it. Without a scope (screens
/// pumped on their own in tests) amounts show in pesos.
class CurrencyScope extends InheritedWidget {
  const CurrencyScope({
    super.key,
    required this.currency,
    required super.child,
  });
  final Currency currency;

  /// Rebuilds the caller when the currency changes.
  static Currency of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CurrencyScope>()?.currency ??
      Currency.php;

  /// For one-off reads outside build, e.g. a controller's initial text.
  static Currency read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<CurrencyScope>()?.currency ??
      Currency.php;

  @override
  bool updateShouldNotify(CurrencyScope old) => old.currency != currency;
}

extension MoneyContext on BuildContext {
  Currency get currency => CurrencyScope.of(this);
  String money(int minor) => formatMoney(minor, currency);
}
