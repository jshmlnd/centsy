import 'package:material_ui/material_ui.dart';

import '../../theme.dart';
import '../widgets/motion.dart';
import 'tour_targets.dart';

/// Dims the screen and rings one real widget at a time with a line about it.
/// Stops whose widget isn't there (no budget → no rule) are left out.
class SpotlightTour extends StatefulWidget {
  const SpotlightTour({super.key, required this.stops, required this.onFinish});
  final List<TourStop> stops;
  final VoidCallback onFinish;

  @override
  State<SpotlightTour> createState() => _SpotlightTourState();
}

class _SpotlightTourState extends State<SpotlightTour> {
  List<TourStop> _stops = const [];
  int _i = 0;
  Rect? _hole;

  static bool _present(TourStop s) {
    final box = s.target.currentContext?.findRenderObject();
    return box is RenderBox &&
        box.hasSize &&
        box.size.width >= 1 &&
        box.size.height >= 1;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _stops = widget.stops.where(_present).toList();
      if (_stops.isEmpty) return widget.onFinish();
      _show(0);
    });
  }

  Future<void> _show(int i) async {
    final ctx = _stops[i].target.currentContext;
    if (ctx == null) return;
    await Scrollable.ensureVisible(
      ctx,
      alignment: 0.5,
      duration: motionOff(context) ? Duration.zero : kMotion,
      curve: kMotionCurve,
    );
    if (!mounted || !ctx.mounted) return;
    final box = ctx.findRenderObject()! as RenderBox;
    final me = context.findRenderObject()! as RenderBox;
    final topLeft = box.localToGlobal(Offset.zero, ancestor: me);
    setState(() {
      _i = i;
      _hole = (topLeft & box.size).inflate(8);
    });
  }

  @override
  Widget build(BuildContext context) {
    final hole = _hole;
    if (hole == null) {
      // Block the screen while the first stop is measured.
      return const ModalBarrier(dismissible: false);
    }
    final last = _i == _stops.length - 1;
    final stop = _stops[_i];
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final above = hole.top - pad.top - 12;
    final under = size.height - pad.bottom - hole.bottom - 12;
    // The card goes on the roomier side and never past the screen; when
    // neither side has room it sits at the bottom, over the dimmed area.
    final roomy = above > 160 || under > 160;
    final below = under >= above;
    final top = !roomy
        ? pad.top + 12
        : (below ? hole.bottom + 12 : pad.top + 12);
    final bottom = !roomy
        ? pad.bottom + 12
        : (below ? pad.bottom + 12 : size.height - hole.top + 12);
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: TweenAnimationBuilder<Rect?>(
              tween: RectTween(end: hole),
              duration: motionOff(context) ? Duration.zero : kMotion,
              curve: kMotionCurve,
              builder: (_, r, _) => CustomPaint(painter: _Dim(r ?? hole)),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          top: top,
          bottom: bottom,
          child: Align(
            alignment: roomy && below
                ? Alignment.topCenter
                : Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Semantics(
                liveRegion: true,
                label: 'Step ${_i + 1} of ${_stops.length}. ${stop.text}',
                child: Material(
                  color: kPaper,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 12, 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(
                          child: SingleChildScrollView(
                            child: ExcludeSemantics(
                              child: Text(
                                stop.text,
                                style: const TextStyle(
                                  color: kInk,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          alignment: WrapAlignment.end,
                          spacing: 4,
                          children: [
                            ExcludeSemantics(
                              child: Text(
                                'Step ${_i + 1} of ${_stops.length}',
                                style: const TextStyle(
                                  color: kInkSoft,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 24),
                            TextButton(
                              onPressed: widget.onFinish,
                              child: const Text('Skip'),
                            ),
                            FilledButton(
                              key: const Key('tour_next'),
                              onPressed: last
                                  ? widget.onFinish
                                  : () => _show(_i + 1),
                              child: Text(last ? 'Done' : 'Next'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Dim extends CustomPainter {
  _Dim(this.hole);
  final Rect hole;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(hole, const Radius.circular(12)));
    canvas.drawPath(path, Paint()..color = kInk.withValues(alpha: 0.7));
  }

  @override
  bool shouldRepaint(_Dim old) => old.hole != hole;
}
