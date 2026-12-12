import 'package:expense_tracker/domain/wallet_brands.dart';
import 'package:expense_tracker/ui/widgets/wallet_mark.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('brand shows its monogram, no brand shows the kind icon', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: WalletMark(kind: WalletKind.digital, brand: brandById('gotyme')),
      ),
    );
    expect(find.text('Go'), findsOneWidget);
    await t.pumpWidget(
      const MaterialApp(home: WalletMark(kind: WalletKind.card)),
    );
    expect(find.byIcon(Icons.credit_card), findsOneWidget);
  });
}
