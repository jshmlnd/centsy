import 'package:material_ui/material_ui.dart';

import '../data/db.dart';
import '../scan/scan_screen.dart';
import 'activity/activity_screen.dart';
import 'edit_txn/edit_txn_screen.dart';
import 'home/home_screen.dart';
import 'insights/insights_screen.dart';
import 'profile/profile_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  void _add(TxnType type) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => EditTxnScreen(type: type)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          HomeScreen(
            onViewAll: () => setState(() => _tab = 1),
            onDeposit: () => _add(TxnType.income),
            onWithdraw: () => _add(TxnType.expense),
            onScan: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const ScanScreen())),
          ),
          const ActivityScreen(),
          const InsightsScreen(),
          const ProfileScreen(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _add(TxnType.expense),
        tooltip: 'Add transaction',
        shape: const CircleBorder(),
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Activity',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'Insights',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
