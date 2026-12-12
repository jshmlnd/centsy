import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Keys on the real widgets the Home tour points at.
class TourTargets {
  final card = GlobalKey(debugLabel: 'tour card');
  final scan = GlobalKey(debugLabel: 'tour scan');
  final money = GlobalKey(debugLabel: 'tour money');
  final budget = GlobalKey(debugLabel: 'tour budget');
  final insights = GlobalKey(debugLabel: 'tour insights');

  /// Home's list, so a replayed tour can start from the top.
  final homeScroll = ScrollController();
}

final tourTargetsProvider = Provider<TourTargets>((ref) => TourTargets());

class TourStop {
  const TourStop(this.target, this.text);
  final GlobalKey target;
  final String text;
}

List<TourStop> homeTourStops(TourTargets t) => [
  TourStop(t.card, "What's left to spend this month."),
  TourStop(t.scan, 'Scan a receipt to add it in seconds.'),
  TourStop(t.money, 'Log money coming in or going out.'),
  TourStop(
    t.budget,
    "This rule fills as you spend. It turns gold at 80% and red when you're over.",
  ),
  TourStop(t.insights, 'See where your money went.'),
];
