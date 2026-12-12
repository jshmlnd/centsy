import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/currency.dart';
import '../../theme.dart';
import '../onboarding/step_scaffold.dart';
import '../widgets/currency_row.dart';

/// Changes the main currency. Amounts are relabelled, never converted, so it
/// asks first.
class CurrencyScreen extends ConsumerStatefulWidget {
  const CurrencyScreen({super.key});

  @override
  ConsumerState<CurrencyScreen> createState() => _CurrencyScreenState();
}

class _CurrencyScreenState extends ConsumerState<CurrencyScreen> {
  Currency? _picked;
  bool _saving = false;

  Future<void> _save(Currency current, Currency picked) async {
    if (_saving) return;
    final nav = Navigator.of(context);
    if (picked == current) {
      nav.pop();
      return;
    }
    final rounds = picked.decimals != current.decimals;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Change to ${picked.label}?'),
        content: Text(
          'Amounts will be relabelled, not converted.'
          '${rounds ? ' Cents will be rounded.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(d).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(d).pop(true),
            child: const Text('Change'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _saving = true);
    await ref.read(dbProvider).changeCurrency(picked);
    if (mounted) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(currencyProvider);
    final picked = _picked ?? current;
    return Scaffold(
      backgroundColor: kPaper,
      body: StepScaffold(
        index: null,
        title: 'Main currency',
        subtitle: 'Every amount and budget uses it.',
        onBack: () => Navigator.of(context).pop(),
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
        primaryLabel: 'Save',
        onPrimary: _saving ? null : () => _save(current, picked),
      ),
    );
  }
}
