// lib/theme/app_theme.dart — shared text styles and fixed brand colors.
//
// BT began as the old "brick" look. Since 2026-12-19 the Market layout is the
// only one, so the same names now give Market type (Inter), hairlines and no
// offset shadows, which restyled every older screen at once. New code should
// use context.bt and tokens.dart. `BT.c` is the active palette, for widgets
// and text styles that have no BuildContext at hand.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_themes.dart';

// ── BT static class ───────────────────────────────────────────────────────────
class BT {
  BT._();

  /// Active palette. Set by ThemeService.
  static BrikStaxColors c = BrikColors.slate;

  static const cream    = Color(0xFFF2EFE9);
  static const cream2   = Color(0xFFE8E4DC);
  static const cream3   = Color(0xFFDDD8CE);
  static const white    = Color(0xFFFFFFFF);
  static const yellow   = Color(0xFFFFCB00);
  static const yellow3  = Color(0xFFE6B800);
  static const yellowBg = Color(0xFFFFFBEA);
  static const ink      = Color(0xFF0A0907);
  static const red      = Color(0xFFE3000B);
  static const redBg    = Color(0xFFFEEEF0);
  static const green    = Color(0xFF00A850);
  static const greenBg  = Color(0xFFE8F9EF);
  static const blue     = Color(0xFF006CB7);
  static const blueBg   = Color(0xFFE8F0FF);
  static const orange   = Color(0xFFFF6B00);
  static const gold     = Color(0xFFB8860B);
  static const tx       = Color(0xFF0A0907);
  static const tx2      = Color(0xFF555555);
  static const tx3      = Color(0xFF888888);
  static const txMuted  = Color(0xFFB0A898);

  static const bw = 1.0;

  /// Headings. Inter is wider than the old condensed face, hence the scale.
  static TextStyle display({double size = 24, Color? color}) =>
      GoogleFonts.inter(fontSize: size >= 18 ? size * .82 : size.clamp(12, 18),
          color: color ?? c.tx, fontWeight: FontWeight.w700, letterSpacing: 0,
          fontFeatures: const [FontFeature.tabularFigures()]);

  static TextStyle body({double size = 14, Color? color,
      FontWeight weight = FontWeight.w600}) =>
      GoogleFonts.inter(fontSize: size < 13 ? 13 : size, color: color ?? c.tx,
          fontWeight: weight, letterSpacing: 0);

  /// Small supporting text. Sizes of 7 to 10 were readable only in the old
  /// wide monospace, so they are lifted to at least 11.
  static TextStyle mono({double size = 12, Color? color,
      FontWeight weight = FontWeight.w500}) =>
      GoogleFonts.inter(fontSize: size <= 8 ? 11 : size <= 10 ? 12 : size + 1,
          color: color ?? c.tx3, fontWeight: weight, letterSpacing: 0,
          fontFeatures: const [FontFeature.tabularFigures()]);
}
