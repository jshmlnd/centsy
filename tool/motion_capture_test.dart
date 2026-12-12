// Renders motion frames for review. Not part of the suite:
//   flutter test tool/motion_capture_test.dart
// Writes PNGs to .impeccable/review/motion/{normal,reduced}/.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:expense_tracker/theme.dart';
import 'package:expense_tracker/ui/widgets/budget_bar.dart';
import 'package:expense_tracker/ui/widgets/motion.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _key = GlobalKey();

Future<void> _font(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
}

Widget _stage(Widget child, {required bool off}) => MaterialApp(
  theme: appTheme,
  debugShowCheckedModeBanner: false,
  home: MediaQuery(
    data: MediaQueryData(size: const Size(390, 200), disableAnimations: off),
    child: Scaffold(
      body: Center(
        child: RepaintBoundary(
          key: _key,
          child: Container(
            color: kPaper,
            width: 390,
            height: 120,
            padding: const EdgeInsets.all(16),
            alignment: Alignment.centerLeft,
            child: child,
          ),
        ),
      ),
    ),
  ),
);

Future<void> _snap(WidgetTester t, String dir, String name, int ms) async {
  final boundary = _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await boundary.toImage(pixelRatio: 2);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    final f = File('$dir/${name}_${ms.toString().padLeft(4, '0')}.png')
      ..createSync(recursive: true);
    f.writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// Pumps [from] then switches to [to], snapping at each time in [times].
Future<void> _capture(
  WidgetTester t,
  String name,
  Widget Function() from,
  Widget Function() to,
  List<int> times,
) async {
  for (final off in [false, true]) {
    final dir = '.impeccable/review/motion/${off ? 'reduced' : 'normal'}';
    await t.pumpWidget(_stage(from(), off: off));
    await t.pumpAndSettle();
    await t.pumpWidget(_stage(to(), off: off));
    var at = 0;
    for (final ms in times) {
      await t.pump(Duration(milliseconds: ms - at));
      at = ms;
      await _snap(t, dir, name, ms);
    }
    await t.pumpAndSettle();
  }
}

const _times = [0, 50, 100, 150, 200, 250, 300, 400, 500, 600, 700, 800];

void main() {
  setUpAll(() async {
    await _font(kFigureFamily, 'assets/fonts/NotoSerifDisplay.ttf');
    final sdk = Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter';
    await _font('Roboto', '$sdk/bin/cache/artifacts/material_fonts/roboto-regular.ttf');
  });

  testWidgets('capture', (t) async {
    TextStyle s() => figures(46, color: kInk);
    // Focal: one digit changes (a ₱5 expense).
    await _capture(t, 'roll_one', () => RollingFigure('₱14,239.00', style: s()),
        () => RollingFigure('₱14,234.00', style: s()), _times);
    // Focal: many digits change (a ₱261 receipt).
    await _capture(t, 'roll_many', () => RollingFigure('₱14,239.00', style: s()),
        () => RollingFigure('₱13,978.00', style: s()), _times);
    // Digit count changes: a true crossfade, never blank.
    await _capture(t, 'roll_length', () => RollingFigure('₱9,999.00', style: s()),
        () => RollingFigure('₱10,004.00', style: s()), _times);
    // Month step forward.
    Widget month(String m) => ShiftSwitcher(
      direction: 1,
      child: Text(m, key: ValueKey(m), style: figures(28, color: kInk)),
    );
    await _capture(t, 'month_shift', () => month('November 2026'),
        () => month('December 2026'), _times);
    // Budget crossing 100%.
    await _capture(t, 'budget_over',
        () => const BudgetBar(spent: 950000, budget: 1000000),
        () => const BudgetBar(spent: 1076100, budget: 1000000), _times);
    // Spend band printing in.
    Widget band(bool show) => show
        ? PrintReveal(
            child: Container(
              height: 36,
              decoration: BoxDecoration(
                color: kViolet,
                border: Border.all(color: kInk, width: 1.2),
              ),
            ),
          )
        : const SizedBox(height: 36);
    await _capture(t, 'print_reveal', () => band(false), () => band(true), _times);
    // Added stamp.
    Widget stamp(bool show) => show
        ? const StampIn(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle, color: kGreen),
                SizedBox(width: 8),
                Text('Added to your expenses', style: TextStyle(fontSize: 18)),
              ],
            ),
          )
        : const SizedBox();
    await _capture(t, 'stamp', () => stamp(false), () => stamp(true), _times);
  });
}
