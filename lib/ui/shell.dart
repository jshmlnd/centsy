import 'package:material_ui/material_ui.dart';

import '../data/db.dart';
import '../scan/scan_screen.dart';
import 'activity/activity_screen.dart';
import 'edit_txn/edit_txn_screen.dart';
import 'home/home_screen.dart';
import 'insights/insights_screen.dart';
import 'profile/profile_screen.dart';
import 'widgets/motion.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with SingleTickerProviderStateMixin {
  int _tab = 0;

  // Material fade-through on tab change: the new tab fades and settles from
  // slightly small. Tabs keep their state in the IndexedStack.
  late final _through = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );

  void _go(int i) {
    if (i == _tab) return;
    setState(() => _tab = i);
    if (!motionOff(context)) _through.forward(from: 0);
  }

  @override
  void dispose() {
    _through.dispose();
    super.dispose();
  }

  void _add(TxnType type) => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => EditTxnScreen(type: type)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: _through,
        builder: (_, child) {
          final t = Curves.easeOutCubic.transform(_through.value);
          return Opacity(
            opacity: t,
            child: Transform.scale(scale: 0.96 + 0.04 * t, child: child),
          );
        },
        child: IndexedStack(
          index: _tab,
          children: [
            // Only the visible tab ticks, so entrances (the Insights print, an
            // Activity arrival) wait until their tab is on screen.
            for (final (i, tab) in <Widget>[
              HomeScreen(
                onViewAll: () => _go(1),
                onDeposit: () => _add(TxnType.income),
                onWithdraw: () => _add(TxnType.expense),
                onScan: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const ScanScreen()),
                ),
              ),
              const ActivityScreen(),
              const InsightsScreen(),
              const ProfileScreen(),
            ].indexed)
              TickerMode(enabled: _tab == i, child: tab),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _add(TxnType.expense),
        tooltip: 'Add transaction',
        shape: const CircleBorder(),
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _go,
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
