import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../platform/notifications.dart';
import '../../theme.dart';
import 'step_scaffold.dart';

class AlertsStep extends ConsumerWidget {
  const AlertsStep({super.key, required this.onDone, required this.onBack});
  final StepNext onDone;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> asked() =>
        ref.read(dbProvider).setSetting('notificationsAsked', 'yes');
    return StepScaffold(
      index: 4,
      title: 'Get a heads-up before you overspend',
      body: const Column(
        children: [
          _Line(
            icon: Icons.notifications_outlined,
            color: kWarnText,
            text: 'At 80% of a budget, a gentle warning.',
          ),
          SizedBox(height: 14),
          _Line(
            icon: Icons.notifications_active_outlined,
            color: kRed,
            text: "At 100%, a note that you're over.",
          ),
        ],
      ),
      onBack: onBack,
      primaryLabel: 'Allow notifications',
      onPrimary: () => onDone(() async {
        await ref.read(alertNotifierProvider).requestPermission();
        await asked();
      }),
      secondary: TextButton(
        onPressed: () => onDone(asked),
        child: const Text('Not now'),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.color, required this.text});
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: color),
      const SizedBox(width: 14),
      Expanded(
        child: Text(text, style: const TextStyle(color: kInk, fontSize: 16)),
      ),
    ],
  );
}
