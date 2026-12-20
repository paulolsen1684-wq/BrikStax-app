// lib/widgets/market.dart — Concept 2 building blocks (2026-12-17).
//
// Shared pieces the redesigned Dashboard / Inventory / Den screens are
// assembled from (mockups: docs/redesign/). Everything reads colors from
// context.bt, so they follow every color theme.
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_themes.dart';
import '../theme/tokens.dart';

// ── Delta pill: "+14.2% (30d)" ────────────────────────────────────────────────
class DeltaPill extends StatelessWidget {
  final double pct;
  final String? period; // e.g. '30d'
  const DeltaPill(this.pct, {super.key, this.period});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final c = bt.delta(pct);
    final sign = pct >= 0 ? '+' : '';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: bt.pill(c, outlined: false),
      child: Text(
        '$sign${pct.toStringAsFixed(1)}%${period != null ? ' ($period)' : ''}',
        style: BrikType.num(size: 12, color: c, weight: FontWeight.w600),
      ),
    );
  }
}

// ── Condition tag: SEALED (gold) / OPENED (blue) ──────────────────────────────
class ConditionTag extends StatelessWidget {
  final String status; // 'sealed' | 'open'
  const ConditionTag(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final c = bt.conditionColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: bt.pill(c),
      child: Text(status == 'sealed' ? 'SEALED' : 'OPENED',
          style: BrikType.ui(size: 11, color: c, weight: FontWeight.w700)
              .copyWith(letterSpacing: .6)),
    );
  }
}

// ── Warning chip: "▲ Price borrowed from Sealed", "Borrowed eBay Price" ──────
class WarningChip extends StatelessWidget {
  final String label;
  final bool icon;
  const WarningChip(this.label, {super.key, this.icon = true});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: bt.pill(bt.warning, outlined: false),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon) ...[
          Icon(Icons.warning_amber_rounded, size: 13, color: bt.warning),
          const SizedBox(width: 4),
        ],
        Flexible(child: Text(label,
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: BrikType.ui(size: 12, color: bt.warning,
                weight: FontWeight.w600))),
      ]),
    );
  }
}

// ── Sparkline: smooth curve + soft gradient fill ──────────────────────────────
class Sparkline extends StatelessWidget {
  final List<double> values;
  final Color? color; // defaults to positive/negative by overall direction
  final bool fill;
  final bool endDot;
  const Sparkline(this.values,
      {super.key, this.color, this.fill = true, this.endDot = false});

  @override
  Widget build(BuildContext context) {
    if (values.length < 2) return const SizedBox.shrink();
    final c = color ?? context.bt.delta(values.last - values.first);
    return CustomPaint(
      painter: _SparkPainter(values, c, fill, endDot),
      child: const SizedBox.expand(),
    );
  }
}

class _SparkPainter extends CustomPainter {
  final List<double> v;
  final Color c;
  final bool fill, endDot;
  _SparkPainter(this.v, this.c, this.fill, this.endDot);

  @override
  void paint(Canvas canvas, Size size) {
    final lo = v.reduce(math.min), hi = v.reduce(math.max);
    final range = hi - lo;
    final pad = size.height * .1;
    Offset pt(int i) => Offset(
        i / (v.length - 1) * size.width,
        range == 0
            ? size.height / 2
            : size.height - pad - (v[i] - lo) / range * (size.height - 2 * pad));

    // Monotone-ish cubic smoothing: control points at horizontal midpoints.
    final line = Path()..moveTo(pt(0).dx, pt(0).dy);
    for (var i = 1; i < v.length; i++) {
      final a = pt(i - 1), b = pt(i);
      final mx = (a.dx + b.dx) / 2;
      line.cubicTo(mx, a.dy, mx, b.dy, b.dx, b.dy);
    }

    if (fill) {
      final area = Path.from(line)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(area, Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [c.withValues(alpha: .28), c.withValues(alpha: 0)],
        ).createShader(Offset.zero & size));
    }

    canvas.drawPath(line, Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round);

    if (endDot) canvas.drawCircle(pt(v.length - 1), 3, Paint()..color = c);
  }

  @override
  bool shouldRepaint(covariant _SparkPainter o) =>
      o.c != c || o.fill != fill || o.endDot != endDot || !_same(o.v, v);

  static bool _same(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

// ── Ratio bar: green→gold progress (Sealed/Opened split, Daily Five) ──────────
class RatioBar extends StatelessWidget {
  final double fraction; // 0..1
  final double height;
  const RatioBar(this.fraction, {super.key, this.height = 6});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final f = fraction.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Container(
        height: height,
        color: bt.surface3,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: f,
          child: Container(decoration: BoxDecoration(
            gradient: LinearGradient(colors: [bt.positive, bt.primary]),
          )),
        ),
      ),
    );
  }
}

// ── Segmented control: All (132) | Sealed (58) | Opened (74) ─────────────────
class SegmentedPills<T> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onChanged;
  const SegmentedPills({super.key, required this.values,
      required this.selected, required this.label, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Container(
      padding: const EdgeInsets.all(BrikSpace.xs),
      decoration: bt.card(radius: BrikRadius.chip + BrikSpace.xs),
      child: Row(children: [
        for (final v in values)
          Expanded(child: Semantics(
            button: true, selected: v == selected,
            child: InkWell(
              borderRadius: BorderRadius.circular(BrikRadius.chip),
              onTap: () => onChanged(v),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  // Gold-tinted dark fill (#2A2618 on slate) for the active one.
                  color: v == selected
                      ? Color.alphaBlend(bt.primary.withValues(alpha: .14), bt.cardBg)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(BrikRadius.chip),
                ),
                child: Text(label(v),
                    style: BrikType.num(size: 14,
                        color: v == selected ? bt.tx : bt.tx2,
                        weight: v == selected ? FontWeight.w700 : FontWeight.w500)),
              ),
            ),
          )),
      ]),
    );
  }
}

// ── Quick action tile: "Scan Barcode", "Add Set #", "Quick Search" ────────────
class QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool vertical; // dashboard = icon above label; inventory = inline
  const QuickActionTile({super.key, required this.icon, required this.label,
      required this.onTap, this.vertical = true});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final children = [
      Icon(icon, size: 22, color: bt.primary),
      SizedBox(width: vertical ? 0 : BrikSpace.sm,
          height: vertical ? BrikSpace.sm : 0),
      // Three-up dashboard tiles get narrow (~100px inside the empty state), so
      // shrink the label to fit rather than cutting it off.
      Flexible(child: FittedBox(fit: BoxFit.scaleDown,
          child: Text(label, maxLines: 1,
              style: BrikType.ui(size: vertical ? 13 : 14, color: bt.tx)))),
    ];
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(BrikRadius.control),
        child: Ink(
          decoration: bt.card(radius: BrikRadius.control),
          padding: EdgeInsets.symmetric(
              horizontal: vertical ? BrikSpace.sm : BrikSpace.md,
              vertical: vertical ? 14 : 12),
          child: vertical
              ? Column(mainAxisSize: MainAxisSize.min, children: children)
              : Row(mainAxisAlignment: MainAxisAlignment.center,
                  children: children),
        ),
      ),
    );
  }
}

// ── Header stat pill: "🧑 Level 14 · 1,840 Briks · 12🔥" ──────────────────────
// Content is passed in: there is no Level system yet (see redesign notes).
class HeaderPill extends StatelessWidget {
  final Widget? leading;
  final List<String> parts;
  final VoidCallback? onTap;
  const HeaderPill({super.key, this.leading, required this.parts, this.onTap});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: bt.inset(radius: BrikRadius.chip),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (leading != null) ...[
            SizedBox(width: 20, height: 20, child: leading),
            const SizedBox(width: 6),
          ],
          Text(parts.join(' · '),
              style: BrikType.num(size: 13, color: bt.tx,
                  weight: FontWeight.w500)),
        ]),
      ),
    );
  }
}

// ── Set thumbnail well (transparent set images float on it) ───────────────────
class SetThumbWell extends StatelessWidget {
  final Widget child;
  final double size;
  const SetThumbWell({super.key, required this.child, this.size = 68});

  @override
  Widget build(BuildContext context) => Container(
        width: size, height: size,
        padding: const EdgeInsets.all(6),
        decoration: context.bt.inset(radius: BrikRadius.thumb),
        child: child,
      );
}

// ── Section header: "Market Movers ............ See All" ──────────────────────
class MarketSectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const MarketSectionHeader(this.title,
      {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Row(children: [
      Expanded(child: Text(title,
          style: BrikType.ui(size: 18, color: bt.tx, weight: FontWeight.w700))),
      if (action != null)
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
              foregroundColor: bt.primary,
              minimumSize: const Size(44, 44)),
          child: Text(action!,
              style: BrikType.ui(size: 14, color: bt.primary)),
        ),
    ]);
  }
}

// ── Top bar of a pushed screen: back arrow, title, actions ────────────────────
class MarketTopBar extends StatelessWidget {
  final String title;
  final List<Widget> actions;
  const MarketTopBar(this.title, {super.key, this.actions = const []});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return SafeArea(bottom: false, child: Padding(
      padding: EdgeInsets.fromLTRB(4, 4, actions.isEmpty ? BrikSpace.lg
          : BrikSpace.sm, 4),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(children: [
          IconButton(tooltip: 'Back',
              icon: Icon(Icons.arrow_back_rounded, color: bt.tx),
              onPressed: () => Navigator.maybePop(context)),
          Expanded(child: Text(title, maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: BrikType.ui(size: 20, color: bt.tx,
                  weight: FontWeight.w700))),
          ...actions,
        ]),
      ),
    ));
  }
}

// ── Card that opens another screen: emoji, title, one line ────────────────────
class MarketLinkCard extends StatelessWidget {
  final String emoji, title, subtitle;
  final WidgetBuilder open;
  const MarketLinkCard({super.key, required this.emoji, required this.title,
      required this.subtitle, required this.open});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Material(color: Colors.transparent, child: InkWell(
      borderRadius: BorderRadius.circular(BrikRadius.card),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: open)),
      child: Ink(
        padding: const EdgeInsets.all(BrikSpace.lg),
        decoration: bt.card(),
        child: Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: BrikSpace.md),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Text(title, style: BrikType.ui(size: 16, color: bt.tx,
                weight: FontWeight.w600)),
            Text(subtitle, style: BrikType.ui(size: 13, color: bt.tx2)),
          ])),
          Icon(Icons.chevron_right_rounded, color: bt.tx2, size: 22),
        ]),
      ),
    ));
  }
}
