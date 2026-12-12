import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/currency.dart';
import '../../theme.dart';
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
            _CurrencyRow(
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
              () => ref.read(dbProvider).setSetting('currency', picked.code),
            ),
    );
  }
}

class _CurrencyRow extends StatelessWidget {
  const _CurrencyRow({
    required this.currency,
    required this.selected,
    required this.onTap,
  });
  final Currency currency;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        key: Key('currency_${currency.code}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: selected ? kInk : kRule,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 52,
                child: Text(
                  currency.symbol,
                  style: figures(20, weight: 700, color: kInk),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currency.code,
                      style: const TextStyle(
                        color: kInk,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      currency.label,
                      style: const TextStyle(color: kInkSoft, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? kInk : kRule,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
