import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/currency.dart';
import '../widgets/currency_row.dart';
import 'step_scaffold.dart';

class CurrencyStep extends ConsumerStatefulWidget {
  const CurrencyStep({super.key, required this.onNext, required this.onBack});
  final StepNext onNext;
  final VoidCallback onBack;

  @override
  ConsumerState<CurrencyStep> createState() => _CurrencyStepState();
}

class _CurrencyStepState extends ConsumerState<CurrencyStep> {
  Currency? _picked;

  @override
  void initState() {
    super.initState();
    ref.read(dbProvider).getSetting('currency').then((v) {
      if (!mounted || _picked != null) return;
      setState(
        () => _picked = v != null
            ? Currency.fromCode(v)
            : defaultCurrencyFor(
                PlatformDispatcher.instance.locale.countryCode,
              ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final picked = _picked;
    return StepScaffold(
      index: 2,
      title: 'Choose your main currency',
      subtitle: 'Every amount and budget uses it.',
      body: Column(
        children: [
          for (final c in Currency.values) ...[
            CurrencyRow(
              currency: c,
              selected: c == picked,
              onTap: () => setState(() => _picked = c),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
      primaryLabel: 'Continue',
      onBack: widget.onBack,
      onPrimary: picked == null
          ? null
          : () => widget.onNext(
              () => ref.read(dbProvider).changeCurrency(picked),
            ),
    );
  }
}
