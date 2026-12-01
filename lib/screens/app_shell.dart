import 'package:flutter/material.dart';

import '../widgets/common.dart';
import 'history_screen.dart';
import 'home_screen.dart';

/// Home / History tabs with the dark bottom bar from the thesis figures.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  /// 0 = Home, 1 = History. Other screens set this and pop back to the shell.
  static final ValueNotifier<int> tab = ValueNotifier<int>(0);

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  @override
  void initState() {
    super.initState();
    AppShell.tab.addListener(_onTab);
  }

  void _onTab() {
    if (AppShell.tab.value == 1) HistoryScreen.reload.value++;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    AppShell.tab.removeListener(_onTab);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: AppShell.tab.value, children: const [HomeScreen(), HistoryScreen()]),
      bottomNavigationBar: AppBottomBar(index: AppShell.tab.value, onTap: (i) => AppShell.tab.value = i),
    );
  }
}
