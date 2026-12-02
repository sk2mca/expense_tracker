import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'common.dart';
import 'data.dart';
import 'report_screen.dart';
import 'tags_screen.dart';
import 'transactions_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ChangeNotifierProvider(
    create: (_) => AppState(AppDb())..load(),
    child: MaterialApp(
      title: 'Expense Tracker',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      home: const Shell(),
    ),
  ));
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    if (!context.watch<AppState>().loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      body: IndexedStack(index: _i, children: const [
        TransactionsScreen(),
        ReportScreen(),
        TagsScreen(),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.list_alt), label: 'Transactions'),
          NavigationDestination(icon: Icon(Icons.pie_chart_outline), label: 'Report'),
          NavigationDestination(icon: Icon(Icons.sell_outlined), label: 'Tags'),
        ],
      ),
    );
  }
}
