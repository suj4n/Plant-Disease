import 'package:flutter/material.dart';

/// Bloom palette: cream ground, white tiles, one green, four pastel tints.
///
/// A [ThemeExtension] so light and dark swap together. Read it with
/// `context.c`. Green means "you can act on this"; the tints only group
/// content, and status always comes with a word, never colour alone.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.tile,
    required this.ink,
    required this.muted,
    required this.line,
    required this.field,
    required this.track,
    required this.green,
    required this.onGreen,
    required this.link,
    required this.peach,
    required this.mint,
    required this.lav,
    required this.butter,
    required this.badText,
    required this.okText,
    required this.unkBg,
    required this.unkText,
    required this.red,
    required this.redLine,
    required this.riskMedium,
    required this.riskHigh,
  });

  final Color bg, tile, ink, muted, line, field, track;
  final Color green, onGreen, link;
  final Color peach, mint, lav, butter;
  final Color badText, okText, unkBg, unkText;
  final Color red, redLine, riskMedium, riskHigh;

  static const light = AppColors(
    bg: Color(0xFFFBF7F2),
    tile: Color(0xFFFFFFFF),
    ink: Color(0xFF23302A),
    muted: Color(0xFF4C5A52),
    line: Color(0xFFEAE3D8),
    field: Color(0xFFDDD6CB),
    track: Color(0xFFF0EAE0),
    green: Color(0xFF2E7D50),
    onGreen: Color(0xFFFFFFFF),
    link: Color(0xFF2E7D50),
    peach: Color(0xFFFFE3D3),
    mint: Color(0xFFDDF2E3),
    lav: Color(0xFFE9E4FA),
    butter: Color(0xFFFFF1C9),
    badText: Color(0xFF8A3A0C),
    okText: Color(0xFF1F6A41),
    unkBg: Color(0xFFEFEAE2),
    unkText: Color(0xFF4C5A52),
    red: Color(0xFFA3321F),
    redLine: Color(0xFFE8B5A8),
    riskMedium: Color(0xFFB8650F),
    riskHigh: Color(0xFFC2412D),
  );

  static const dark = AppColors(
    bg: Color(0xFF111613),
    tile: Color(0xFF1B221D),
    ink: Color(0xFFECF1EC),
    muted: Color(0xFFA8B4AB),
    line: Color(0xFF2E3830),
    field: Color(0xFF3A453C),
    track: Color(0xFF2B352E),
    green: Color(0xFF2E7D50),
    onGreen: Color(0xFFFFFFFF),
    link: Color(0xFF86D6A5),
    peach: Color(0xFF3A2720),
    mint: Color(0xFF1E3326),
    lav: Color(0xFF29263F),
    butter: Color(0xFF353017),
    badText: Color(0xFFFFB59A),
    okText: Color(0xFF9BE3B6),
    unkBg: Color(0xFF262E28),
    unkText: Color(0xFFC9D3CC),
    red: Color(0xFFFFAA94),
    redLine: Color(0xFF5A3127),
    riskMedium: Color(0xFFF0A34A),
    riskHigh: Color(0xFFFF8A73),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) => t < 0.5 || other == null ? this : other;
}

extension AppColorsX on BuildContext {
  AppColors get c => Theme.of(this).extension<AppColors>()!;
}
