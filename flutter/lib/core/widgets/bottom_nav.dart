import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Floating pill: Home · Scan · Plants · Profile. History lives inside Plants
/// (Plants | History switch), so the bar offers Scan in its place. The active
/// item shows its label; the others are icons with a spoken label.
class PlantDocBottomNav extends StatelessWidget {
  const PlantDocBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.onScanTap,
  });

  /// Shell index: 0 home, 1 plants, 2 history, 3 profile.
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onScanTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final items = [
      (Icons.home_rounded, 'Home', currentIndex == 0, () => onTap(0)),
      (Icons.photo_camera_outlined, 'Scan', false, onScanTap),
      (Icons.eco_outlined, 'Plants', currentIndex == 1 || currentIndex == 2, () => onTap(1)),
      (Icons.person_outline_rounded, 'Profile', currentIndex == 3, () => onTap(3)),
    ];
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(18, 0, 18, 16),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: c.tile,
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.5 : 0.14),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final (icon, label, on, tap) in items)
                Flexible(
                  flex: on ? 2 : 1,
                  child: Semantics(
                    button: true,
                    selected: on,
                    label: label,
                    excludeSemantics: true,
                    child: Material(
                      color: on ? c.green : Colors.transparent,
                      shape: const StadiumBorder(),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: tap,
                        child: Container(
                          height: 46,
                          constraints: const BoxConstraints(minWidth: 52),
                          padding: EdgeInsets.symmetric(horizontal: on ? 16 : 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(icon, size: 22, color: on ? c.onGreen : c.muted),
                              if (on) ...[
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    label,
                                    maxLines: 1,
                                    overflow: TextOverflow.fade,
                                    softWrap: false,
                                    style: AppTextStyles.label.copyWith(fontSize: 14, color: c.onGreen),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
