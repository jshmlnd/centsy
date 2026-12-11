/// Merchant keywords → seed category id. Checked in order; groceries before food so
/// "SM Supermarket" is not caught by a generic food word.
const _keywords = <String, List<String>>{
  'groceries': [
    'sm supermarket',
    'puregold',
    'savemore',
    'robinsons supermarket',
    'landers',
    's&r',
    'waltermart',
    'shopwise',
  ],
  'food': [
    'jollibee',
    'mcdo',
    'mcdonald',
    'chowking',
    'greenwich',
    'mang inasal',
    'starbucks',
    'coffee',
    'kfc',
    'red ribbon',
    'goldilocks',
    '7-eleven',
    'ministop',
    'alfamart',
    'uncle john',
    'bakery',
    'restaurant',
  ],
  'health': [
    'mercury drug',
    'watsons',
    'southstar',
    'generika',
    'rose pharmacy',
    'pharmacy',
    'drugstore',
  ],
  'transport': [
    'petron',
    'shell',
    'caltex',
    'seaoil',
    'cleanfuel',
    'grab',
    'angkas',
    'joyride',
    'beep',
    'lrt',
    'mrt',
  ],
  'bills': [
    'meralco',
    'maynilad',
    'manila water',
    'pldt',
    'converge',
    'sky cable',
  ],
  'load': ['globe', 'smart', 'tnt', 'dito', 'gomo'],
};

final _patterns = {
  for (final e in _keywords.entries)
    e.key: RegExp(
      '(?<![a-z0-9])(${e.value.map(RegExp.escape).join('|')})(?![a-z0-9])',
    ),
};

String? guessCategory(String merchant) {
  final m = merchant.toLowerCase();
  for (final e in _patterns.entries) {
    if (e.value.hasMatch(m)) return e.key;
  }
  return null;
}
