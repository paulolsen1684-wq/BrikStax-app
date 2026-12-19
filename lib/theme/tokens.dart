// lib/theme/tokens.dart — shape, spacing and type tokens + theme-aware
// decorations. Groundwork for the Concept 2 redesign (2026-12-17, mockups in
// docs/redesign/).
//
// New and migrated UI should use these instead of literal radii/paddings and
// instead of BT.borderSide / BT.shadow, so one widget renders correctly in
// both the original brick themes and the flat `slate` theme.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_theme.dart';
import 'app_themes.dart';

/// Corner radii. Concept 2: 16 for cards, 8–10 for buttons/chips/badges.
class BrikRadius {
  BrikRadius._();
  static const double card    = 16;
  static const double control = 12; // buttons, inputs, quick-action tiles
  static const double chip    = 10; // filter chips, segmented control
  static const double badge   = 8;  // SEALED / +14.2% pills
  static const double thumb   = 12; // set image containers
}

/// 4px spacing grid.
class BrikSpace {
  BrikSpace._();
  static const double unit   = 4;
  static const double xs     = 4;
  static const double sm     = 8;
  static const double md     = 12; // gap between stacked cards
  static const double lg     = 16; // screen horizontal padding
  static const double xl     = 24;
  static const EdgeInsets screen = EdgeInsets.symmetric(horizontal: lg);
}

/// Concept 2 type: Inter, with tabular figures for anything numeric so
/// prices, percentages and set numbers line up in columns.
class BrikType {
  BrikType._();
  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle ui({double size = 14, Color color = BT.ink,
      FontWeight weight = FontWeight.w500, double? height}) =>
      GoogleFonts.inter(fontSize: size, color: color, fontWeight: weight,
          height: height, letterSpacing: 0);

  /// Dollar totals, %, counts, set numbers.
  static TextStyle num({double size = 14, Color color = BT.ink,
      FontWeight weight = FontWeight.w600}) =>
      GoogleFonts.inter(fontSize: size, color: color, fontWeight: weight,
          letterSpacing: 0, fontFeatures: _tabular);

  /// 11px uppercase tracked label ("PORTFOLIO MARKET VALUE").
  static TextStyle overline({Color color = BT.tx3}) =>
      GoogleFonts.inter(fontSize: 11, color: color, fontWeight: FontWeight.w600,
          letterSpacing: 1.1);
}

/// Theme-aware decorations: brick look on the original themes, hairline
/// look on flat ones. Use via `context.bt.card()` etc.
extension BrikDecorations on BrikStaxColors {
  /// Primary card container.
  BoxDecoration card({Color? color, double? radius, bool elevated = false}) =>
      flat
          ? BoxDecoration(
              color: color ?? (elevated ? surfaceElevated : cardBg),
              borderRadius: BorderRadius.circular(radius ?? BrikRadius.card),
              border: Border.all(color: hairline, width: 1),
            )
          : BoxDecoration(
              color: color ?? cardBg,
              borderRadius: BorderRadius.circular(radius ?? 12),
              border: Border.all(color: cardBorder, width: BT.bw),
              boxShadow: [BoxShadow(color: shadowColor, offset: const Offset(3, 3))],
            );

  /// Secondary surface inside a card (sub-cards, inputs, thumbnails).
  BoxDecoration inset({double radius = BrikRadius.control}) => BoxDecoration(
        color: flat ? surfaceElevated : surface2,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: hairline, width: flat ? 1 : 1.5),
      );

  /// Colored label pill: tinted fill + matching outline.
  BoxDecoration pill(Color c, {bool outlined = true}) => BoxDecoration(
        color: tint(c),
        borderRadius: BorderRadius.circular(BrikRadius.badge),
        border: outlined
            ? Border.all(color: c.withValues(alpha: flat ? .55 : 1),
                width: flat ? 1 : 1.8)
            : null,
      );

  Color delta(num v) => v >= 0 ? positive : negative;

  Color conditionColor(String status) =>
      status == 'sealed' ? sealed : opened;
}
