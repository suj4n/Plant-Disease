import 'package:flutter/material.dart';

/// Inter at heavy weights, rounded and friendly like Bloom's headings.
/// No colours here: text takes the theme's ink, and callers add
/// `context.c.muted` for secondary lines, so light and dark both work.
abstract final class AppTextStyles {
  static TextStyle _s(double size, FontWeight w, {double height = 1.3, double? tracking}) =>
      TextStyle(
        fontFamily: 'Inter',
        fontSize: size,
        height: height,
        letterSpacing: tracking,
        fontWeight: w,
        fontVariations: [FontVariation('wght', w.value.toDouble())],
      );

  /// "Good morning, Sita"
  static final TextStyle hi = _s(28, FontWeight.w900, height: 1.1, tracking: -0.4);

  /// Intro and login headlines.
  static final TextStyle headline = _s(27, FontWeight.w900, height: 1.15, tracking: -0.3);

  /// Disease or plant name on a hero tile.
  static final TextStyle name = _s(26, FontWeight.w900, height: 1.15);

  /// "Scan a leaf" on the green tile.
  static final TextStyle big = _s(24, FontWeight.w900, height: 1.1);

  static final TextStyle number = _s(32, FontWeight.w900, height: 1.1);
  static final TextStyle numberSmall = _s(24, FontWeight.w900, height: 1.1);
  static final TextStyle figure = _s(20, FontWeight.w900, height: 1.1);

  /// Bar titles ("Diagnosis").
  static final TextStyle bar = _s(18, FontWeight.w900);

  /// Tile titles.
  static final TextStyle title = _s(16, FontWeight.w900, height: 1.2);

  static final TextStyle body = _s(15, FontWeight.w500, height: 1.45);
  static final TextStyle label = _s(15, FontWeight.w800, height: 1.2);
  static final TextStyle button = _s(16, FontWeight.w900, height: 1.2);

  /// Secondary line under a title. Pair with `context.c.muted`.
  static final TextStyle k = _s(13, FontWeight.w600, height: 1.35);
  static final TextStyle small = _s(12.5, FontWeight.w600, height: 1.35);

  /// Day headers in history: TODAY, YESTERDAY.
  static final TextStyle day = _s(12.5, FontWeight.w900, tracking: 1);
}
