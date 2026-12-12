import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// Moves onboarding one step on. [save] runs first, inside the same guard,
/// so a double tap can't save twice or skip a step.
typedef StepNext = Future<void> Function([Future<void> Function()? save]);

/// One onboarding step: progress rule, Back, title, scrolling body, and the
/// primary button pinned within thumb reach.
class StepScaffold extends StatelessWidget {
  const StepScaffold({
    super.key,
    required this.index,
    required this.title,
    this.subtitle,
    required this.body,
    required this.primaryLabel,
    required this.onPrimary,
    this.onBack,
    this.secondary,
  });

  /// 1–4 draws the progress rule; null hides it (Welcome, Profile).
  final int? index;
  final String title;
  final String? subtitle;
  final Widget body;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final VoidCallback? onBack;
  final Widget? secondary;

  static const steps = 4;

  @override
  Widget build(BuildContext context) {
    final i = index;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            if (i != null)
              Semantics(
                label: 'Step $i of $steps',
                child: Row(
                  children: [
                    for (var s = 1; s <= steps; s++) ...[
                      if (s > 1) const SizedBox(width: 6),
                      Expanded(
                        child: Container(
                          height: 3,
                          color: s <= i ? kInk : kRule,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            SizedBox(
              height: 48,
              child: Align(
                alignment: Alignment.centerLeft,
                child: onBack == null
                    ? null
                    : IconButton(
                        tooltip: 'Back',
                        onPressed: onBack,
                        icon: const Icon(Icons.arrow_back),
                      ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    Text(title, style: figures(30, color: kInk)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        subtitle!,
                        style: const TextStyle(color: kInkSoft, fontSize: 15),
                      ),
                    ],
                    const SizedBox(height: 28),
                    body,
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            ?secondary,
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: FilledButton(
                key: const Key('onboarding_primary'),
                onPressed: onPrimary,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
                child: Text(primaryLabel, textAlign: TextAlign.center),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
