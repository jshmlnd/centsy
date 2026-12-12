import 'package:expense_tracker/domain/currency.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('region picks the default currency', () {
    expect(defaultCurrencyFor('US'), Currency.usd);
    expect(defaultCurrencyFor('DE'), Currency.eur);
    expect(defaultCurrencyFor('JP'), Currency.jpy);
    expect(defaultCurrencyFor('TW'), Currency.twd);
    expect(defaultCurrencyFor('GB'), Currency.gbp);
    expect(defaultCurrencyFor('PH'), Currency.php);
    expect(defaultCurrencyFor(null), Currency.php);
    expect(defaultCurrencyFor('BR'), Currency.php);
  });

  test('codes round-trip', () {
    for (final c in Currency.values) {
      expect(Currency.fromCode(c.code), c);
    }
    expect(Currency.fromCode('XYZ'), Currency.php);
    expect(Currency.twd.symbol, 'NT\$');
  });
}
