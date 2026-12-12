import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// Number of rosette rings for a balance: more money, denser linework.
/// Grows with the number of digits, so ₱0 and ₱9,999,999 both stay legible.
int guillocheRings(int centavos) {
  final pesos = centavos.abs() ~/ 100;
  final digits = pesos == 0 ? 0 : pesos.toString().length;
  return (8 + digits * 4).clamp(8, 36);
}

/// Banknote-style guilloche: two families of sine-modulated rings around
/// offset centres. Draws itself in once; instant when animations are off.
class Guilloche extends StatefulWidget {
  const Guilloche({super.key, required this.rings});
  final int rings;

  @override
  State<Guilloche> createState() => _GuillocheState();
}

class _GuillocheState extends State<Guilloche>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
    } else if (!_c.isAnimating && _c.value == 0) {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(
            painter: _GuillochePainter(
              rings: widget.rings,
              progress: kMotionCurve.transform(_c.value),
            ),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _GuillochePainter extends CustomPainter {
  _GuillochePainter({required this.rings, required this.progress});
  final int rings;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final maxR = size.height * 0.95;
    _family(
      canvas,
      Offset(size.width * 0.80, size.height * 0.52),
      maxR,
      kBlue.withValues(alpha: 0.32),
      9,
      0.0,
    );
    _family(
      canvas,
      Offset(size.width * 0.70, size.height * 0.40),
      maxR * 0.85,
      kGreen.withValues(alpha: 0.24),
      7,
      math.pi / 7,
    );
  }

  void _family(
    Canvas canvas,
    Offset c,
    double maxR,
    Color color,
    int lobes,
    double phase,
  ) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..isAntiAlias = true;
    final sweep = 2 * math.pi * progress;
    const steps = 180;
    for (var i = 0; i < rings; i++) {
      final base = maxR * (0.12 + 0.88 * i / rings);
      final amp = base * 0.06;
      final path = Path();
      for (var s = 0; s <= steps; s++) {
        final t = sweep * s / steps;
        final r = base + amp * math.sin(lobes * t + phase + i * 0.35);
        final p = c + Offset(math.cos(t), math.sin(t)) * r;
        s == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_GuillochePainter old) =>
      old.progress != progress || old.rings != rings;
}

/// Fine diagonal hatching, as on intaglio print.
class HatchPainter extends CustomPainter {
  const HatchPainter(this.color, {this.gap = 4});
  final Color color;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (var x = -size.height; x < size.width; x += gap) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), p);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(HatchPainter old) => old.color != color || old.gap != gap;
}
