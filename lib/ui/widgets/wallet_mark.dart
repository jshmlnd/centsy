import 'package:material_ui/material_ui.dart';

import '../../domain/wallet_brands.dart';
import '../../theme.dart';

/// A wallet's mark: a printed roundel with the brand's monogram, or the
/// kind's icon for Cash and typed-in wallets.
class WalletMark extends StatelessWidget {
  const WalletMark({super.key, required this.kind, this.brand, this.size = 28});
  final WalletKind kind;
  final WalletBrand? brand;
  final double size;

  @override
  Widget build(BuildContext context) {
    final b = brand;
    final color = b?.color ?? kInk;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.10),
          border: Border.all(color: color, width: 1.4),
        ),
        child: b == null
            ? Icon(
                switch (kind) {
                  WalletKind.cash => Icons.payments_outlined,
                  WalletKind.digital => Icons.smartphone,
                  WalletKind.card => Icons.credit_card,
                },
                size: size * 0.55,
                color: kInk,
              )
            : FittedBox(
                child: Padding(
                  padding: EdgeInsets.all(size * 0.18),
                  child: Text(
                    b.monogram,
                    textScaler: TextScaler.noScaling,
                    style: figures(
                      size * 0.42,
                      weight: 700,
                      color: color,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
