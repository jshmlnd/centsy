import 'package:expense_tracker/domain/currency.dart';
import 'package:expense_tracker/domain/wallet_brands.dart';
import 'package:expense_tracker/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const kinds = [WalletKind.digital, WalletKind.card];

  test('every currency and kind has at least 6 brands', () {
    for (final c in Currency.values) {
      for (final k in kinds) {
        expect(
          brandsFor(c, k).length,
          greaterThanOrEqualTo(6),
          reason: '$c $k',
        );
      }
      expect(brandsFor(c, WalletKind.cash), isEmpty);
    }
  });

  test('ids are unique everywhere and monograms are 1-2 characters', () {
    final all = <String>[];
    for (final c in Currency.values) {
      for (final k in kinds) {
        for (final b in brandsFor(c, k)) {
          all.add(b.id);
          expect(b.monogram.length, inInclusiveRange(1, 2), reason: b.name);
          expect(b.id, isNot('other'));
        }
      }
    }
    expect(all.toSet().length, all.length);
  });

  test('GoTyme reads Go, GCash reads G', () {
    expect(brandById('gotyme')!.monogram, 'Go');
    expect(brandById('gcash')!.monogram, 'G');
    expect(brandById(null), isNull);
    expect(brandById('nope'), isNull);
  });

  test('brand colours read on paper (contrast >= 4.5)', () {
    double lum(Color c) => c.computeLuminance();
    for (final c in Currency.values) {
      for (final k in kinds) {
        for (final b in brandsFor(c, k)) {
          final ratio = (lum(kPaper) + 0.05) / (lum(b.color) + 0.05);
          expect(ratio, greaterThanOrEqualTo(4.5), reason: b.name);
        }
      }
    }
  });
}
