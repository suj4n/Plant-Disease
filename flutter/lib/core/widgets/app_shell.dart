import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Body of a page inside [MainShell]: safe area plus optional pull-to-refresh.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.body, this.onRefresh});

  final Widget body;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final content = SafeArea(bottom: false, child: body);
    if (onRefresh == null) return content;
    return RefreshIndicator(
      onRefresh: onRefresh!,
      color: context.c.green,
      backgroundColor: context.c.tile,
      child: content,
    );
  }
}

/// Scrolling page column with the standard margins and room for the
/// floating nav.
class AppScrollBody extends StatelessWidget {
  const AppScrollBody({super.key, required this.children, this.withNav = true});

  final List<Widget> children;
  final bool withNav;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      // Always scrollable so pull-to-refresh works on a short page too.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        withNav ? AppSpacing.navClearance : AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            children[i],
          ],
        ],
      ),
    );
  }
}
