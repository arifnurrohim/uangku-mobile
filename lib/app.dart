import 'package:flutter/material.dart' hide Text;
import 'core/app_text.dart';
import 'package:provider/provider.dart';

import 'core/i18n.dart';
import 'core/theme.dart';
import 'state/app_state.dart';
import 'ui/budget_page.dart';
import 'ui/chart_page.dart';
import 'ui/dashboard_page.dart';
import 'ui/history_page.dart';
import 'ui/login_page.dart';
import 'ui/more_page.dart';
import 'ui/transaction_form_page.dart';

class UangKuApp extends StatelessWidget {
  const UangKuApp({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return MaterialApp(
      title: 'UangKu',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: state.themeName == 'catppuccin'
          ? buildCatppuccinTheme()
          : buildAppTheme(Brightness.dark),
      themeMode: state.themeMode,
      home: state.isLoggedIn ? const HomeShell() : const LoginPage(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _titles = ['Ringkasan', 'Riwayat', 'Grafik', 'Anggaran', 'Lainnya'];
  static const _pages = [
    DashboardPage(),
    HistoryPage(),
    ChartPage(),
    BudgetPage(),
    MorePage(),
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final showBudget = state.budgetEnabled;
    final visibleIndices = [0, 1, 2, if (showBudget) 3, 4];
    final effectiveIndex = !showBudget && _index == 3 ? 4 : _index;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _titles[effectiveIndex],
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        titleSpacing: 20,
        actions: [
          if (state.addButtonPosition == 'header')
            IconButton(
              onPressed: _addTransaction,
              tooltip: tr('Catat transaksi'),
              icon: const Icon(Icons.add_rounded),
            ),
          if (state.pending > 0)
            Padding(
              padding: const EdgeInsets.only(right: 2),
              child: Badge(
                label: Text('${state.pending}'),
                child: const Icon(Icons.cloud_upload_outlined),
              ),
            ),
          IconButton(
            onPressed: state.syncing ? null : () => state.syncNow(),
            tooltip: tr('Sinkron sekarang'),
            icon: state.syncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: IndexedStack(index: effectiveIndex, children: _pages),
      floatingActionButton: state.addButtonPosition == 'header'
          ? null
          : FloatingActionButton.extended(
              onPressed: _addTransaction,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Catat'),
            ),
      floatingActionButtonLocation: state.addButtonPosition == 'left'
          ? FloatingActionButtonLocation.startFloat
          : FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: NavigationBar(
        selectedIndex: visibleIndices.indexOf(effectiveIndex),
        onDestinationSelected: (value) => setState(() => _index = visibleIndices[value]),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard_rounded),
            label: tr('Ringkasan'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long_rounded),
            label: tr('Riwayat'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart_outlined),
            selectedIcon: const Icon(Icons.bar_chart_rounded),
            label: tr('Grafik'),
          ),
          if (showBudget)
            NavigationDestination(
              icon: const Icon(Icons.savings_outlined),
              selectedIcon: const Icon(Icons.savings_rounded),
              label: tr('Anggaran'),
            ),
          NavigationDestination(
            icon: const Icon(Icons.more_horiz_rounded),
            selectedIcon: const Icon(Icons.more_rounded),
            label: tr('Lainnya'),
          ),
        ],
      ),
    );
  }

  void _addTransaction() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const TransactionFormPage()),
    );
  }
}
