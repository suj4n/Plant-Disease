import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'bloom.dart';

enum HealthStatus { healthy, diseased, unidentified }

/// Outcome as words on a tinted pill; colour only reinforces it.
class HealthStatusBadge extends StatelessWidget {
  const HealthStatusBadge({super.key, required this.status});

  final HealthStatus status;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (label, bg, fg) = switch (status) {
      HealthStatus.healthy => ('Looks healthy', c.mint, c.okText),
      HealthStatus.diseased => ('Needs care', c.peach, c.badText),
      HealthStatus.unidentified => ('Unidentified', c.unkBg, c.unkText),
    };
    return Pill(label, bg: bg, fg: fg);
  }
}

/// How sure the model is. Always green, never coloured by the finding: a
/// confident *healthy* result is not alarming.
class ConfidenceIndicator extends StatelessWidget {
  const ConfidenceIndicator({super.key, required this.percent, this.label = 'AI confidence'});

  /// Whole percent, 0-100.
  final int percent;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      label: '$label $percent percent',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTextStyles.k.copyWith(color: c.muted)),
          Text('$percent%', style: AppTextStyles.number),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (percent / 100).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: dark ? c.track : Colors.white,
              color: c.green,
            ),
          ),
        ],
      ),
    );
  }
}

/// Agronomic severity, independent of model confidence.
class RiskLevelBar extends StatelessWidget {
  const RiskLevelBar({super.key, required this.level});

  /// 'low' | 'medium' | 'high'; anything else reads as medium.
  final String level;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (steps, color, label) = switch (level.toLowerCase()) {
      'low' => (1, c.green, 'Low risk'),
      'high' => (3, c.riskHigh, 'High risk'),
      _ => (2, c.riskMedium, 'Medium risk'),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Risk', style: AppTextStyles.k.copyWith(color: c.muted)),
        Text(label, style: AppTextStyles.figure),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < 3; i++)
              Expanded(
                child: Container(
                  height: 8,
                  margin: EdgeInsets.only(left: i == 0 ? 0 : 5),
                  decoration: BoxDecoration(
                    color: i < steps ? color : (dark ? c.track : Colors.white),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
