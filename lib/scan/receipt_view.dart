import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Draws a paper receipt from text lines (used for "Try a sample"). Lines before
/// [highlighted] get a purple marker, showing what was read.
class ReceiptView extends StatelessWidget {
  const ReceiptView({super.key, required this.lines, this.highlighted = 0});
  final List<String> lines;
  final int highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, line) in lines.indexed)
            Container(
              width: double.infinity,
              color: i < highlighted ? kPurple.withValues(alpha: 0.14) : null,
              child: Text(
                line,
                textAlign: i < 6 ? TextAlign.center : TextAlign.start,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 9,
                  height: 1.4,
                  color: Colors.black87,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The white corner brackets around the scan area.
class ScanFrame extends StatelessWidget {
  const ScanFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _CornersPainter(),
    child: Padding(padding: const EdgeInsets.all(14), child: child),
  );
}

class _CornersPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const l = 26.0;
    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final w = size.width, h = size.height;
    for (final (x, y, dx, dy) in [
      (0.0, 0.0, 1, 1),
      (w, 0.0, -1, 1),
      (0.0, h, 1, -1),
      (w, h, -1, -1),
    ]) {
      canvas.drawLine(Offset(x, y), Offset(x + l * dx, y), p);
      canvas.drawLine(Offset(x, y), Offset(x, y + l * dy), p);
    }
  }

  @override
  bool shouldRepaint(_CornersPainter oldDelegate) => false;
}
