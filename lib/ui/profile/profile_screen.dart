import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/providers.dart';
import '../../domain/csv_export.dart';
import '../budgets/budgets_screen.dart';
import '../categories/categories_screen.dart';
import '../widgets/text_dialog.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _editName(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final v = await askText(context, 'Display name', current);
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
    await file.writeAsString(buildCsv(txns, cats));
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
    final alertsOn = ref.watch(settingProvider('budgetAlerts')).value != 'off';
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        children: [
          ListTile(
            key: const Key('display_name'),
            leading: const Icon(Icons.badge_outlined),
            title: const Text('Display name'),
            subtitle: Text(name),
            onTap: () => _editName(context, ref, name),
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
