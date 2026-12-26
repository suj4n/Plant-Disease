import 'package:flutter/material.dart';

import '../../screens/history_screen.dart';
import '../../screens/home_screen.dart';
import '../../screens/plant_tracker_screen.dart';
import '../../screens/profile_screen.dart';
import '../widgets/bottom_nav.dart';
import 'app_navigator.dart';

/// Hosts the primary pages in an [IndexedStack] so each keeps its state.
/// Plants and History are two pages behind one nav item, switched by the
/// Plants | History control at the top of each.
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  /// The live shell. Screens pushed on top of it (result, plant detail) are
  /// not its descendants, so they reach it through here.
  static MainShellState? current;

  @override
  State<MainShell> createState() => MainShellState();
}

class MainShellState extends State<MainShell> {
  late int _index = widget.initialIndex;

  /// Bumped when a scan finishes, so Home and History reload.
  final scansChanged = ValueNotifier<int>(0);

  int get index => _index;

  void setTab(int value) {
    if (value == _index || value < 0 || value > 3) return;
    setState(() => _index = value);
  }

  @override
  void initState() {
    super.initState();
    MainShell.current = this;
  }

  @override
  void dispose() {
    if (MainShell.current == this) MainShell.current = null;
    scansChanged.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Back from any page other than Home returns to Home first.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _index != 0) setTab(0);
      },
      child: Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: _index,
          children: const [
            HomeScreen(),
            PlantTrackerScreen(),
            HistoryScreen(),
            ProfileScreen(),
          ],
        ),
        bottomNavigationBar: PlantDocBottomNav(
          currentIndex: _index,
          onTap: setTab,
          onScanTap: () => AppNavigator.goToScan(context),
        ),
      ),
    );
  }
}
