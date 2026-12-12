import 'package:material_ui/material_ui.dart';

import '../../theme.dart';
import 'step_scaffold.dart';

class WelcomeStep extends StatelessWidget {
  const WelcomeStep({super.key, required this.onNext});
  final StepNext onNext;

  @override
  Widget build(BuildContext context) {
    return StepScaffold(
      index: null,
      title: 'Know where your money went.',
      subtitle:
          'Log spending by hand or scan a receipt. Your data stays on this '
          'phone unless you sign in.',
      body: const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 52,
            child: OutlinedButton(
              onPressed: null,
              child: Text('Continue with Google'),
            ),
          ),
          SizedBox(height: 12),
          SizedBox(
            height: 52,
            child: OutlinedButton(
              onPressed: null,
              child: Text('Continue with Apple'),
            ),
          ),
          SizedBox(height: 12),
          Text(
            'Sign-in and cloud backup are coming soon.',
            textAlign: TextAlign.center,
            style: TextStyle(color: kInkSoft, fontSize: 13),
          ),
        ],
      ),
      primaryLabel: 'Continue offline',
      onPrimary: () => onNext(),
    );
  }
}
