/// The person's main currency. Plan 1 only stores it; amounts still show ₱.
enum Currency {
  php('PHP', '₱', 'Philippine peso'),
  usd('USD', '\$', 'US dollar'),
  eur('EUR', '€', 'Euro'),
  gbp('GBP', '£', 'British pound'),
  jpy('JPY', '¥', 'Japanese yen'),
  twd('TWD', 'NT\$', 'New Taiwan dollar');

  const Currency(this.code, this.symbol, this.label);
  final String code;
  final String symbol;
  final String label;

  /// Digits after the point: none for yen and Taiwan dollars.
  int get decimals => this == jpy || this == twd ? 0 : 2;

  static Currency fromCode(String? code) =>
      values.firstWhere((c) => c.code == code, orElse: () => php);
}

const _eurozone = {
  'AT', 'BE', 'CY', 'DE', 'EE', 'ES', 'FI', 'FR', 'GR', 'HR', //
  'IE', 'IT', 'LT', 'LU', 'LV', 'MT', 'NL', 'PT', 'SI', 'SK',
};

/// The currency to preselect for a phone in [countryCode]; PHP otherwise.
Currency defaultCurrencyFor(String? countryCode) => switch (countryCode) {
  'US' => Currency.usd,
  'GB' => Currency.gbp,
  'JP' => Currency.jpy,
  'TW' => Currency.twd,
  final c? when _eurozone.contains(c) => Currency.eur,
  _ => Currency.php,
};
