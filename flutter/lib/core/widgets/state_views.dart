import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'bloom.dart';

/// Every list screen is in exactly one of these.
enum ViewStatus { loading, ready, empty, error }

/// "Nothing here yet", with a way forward.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.footer,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tile(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: c.mint, shape: BoxShape.circle),
            child: Icon(icon, size: 24, color: c.okText),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(title, style: AppTextStyles.title.copyWith(fontSize: 17)),
          const SizedBox(height: AppSpacing.xxs),
          Text(message, style: AppTextStyles.k.copyWith(color: c.muted, fontSize: 14)),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.md),
            ElevatedButton(
              onPressed: onAction,
              style: ElevatedButton.styleFrom(minimumSize: const Size(64, 44)),
              child: Text(actionLabel!),
            ),
          ],
          if (footer != null) ...[
            const SizedBox(height: AppSpacing.md),

            footer!,
          ],
        ],
      ),
    );
  }
}

/// A failure in words a person can act on. Never a raw exception.
class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    required this.message,
    this.title = 'Something went wrong',
    this.onRetry,
    this.retryLabel = 'Try again',
  });

  final String message;
  final String title;
  final VoidCallback? onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tile(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.cloud_off_rounded, size: 28, color: c.red),
          const SizedBox(height: AppSpacing.sm),
          Text(title, style: AppTextStyles.title.copyWith(fontSize: 17)),
          const SizedBox(height: AppSpacing.xxs),
          Text(message, style: AppTextStyles.k.copyWith(color: c.muted, fontSize: 14)),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(retryLabel),
            ),
          ],
        ],
      ),
    );
  }
}

/// Placeholder rows shaped like the content, so nothing jumps when it lands.
class LoadingState extends StatefulWidget {
  const LoadingState({super.key, this.rows = 3, this.rowHeight = 72});

  final int rows;
  final double rowHeight;

  @override
  State<LoadingState> createState() => _LoadingStateState();
}

class _LoadingStateState extends State<LoadingState>
    with SingleTickerProviderStateMixin {
  // Created in initState, not lazily: under reduced motion build never reads
  // it, and a lazy field would first be created inside dispose().
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final animate = !MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'Loading',
      child: Column(
        children: [
          for (var i = 0; i < widget.rows; i++)
            Builder(builder: (context) {
              final box = Container(
                height: widget.rowHeight,
                margin: const EdgeInsets.only(bottom: AppSpacing.gap),
                decoration: BoxDecoration(
                  color: context.c.tile,
                  borderRadius: BorderRadius.circular(AppSpacing.tile),
                ),
              );
              if (!animate) return box;
              return FadeTransition(
                opacity: Tween(begin: 0.5, end: 1.0).animate(_controller),
                child: box,
              );
            }),
        ],
      ),
    );
  }
}
