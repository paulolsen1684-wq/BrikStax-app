// lib/widgets/atoms.dart — small shared pieces used by Set Detail, Add Set and
// the bottom sheets. Bigger Market building blocks live in market.dart.
import 'package:flutter/material.dart';
import '../models/lego_set.dart';
import '../theme/app_themes.dart';
import '../theme/tokens.dart';

// ── Theme badge: a dot in the LEGO theme's color, plus its name ───────────────
class ThemeBadge extends StatelessWidget {
  final String theme;
  final String? subtheme;
  const ThemeBadge({super.key, required this.theme, this.subtheme});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    // Several theme colors are near black, so lift them on dark cards.
    final base = themeColor(theme);
    final color = bt.isDark ? Color.lerp(base, Colors.white, .5)! : base;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: bt.pill(color),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 6, height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Flexible(child: Text(subtheme != null ? '$theme · $subtheme' : theme,
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: BrikType.ui(size: 12, color: color,
                weight: FontWeight.w600))),
      ]),
    );
  }
}

// ── Info row: label left, value right ─────────────────────────────────────────
class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const InfoRow({super.key, required this.label, required this.value,
      this.valueColor});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          Text(label, style: BrikType.ui(size: 14, color: context.bt.tx2)),
          const SizedBox(width: BrikSpace.md),
          Expanded(child: Text(value, textAlign: TextAlign.right,
              style: BrikType.num(size: 14,
                  color: valueColor ?? context.bt.tx))),
        ]),
      );
}

// ── Bottom sheet handle ───────────────────────────────────────────────────────
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) => Center(child: Container(
        width: 40, height: 4,
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(color: context.bt.surface3,
            borderRadius: BorderRadius.circular(2)),
      ));
}
