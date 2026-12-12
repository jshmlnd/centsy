import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../../theme.dart';

/// Saved in the last few seconds, so its row should arrive rather than appear.
// shortcut: time-based, so an edit also replays the arrival; track saved ids if that bothers anyone.
bool isFresh(Txn t, {DateTime? now}) =>
    (now ?? DateTime.now()).difference(t.updatedAt) <
    const Duration(seconds: 3);

/// True when the person turned on Android's "Remove animations".
bool motionOff(BuildContext context) => MediaQuery.disableAnimationsOf(context);

/// The focal moment: an amount that changes rolls like a numbering press.
/// Only the digits that changed move, cascading right to left like a carry.
/// At rest (and in tests) it is a plain [Text], so finders and semantics see
/// one string.
class RollingFigure extends StatefulWidget {
  const RollingFigure(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;

  @override
  State<RollingFigure> createState() => _RollingFigureState();
}

class _RollingFigureState extends State<RollingFigure>
    with SingleTickerProviderStateMixin {
  static const _total = Duration(milliseconds: 700);
  late final _c = AnimationController(vsync: this, duration: _total);
  String? _from;

  @override
  void didUpdateWidget(RollingFigure old) {
    super.didUpdateWidget(old);
    if (old.text == widget.text) return;
    if (motionOff(context)) {
      _from = null;
      return;
    }
    _from = old.text;
    _c.forward(from: 0).whenComplete(() {
      if (mounted) setState(() => _from = null);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final from = _from;
    final to = widget.text;
    final plain = Text(to, style: widget.style);
    if (from == null) return plain;
    // Columns only line up when the layout is unchanged (tabular digits);
    // a new digit or sign crossfades instead.
    if (from.length != to.length) {
      final t = CurvedAnimation(
        parent: _c,
        curve: const Interval(0, 0.36, curve: kMotionCurve),
      );
      return Semantics(
        label: to,
        child: ExcludeSemantics(
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              FadeTransition(
                opacity: ReverseAnimation(t),
                child: Text(from, style: widget.style),
              ),
              FadeTransition(opacity: t, child: plain),
            ],
          ),
        ),
      );
    }
    final n = to.length;
    // Rank of each changed column counted from the right; -1 when unchanged.
    final rank = List.filled(n, -1);
    for (var i = n - 1, r = 0; i >= 0; i--) {
      if (from[i] != to[i]) rank[i] = r++;
    }
    return Semantics(
      label: to,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < n; i++)
                rank[i] >= 0
                    ? _roll(from[i], to[i], _progress(rank[i]))
                    : Text(to[i], style: widget.style),
            ],
          ),
        ),
      ),
    );
  }

  /// The rightmost changed column starts at once; each changed column to its
  /// left starts ~45ms later, like a carry.
  double _progress(int rank) {
    final start = (rank * 0.065).clamp(0.0, 0.45);
    const span = 0.55;
    final t = ((_c.value - start) / span).clamp(0.0, 1.0);
    return kMotionCurve.transform(t);
  }

  Widget _roll(String a, String b, double t) => ClipRect(
    child: Stack(
      children: [
        FractionalTranslation(
          translation: Offset(0, -t),
          child: Text(a, style: widget.style),
        ),
        FractionalTranslation(
          translation: Offset(0, 1 - t),
          child: Text(b, style: widget.style),
        ),
      ],
    ),
  );
}

/// Shared-axis continuity for stepping between months: content slides the way
/// the person moved (direction -1 or 1), or just crossfades (0).
class ShiftSwitcher extends StatelessWidget {
  const ShiftSwitcher({
    super.key,
    required this.direction,
    required this.child,
  });
  final int direction;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final still = motionOff(context) || direction == 0;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 200),
      // Linear here so `anim` tracks elapsed time; curves are applied per child.
      switchInCurve: Curves.linear,
      switchOutCurve: Curves.linear,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, anim) {
        // Fade-through: the old view is gone (by 100ms of its 200ms exit)
        // before the new one starts (105ms in), so two months never overprint.
        final incoming = child.key == this.child.key;
        final fade = FadeTransition(
          opacity: CurvedAnimation(
            parent: anim,
            curve: incoming
                ? const Interval(0.35, 1, curve: kMotionCurve)
                : const Interval(0.5, 1, curve: Curves.easeInCubic),
          ),
          child: child,
        );
        if (still) return fade;
        final dx = 0.08 * direction * (incoming ? 1 : -1);
        return SlideTransition(
          position: Tween(
            begin: Offset(dx, 0),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: kMotionCurve)),
          child: fade,
        );
      },
      child: child,
    );
  }
}

/// A row that just arrived (a transaction saved moments ago) eases in by
/// opening its height and fading up. Rows already there render still.
class Arrival extends StatefulWidget {
  const Arrival({super.key, required this.fresh, required this.child});
  final bool fresh;
  final Widget child;

  @override
  State<Arrival> createState() => _ArrivalState();
}

class _ArrivalState extends State<Arrival> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: kMotion, value: 1);

  @override
  void initState() {
    super.initState();
    if (widget.fresh) _c.value = 0;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.value == 0) {
      motionOff(context) ? _c.value = 1 : _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: _c, curve: kMotionCurve);
    return SizeTransition(
      sizeFactor: curved,
      alignment: Alignment.topCenter,
      child: FadeTransition(opacity: curved, child: widget.child),
    );
  }
}

/// Prints its child across from the left, like ink laid down by a roller.
/// Runs once per mount; key it to re-run.
class PrintReveal extends StatelessWidget {
  const PrintReveal({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (motionOff(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: kMotion,
      curve: kMotionCurve,
      child: child,
      // A clip, not a size change: the layout around it stays put.
      builder: (_, t, child) => ClipRect(clipper: _LeftPart(t), child: child),
    );
  }
}

class _LeftPart extends CustomClipper<Rect> {
  const _LeftPart(this.t);
  final double t;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width * t, size.height);

  @override
  bool shouldReclip(_LeftPart old) => old.t != t;
}

/// Lands like a rubber stamp: a touch large and light, then pressed flat.
class StampIn extends StatelessWidget {
  const StampIn({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (motionOff(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutQuart,
      child: child,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.scale(scale: 1.25 - 0.25 * t, child: child),
      ),
    );
  }
}
