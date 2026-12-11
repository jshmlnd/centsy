import 'package:material_ui/material_ui.dart';

import 'theme.dart';

class ExpenseApp extends StatelessWidget {
  const ExpenseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Expense Tracker',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      home: const Scaffold(body: Center(child: Text('Expense Tracker'))),
    );
  }
}
