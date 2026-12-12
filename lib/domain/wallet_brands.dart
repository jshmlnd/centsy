import 'package:material_ui/material_ui.dart';

import 'currency.dart';

enum WalletKind {
  cash,
  digital,
  card;

  static WalletKind fromName(String? s) =>
      values.firstWhere((k) => k.name == s, orElse: () => cash);
}

/// A named wallet brand, drawn as a monogram roundel (never its real logo).
class WalletBrand {
  const WalletBrand(this.id, this.name, this.monogram, this.color);
  final String id;
  final String name;
  final String monogram;

  /// Close to the brand's own colour, darkened to read on paper (4.5:1).
  final Color color;
}

typedef _B = WalletBrand;

// Edit freely: ids must stay unique across every list ("other" is reserved).
const Map<Currency, Map<WalletKind, List<WalletBrand>>> _brands = {
  Currency.php: {
    WalletKind.digital: [
      _B('gcash', 'GCash', 'G', Color(0xFF0050B3)),
      _B('maya', 'Maya', 'M', Color(0xFF00703C)),
      _B('gotyme', 'GoTyme', 'Go', Color(0xFF006B66)),
      _B('seabank', 'SeaBank', 'S', Color(0xFFB34700)),
      _B('cimb', 'CIMB', 'C', Color(0xFFA30D24)),
      _B('shopeepay', 'ShopeePay', 'S', Color(0xFFB33A1F)),
      _B('tonik', 'Tonik', 'T', Color(0xFF5B2BC2)),
      _B('uniondigital', 'UnionDigital', 'UD', Color(0xFFA85200)),
    ],
    WalletKind.card: [
      _B('bdo', 'BDO', 'BD', Color(0xFF0033A0)),
      _B('bpi', 'BPI', 'BP', Color(0xFFA0141A)),
      _B('metrobank', 'Metrobank', 'M', Color(0xFF0C3C78)),
      _B('security-bank', 'Security Bank', 'S', Color(0xFF00628C)),
      _B('unionbank', 'UnionBank', 'UB', Color(0xFFA85200)),
      _B('rcbc', 'RCBC', 'RC', Color(0xFF00498F)),
      _B('landbank', 'Landbank', 'LB', Color(0xFF00693A)),
      _B('pnb', 'PNB', 'PN', Color(0xFF1B3F8B)),
    ],
  },
  Currency.usd: {
    WalletKind.digital: [
      _B('paypal', 'PayPal', 'P', Color(0xFF003087)),
      _B('cash-app', 'Cash App', 'C', Color(0xFF00703C)),
      _B('venmo', 'Venmo', 'V', Color(0xFF00589E)),
      _B('chime', 'Chime', 'C', Color(0xFF14704A)),
      _B('apple-cash', 'Apple Cash', 'A', Color(0xFF1D1D1F)),
      _B('zelle', 'Zelle', 'Z', Color(0xFF5B2A9E)),
    ],
    WalletKind.card: [
      _B('chase', 'Chase', 'C', Color(0xFF0B4A8F)),
      _B('bank-of-america', 'Bank of America', 'BA', Color(0xFFB0102E)),
      _B('wells-fargo', 'Wells Fargo', 'WF', Color(0xFFB31E1E)),
      _B('capital-one', 'Capital One', 'C', Color(0xFF004879)),
      _B('citi', 'Citi', 'C', Color(0xFF00589E)),
      _B('discover', 'Discover', 'D', Color(0xFFA34A00)),
    ],
  },
  Currency.eur: {
    WalletKind.digital: [
      _B('revolut', 'Revolut', 'R', Color(0xFF191C1F)),
      _B('n26', 'N26', 'N', Color(0xFF1F5E5B)),
      _B('paypal-eur', 'PayPal', 'P', Color(0xFF003087)),
      _B('wise', 'Wise', 'W', Color(0xFF2E5C12)),
      _B('bunq', 'bunq', 'b', Color(0xFF1F6B3A)),
      _B('lydia', 'Lydia', 'L', Color(0xFF0060A8)),
    ],
    WalletKind.card: [
      _B('bnp-paribas', 'BNP Paribas', 'BP', Color(0xFF00694B)),
      _B('santander', 'Santander', 'S', Color(0xFFB30000)),
      _B('deutsche-bank', 'Deutsche Bank', 'DB', Color(0xFF0018A8)),
      _B('ing', 'ING', 'I', Color(0xFFA34100)),
      _B('societe-generale', 'Société Générale', 'SG', Color(0xFFB0001F)),
      _B('unicredit', 'UniCredit', 'U', Color(0xFFAD1A1A)),
    ],
  },
  Currency.gbp: {
    WalletKind.digital: [
      _B('monzo', 'Monzo', 'M', Color(0xFF14233C)),
      _B('revolut-gbp', 'Revolut', 'R', Color(0xFF191C1F)),
      _B('starling', 'Starling', 'S', Color(0xFF4B2A8F)),
      _B('paypal-gbp', 'PayPal', 'P', Color(0xFF003087)),
      _B('wise-gbp', 'Wise', 'W', Color(0xFF2E5C12)),
      _B('chase-uk', 'Chase UK', 'C', Color(0xFF0B4A8F)),
    ],
    WalletKind.card: [
      _B('barclays', 'Barclays', 'B', Color(0xFF00598A)),
      _B('hsbc', 'HSBC', 'H', Color(0xFFB0001F)),
      _B('lloyds', 'Lloyds', 'L', Color(0xFF00693E)),
      _B('natwest', 'NatWest', 'N', Color(0xFF42145F)),
      _B('santander-uk', 'Santander UK', 'S', Color(0xFFB30000)),
      _B('nationwide', 'Nationwide', 'N', Color(0xFF00205B)),
    ],
  },
  Currency.jpy: {
    WalletKind.digital: [
      _B('paypay', 'PayPay', 'P', Color(0xFFB3001B)),
      _B('line-pay', 'LINE Pay', 'L', Color(0xFF00703C)),
      _B('rakuten-pay', 'Rakuten Pay', 'R', Color(0xFFA30000)),
      _B('d-barai', 'd Barai', 'd', Color(0xFFA3001E)),
      _B('au-pay', 'au PAY', 'au', Color(0xFFA84300)),
      _B('merpay', 'Merpay', 'M', Color(0xFFB3001B)),
    ],
    WalletKind.card: [
      _B('mufg', 'MUFG', 'MU', Color(0xFFA3001B)),
      _B('smbc', 'SMBC', 'SM', Color(0xFF004D3A)),
      _B('mizuho', 'Mizuho', 'M', Color(0xFF002C77)),
      _B('japan-post-bank', 'Japan Post Bank', 'JP', Color(0xFF00694B)),
      _B('rakuten-bank', 'Rakuten Bank', 'R', Color(0xFFA30000)),
      _B('resona', 'Resona', 'R', Color(0xFF00704A)),
    ],
  },
  Currency.twd: {
    WalletKind.digital: [
      _B('line-pay-twd', 'LINE Pay', 'L', Color(0xFF00703C)),
      _B('jkopay', 'JKOPAY', 'J', Color(0xFFA3001B)),
      _B('pi-wallet', 'Pi Wallet', 'Pi', Color(0xFF8A3D00)),
      _B('ipass-money', 'iPASS MONEY', 'i', Color(0xFF00589E)),
      _B('easy-wallet', 'Easy Wallet', 'E', Color(0xFF8A5A00)),
      _B('px-pay', 'PX Pay', 'PX', Color(0xFFA3001B)),
    ],
    WalletKind.card: [
      _B('ctbc', 'CTBC', 'CT', Color(0xFF00694B)),
      _B('cathay-united', 'Cathay United', 'C', Color(0xFF00694B)),
      _B('fubon', 'Fubon', 'F', Color(0xFF00589E)),
      _B('esun', 'E.SUN', 'E', Color(0xFF00694B)),
      _B('taishin', 'Taishin', 'T', Color(0xFFA3001B)),
      _B('mega', 'Mega', 'M', Color(0xFF8A5A00)),
    ],
  },
};

List<WalletBrand> brandsFor(Currency c, WalletKind k) =>
    _brands[c]?[k] ?? const [];

WalletBrand? brandById(String? id) {
  if (id == null) return null;
  for (final kinds in _brands.values) {
    for (final list in kinds.values) {
      for (final b in list) {
        if (b.id == id) return b;
      }
    }
  }
  return null;
}
