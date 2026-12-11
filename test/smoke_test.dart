import 'package:expense_tracker/app.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app starts', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: ExpenseApp()));
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
