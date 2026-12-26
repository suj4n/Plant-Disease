import 'package:flutter/material.dart';
import 'main_shell.dart';

/// Navigation helpers.
///
/// Page switching happens inside [MainShell] (an IndexedStack), not by pushing
/// routes, so page state survives and the back button stays predictable.
class AppNavigator {
  AppNavigator._();

  static const int homeTab = 0;
  static const int plantsTab = 1;
  static const int historyTab = 2;
  static const int profileTab = 3;

  /// Works from inside the shell and from a screen pushed on top of it (the
  /// pushed screens are popped first).
  static void goToTab(BuildContext context, int index) {
    Navigator.of(context).popUntil((route) => route.isFirst);
    MainShell.current?.setTab(index);
  }

  /// Opens the camera. With [batchId], the scan is filed under that plant.
  /// Home and History reload when it returns.
  static Future<void> goToScan(BuildContext context, {String? batchId}) async {
    await Navigator.pushNamed(context, '/scan', arguments: batchId);
    MainShell.current?.scansChanged.value++;
  }
}
