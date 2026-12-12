import 'package:expense_tracker/ui/widgets/motion.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(String text, {bool off = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: off),
    child: Center(child: RollingFigure(text, style: const TextStyle())),
  ),
);

void main() {
  testWidgets(
    'a changed figure rolls only its changed digits, then rests as one text',
    (tester) async {
      await tester.pumpWidget(_host('₱1,234.00'));
      expect(find.text('₱1,234.00'), findsOneWidget);

      await tester.pumpWidget(_host('₱1,239.00'));
      await tester.pump(const Duration(milliseconds: 100));
      // Mid-roll: the old and new last digit are both on screen, the rest still.
      expect(find.text('4'), findsOneWidget);
      expect(find.text('9'), findsOneWidget);
      expect(find.text('₱1,239.00'), findsNothing);

      await tester.pumpAndSettle();
      expect(find.text('₱1,239.00'), findsOneWidget);
      expect(find.text('4'), findsNothing);
    },
  );

  testWidgets('with animations removed the new figure shows at once', (
    tester,
  ) async {
    await tester.pumpWidget(_host('₱1,234.00', off: true));
    await tester.pumpWidget(_host('₱1,239.00', off: true));
    expect(find.text('₱1,239.00'), findsOneWidget);
  });

  testWidgets('a length change crossfades the whole figure', (tester) async {
    await tester.pumpWidget(_host('₱9.00'));
    await tester.pumpWidget(_host('₱10.00'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('₱10.00'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('₱10.00'), findsOneWidget);
  });
}
