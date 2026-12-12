import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'data/providers.dart';
import 'theme.dart';
import 'ui/onboarding/onboarding_flow.dart';
import 'ui/shell.dart';
import 'ui/widgets/currency_scope.dart';

class ExpenseApp extends ConsumerWidget {
  const ExpenseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Centsy',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      // Above the Navigator, so pushed screens and dialogs see it too.
      builder: (context, child) =>
          CurrencyScope(currency: ref.watch(currencyProvider), child: child!),
      home: const AppGate(),
    );
  }
}

/// Onboarding until it's finished, then the app.
class AppGate extends ConsumerWidget {
  const AppGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboarded = ref.watch(settingProvider('onboarded'));
    if (!onboarded.hasValue) return const Scaffold(backgroundColor: kPaper);
    if (onboarded.value != 'yes') return const OnboardingFlow();
    return const Shell();
  }
}
