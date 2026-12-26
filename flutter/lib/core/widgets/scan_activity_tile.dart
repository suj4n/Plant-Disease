import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'bloom.dart';

/// One past diagnosis: round leaf photo, what it was, crop and time, and a
/// confidence chip tinted by the outcome (the outcome is also spoken).
class ScanActivityTile extends StatelessWidget {
  const ScanActivityTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.confidence,
    required this.isHealthy,
    this.plant,
    this.imagePath,
    this.isIdentifiable = true,
    this.onTap,
  });

  final String title;

  /// When, e.g. "2h ago".
  final String subtitle;

  /// Whole percent, 0-100.
  final int confidence;
  final bool isHealthy;
  final String? plant;
  final String? imagePath;
  final bool isIdentifiable;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final status = !isIdentifiable ? 'Unidentified' : isHealthy ? 'Healthy' : 'Needs care';
    final meta = [
      if (plant != null && plant!.isNotEmpty) plant!,
      if (subtitle.isNotEmpty) subtitle,
    ].join(' · ');

    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          LeafPhoto(path: imagePath, plantType: plant, size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: AppTextStyles.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text(meta,
                    style: AppTextStyles.k.copyWith(color: c.muted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          if (isIdentifiable) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isHealthy ? c.mint : c.peach,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text('$confidence%',
                  style: AppTextStyles.label.copyWith(
                    fontSize: 13,
                    color: isHealthy ? c.okText : c.badText,
                  )),
            ),
          ],
        ],
      ),
    );

    return Semantics(
      label: [
        title,
        status,
        if (meta.isNotEmpty) meta,
        if (isIdentifiable) '$confidence percent confidence',
      ].join(', '),
      button: onTap != null,
      excludeSemantics: true,
      child: onTap == null ? row : InkWell(onTap: onTap, child: row),
    );
  }
}
