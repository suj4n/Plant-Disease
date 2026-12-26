import 'dart:io';

import 'package:flutter/material.dart';

import '../constants/app_stats.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// The small set of Bloom primitives every screen is built from.

/// A soft, round tile. White by default; pass a tint to group content.
class Tile extends StatelessWidget {
  const Tile({
    super.key,
    required this.child,
    this.color,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
    this.semanticLabel,
    this.border,
  });

  final Widget child;
  final Color? color;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final String? semanticLabel;
  final BorderSide? border;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.tile),
      side: border ?? BorderSide.none,
    );
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) content = InkWell(onTap: onTap, customBorder: shape, child: content);
    final tile = Material(
      color: color ?? context.c.tile,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: content,
    );
    if (semanticLabel == null) return tile;
    return Semantics(button: onTap != null, label: semanticLabel, excludeSemantics: true, child: tile);
  }
}

/// Two tiles side by side, equal height.
class TwoUp extends StatelessWidget {
  const TwoUp({super.key, required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: left),
            const SizedBox(width: AppSpacing.gap),
            Expanded(child: right),
          ],
        ),
      );
}

/// 44px round button: back, edit, copy, add.
class CircleButton extends StatelessWidget {
  const CircleButton({
    super.key,
    required this.tooltip,
    required this.onTap,
    this.icon,
    this.child,
    this.filled = false,
    this.size = 44,
  });

  final String tooltip;
  final VoidCallback? onTap;
  final IconData? icon;
  final Widget? child;
  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = filled ? c.onGreen : c.ink;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        child: Material(
          color: filled ? c.green : c.tile,
          shape: CircleBorder(side: filled ? BorderSide.none : BorderSide(color: c.line)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox.square(
              dimension: size,
              child: Center(
                child: IconTheme(
                  data: IconThemeData(color: fg, size: 22),
                  child: DefaultTextStyle.merge(
                    style: AppTextStyles.figure.copyWith(color: fg),
                    child: child ?? Icon(icon),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Back · title · optional action, for pushed screens.
class TopBar extends StatelessWidget {
  const TopBar({super.key, this.title, this.trailing, this.onBack});

  final String? title;
  final Widget? trailing;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleButton(
          tooltip: 'Back',
          icon: Icons.arrow_back_rounded,
          onTap: onBack ?? () => Navigator.maybePop(context),
        ),
        Expanded(
          child: title == null
              ? const SizedBox.shrink()
              : Semantics(
                  header: true,
                  child: Text(title!, textAlign: TextAlign.center, style: AppTextStyles.bar),
                ),
        ),
        trailing ?? const SizedBox(width: 44),
      ],
    );
  }
}

/// Big greeting-style page title with a muted line under it.
class PageTitle extends StatelessWidget {
  const PageTitle({super.key, required this.title, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text(title, style: AppTextStyles.hi)),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: AppTextStyles.k.copyWith(color: context.c.muted)),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 10), trailing!],
      ],
    );
  }
}

/// Pill segmented control: Plants | History, Light | Dark | System.
class Seg<T> extends StatelessWidget {
  const Seg({super.key, required this.options, required this.selected, required this.onChanged});

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: dark ? c.tile : c.track,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          for (final e in options.entries)
            Expanded(
              child: Semantics(
                button: true,
                selected: e.key == selected,
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => onChanged(e.key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: e.key == selected ? (dark ? c.line : c.tile) : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      e.value,
                      style: AppTextStyles.label.copyWith(
                        fontSize: 14,
                        color: e.key == selected ? c.ink : c.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small rounded label: "Needs care", "Scan due today".
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, required this.bg, required this.fg});

  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Text(text, style: AppTextStyles.label.copyWith(fontSize: 13, color: fg)),
      );
}

/// Round photo of a crop, with an optional ring (orange = scan due).
class CropAvatar extends StatelessWidget {
  const CropAvatar({super.key, required this.plantType, this.size = 48, this.ring});

  final String plantType;
  final double size;
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: ring ?? context.c.line, width: ring == null ? 2 : 3),
        ),
        child: ClipOval(
          child: Image.asset(
            AppStats.cropByName(plantType).image,
            fit: BoxFit.cover,
            cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
            errorBuilder: (_, __, ___) => ColoredBox(
              color: context.c.track,
              child: Icon(Icons.eco_outlined, size: size * 0.5, color: context.c.muted),
            ),
          ),
        ),
      ),
    );
  }
}

/// The user's own leaf photo; falls back to the crop photo when the file is
/// gone (cleared cache, restored phone).
class LeafPhoto extends StatelessWidget {
  const LeafPhoto({
    super.key,
    required this.path,
    this.plantType,
    this.size = 48,
    this.width,
    this.height,
    this.radius,
    this.semanticLabel,
  });

  final String? path;
  final String? plantType;

  /// Round photo of this diameter, unless [width]/[height] are given.
  final double size;
  final double? width;
  final double? height;
  final double? radius;
  final String? semanticLabel;

  static bool exists(String? p) =>
      p != null && p.isNotEmpty && !p.startsWith('http') && File(p).existsSync();

  @override
  Widget build(BuildContext context) {
    final w = width ?? size;
    final h = height ?? size;
    final round = width == null && height == null;
    Widget fallback() => plantType != null && plantType!.isNotEmpty
        ? Image.asset(AppStats.cropByName(plantType!).image, width: w, height: h, fit: BoxFit.cover)
        : Container(
            width: w,
            height: h,
            color: context.c.track,
            child: Icon(Icons.eco_outlined, color: context.c.muted),
          );
    final image = exists(path)
        ? Image.file(
            File(path!),
            width: w,
            height: h,
            fit: BoxFit.cover,
            // Full-width covers pass an infinite width, so decode by height then.
            cacheWidth: w.isFinite ? (w * MediaQuery.devicePixelRatioOf(context)).round() : null,
            cacheHeight: w.isFinite ? null : (h * MediaQuery.devicePixelRatioOf(context)).round(),
            errorBuilder: (_, __, ___) => fallback(),
          )
        : fallback();
    final clipped = round
        ? ClipOval(child: image)
        : ClipRRect(borderRadius: BorderRadius.circular(radius ?? 0), child: image);
    return semanticLabel == null
        ? ExcludeSemantics(child: clipped)
        : Semantics(image: true, label: semanticLabel, child: clipped);
  }
}

/// Green circle with a person's initial, or a person icon for a guest.
class InitialAvatar extends StatelessWidget {
  const InitialAvatar({super.key, required this.name, this.size = 44});

  final String? name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = name?.trim() ?? '';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.green, shape: BoxShape.circle),
      child: t.isEmpty
          ? Icon(Icons.person_outline_rounded, size: size * 0.5, color: c.onGreen)
          : Text(t.characters.first.toUpperCase(),
              style: AppTextStyles.figure.copyWith(fontSize: size * 0.42, color: c.onGreen)),
    );
  }
}

/// Leaf mark + "PlantDoc".
class AppLogo extends StatelessWidget {
  const AppLogo({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      header: true,
      label: 'PlantDoc',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: c.green, borderRadius: BorderRadius.circular(12)),
            child: Icon(Icons.eco_rounded, color: c.onGreen, size: 18),
          ),
          const SizedBox(width: 10),
          Text('PlantDoc', style: AppTextStyles.figure),
        ],
      ),
    );
  }
}

/// Bullet or numbered list for symptoms, treatment, tips.
class BulletList extends StatelessWidget {
  const BulletList({super.key, required this.items, this.numbered = false});

  final List<String> items;
  final bool numbered;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 26,
                  child: numbered
                      ? Text('${i + 1}.', style: AppTextStyles.label.copyWith(color: c.link))
                      : Padding(
                          padding: const EdgeInsets.only(top: 8, left: 4),
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(color: c.green, shape: BoxShape.circle),
                          ),
                        ),
                ),
                Expanded(child: Text(items[i], style: AppTextStyles.body.copyWith(fontSize: 14.5))),
              ],
            ),
          ),
      ],
    );
  }
}

/// Short, non-blocking confirmation.
void showToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Two-button confirm dialog. Returns true on the confirm action.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  bool destructive = false,
  String cancel = 'Cancel',
}) async {
  final c = context.c;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(cancel)),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: destructive ? TextButton.styleFrom(foregroundColor: c.red) : null,
          child: Text(confirm),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Outlined red button for sign out / delete.
ButtonStyle redOutline(BuildContext context) => OutlinedButton.styleFrom(
      foregroundColor: context.c.red,
      side: BorderSide(color: context.c.redLine, width: 2),
    );
