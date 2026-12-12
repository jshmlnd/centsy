import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/providers.dart';
import '../../domain/csv_export.dart';
import '../../domain/currency.dart';
import '../../domain/wallet_brands.dart';
import '../../theme.dart';
import '../budgets/budgets_screen.dart';
import '../categories/categories_screen.dart';
import 'currency_screen.dart';
import '../onboarding/wallet_picker.dart';
import '../widgets/wallet_mark.dart';
import '../widgets/text_dialog.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.onReplayTour});

  /// Takes the person back to Home, where the tour runs again.
  final VoidCallback? onReplayTour;

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _editName(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final v = await askText(context, 'Your name', current);
    if (v == null || v.trim().isEmpty) return;
    await ref.read(dbProvider).setSetting('displayName', v.trim());
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final db = ref.read(dbProvider);
    final txns = (await db.watchTxns().first).reversed.toList();
    final cats = await ref.read(categoryMapProvider.future);
    final name =
        'expenses-${DateFormat('yyyy-MM-dd').format(DateTime.now())}.csv';
    final file = File('${(await getTemporaryDirectory()).path}/$name');
    await file.writeAsString(
      buildCsv(txns, cats, Currency.fromCode(await db.getSetting('currency'))),
    );
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject: name,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(settingProvider('displayName')).value ?? 'My Wallet';
    final wallet = ref.watch(settingProvider('walletName')).value ?? 'Cash';
    final kind = WalletKind.fromName(
      ref.watch(settingProvider('walletKind')).value,
    );
    final brand = brandById(ref.watch(settingProvider('walletBrand')).value);
    final currency = ref.watch(currencyProvider);
    final alertsOn = ref.watch(settingProvider('budgetAlerts')).value != 'off';
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        children: [
          ListTile(
            key: const Key('display_name'),
            leading: const Icon(Icons.badge_outlined),
            title: const Text('Your name'),
            subtitle: Text(name),
            onTap: () => _editName(context, ref, name),
          ),
          ListTile(
            key: const Key('currency'),
            leading: const Icon(Icons.currency_exchange),
            title: const Text('Currency'),
            subtitle: Text('${currency.code} · ${currency.label}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, const CurrencyScreen()),
          ),
          ListTile(
            key: const Key('wallet'),
            leading: WalletMark(kind: kind, brand: brand, size: 24),
            title: const Text('Wallet'),
            subtitle: Text(wallet),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(
              context,
              Builder(
                builder: (route) => Scaffold(
                  backgroundColor: kPaper,
                  body: WalletPicker(
                    title: 'Your wallet',
                    primaryLabel: 'Save',
                    onBack: () => Navigator.of(route).pop(),
                    onDone: ([save]) async {
                      await save?.call();
                      // A second Save tap mustn't pop Profile too.
                      if (route.mounted &&
                          (ModalRoute.of(route)?.isCurrent ?? false)) {
                        Navigator.of(route).pop();
                      }
                    },
                  ),
                ),
              ),
            ),
          ),
          SwitchListTile(
            key: const Key('budget_alerts'),
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('Budget alerts'),
            subtitle: const Text('At 80% and 100% of a budget'),
            value: alertsOn,
            onChanged: (on) => ref
                .read(dbProvider)
                .setSetting('budgetAlerts', on ? 'on' : 'off'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.savings_outlined),
            title: const Text('Budgets'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, const BudgetsScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.category_outlined),
            title: const Text('Categories'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, const CategoriesScreen()),
          ),
          ListTile(
            leading: const Icon(Icons.ios_share),
            title: const Text('Export CSV'),
            subtitle: const Text('All transactions, for a spreadsheet'),
            onTap: () => _export(context, ref).catchError((Object _) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Couldn't export. Please try again."),
                  ),
                );
              }
            }),
          ),
          ListTile(
            key: const Key('replay_tour'),
            leading: const Icon(Icons.tour_outlined),
            title: const Text('Replay tour'),
            subtitle: const Text('A quick look around Home'),
            onTap: () async {
              await ref.read(dbProvider).setSetting('tourDone', 'no');
              onReplayTour?.call();
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy policy'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, const _PrivacyScreen()),
          ),
        ],
      ),
    );
  }
}

class _PrivacyScreen extends StatelessWidget {
  const _PrivacyScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Privacy policy')),
    body: const Padding(
      padding: EdgeInsets.all(20),
      child: Text('Your data stays on this phone.'),
    ),
  );
}
