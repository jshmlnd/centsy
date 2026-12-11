import 'package:expense_tracker/scan/ocr.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('joins text on the same row left to right, rows top to bottom', () {
    final lines = linesFromBoxes([
      (top: 21, bottom: 31, left: 80, text: '99.00'),
      (top: 0, bottom: 10, left: 40, text: 'JOLLIBEE'),
      (top: 20, bottom: 30, left: 0, text: '1 CHICKENJOY'),
      (top: 40, bottom: 50, left: 0, text: 'TOTAL'),
      (top: 42, bottom: 52, left: 85, text: '99.00'),
    ]);
    expect(lines, ['JOLLIBEE', '1 CHICKENJOY 99.00', 'TOTAL 99.00']);
  });

  test('empty input gives no lines', () {
    expect(linesFromBoxes(const []), isEmpty);
  });
}
