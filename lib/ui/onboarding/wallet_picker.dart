import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../domain/currency.dart';
import '../../domain/wallet_brands.dart';
import '../../theme.dart';
import '../widgets/wallet_mark.dart';
import 'step_scaffold.dart';

/// Picks the wallet the Home card is labelled with: Cash, or a digital bank /
/// wallet or bank card from the chosen currency's list, or one typed in.
/// Used as an onboarding step and from Profile.
class WalletPicker extends ConsumerStatefulWidget {
  const WalletPicker({
    super.key,
    required this.onDone,
    this.onBack,
    this.index,
    this.primaryLabel = 'Continue',
    this.title = 'Set up your first wallet',
  });

  /// Called with the save; onboarding runs it inside its step guard.
  final StepNext onDone;
  final VoidCallback? onBack;
  final int? index;
  final String primaryLabel;
  final String title;

  @override
  ConsumerState<WalletPicker> createState() => _WalletPickerState();
}

class _WalletPickerState extends ConsumerState<WalletPicker> {
  WalletKind? _kind;
  String? _brand;
  Currency _currency = Currency.php;
  final _other = TextEditingController();

  @override
  void initState() {
    super.initState();
    _other.addListener(() => setState(() {}));
    _load();
  }

  Future<void> _load() async {
    final db = ref.read(dbProvider);
    final currency = await db.getSetting('currency');
    final kind = await db.getSetting('walletKind');
    final brand = await db.getSetting('walletBrand');
    final name = await db.getSetting('walletName');
    if (!mounted) return;
    setState(() {
      _currency = Currency.fromCode(currency);
      if (kind == null) return;
      _kind = WalletKind.fromName(kind);
      if (_kind == WalletKind.cash) return;
      _brand = brand == null || brand.isEmpty ? null : brand;
      if (_brand == 'other') _other.text = name ?? '';
    });
  }

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  (String brand, String name)? get _choice {
    final other = _other.text.trim();
    return switch ((_kind, _brand)) {
      (WalletKind.cash, _) => ('', 'Cash'),
      (_, 'other') when other.isNotEmpty => ('other', other),
      (final k?, final id?) => switch (brandsFor(
        _currency,
        k,
      ).where((b) => b.id == id).firstOrNull) {
        final b? => (id, b.name),
        null => null,
      },
      _ => null,
    };
  }

  Future<void> _save(String brand, String name) async {
    final db = ref.read(dbProvider);
    await db.setSetting('walletKind', _kind!.name);
    await db.setSetting('walletBrand', brand);
    await db.setSetting('walletName', name);
  }

  @override
  Widget build(BuildContext context) {
    final kind = _kind;
    final choice = _choice;
    return StepScaffold(
      index: widget.index,
      title: widget.title,
      subtitle: "Just a name and a mark. It doesn't connect to anything.",
      onBack: widget.onBack,
      primaryLabel: widget.primaryLabel,
      onPrimary: choice == null
          ? null
          : () => widget.onDone(() => _save(choice.$1, choice.$2)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (k, label) in const [
            (WalletKind.cash, 'Cash'),
            (WalletKind.digital, 'Digital bank or wallet'),
            (WalletKind.card, 'Bank card'),
          ]) ...[
            _Choice(
              key: Key('kind_${k.name}'),
              mark: WalletMark(kind: k),
              label: label,
              selected: kind == k,
              onTap: () => setState(() {
                if (_kind != k) _brand = null;
                _kind = k;
              }),
            ),
            const SizedBox(height: 8),
          ],
          if (kind != null && kind != WalletKind.cash) ...[
            const SizedBox(height: 16),
            Text(
              kind == WalletKind.digital
                  ? 'Which bank or wallet?'
                  : 'Which bank?',
              style: const TextStyle(
                color: kInkSoft,
                fontSize: 13,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 8),
            for (final b in brandsFor(_currency, kind)) ...[
              _Choice(
                key: Key('brand_${b.id}'),
                mark: WalletMark(kind: kind, brand: b),
                label: b.name,
                selected: _brand == b.id,
                onTap: () => setState(() => _brand = b.id),
              ),
              const SizedBox(height: 8),
            ],
            _Choice(
              key: const Key('brand_other'),
              mark: WalletMark(kind: kind),
              label: 'Other',
              selected: _brand == 'other',
              onTap: () => setState(() => _brand = 'other'),
            ),
            if (_brand == 'other') ...[
              const SizedBox(height: 12),
              TextField(
                key: const Key('other_field'),
                controller: _other,
                maxLength: 24,
                autofocus: _other.text.isEmpty,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Wallet name'),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.mark,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final Widget mark;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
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
              mark,
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: kInk,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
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
