// lib/screens/theme_picker_screen.dart — color themes.
//
// Every theme uses the Market layout; this only changes its colors. Some are
// earned by building the collection, see ThemeService.unlockedThemes.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/collection.dart';
import '../services/theme_service.dart';
import '../theme/app_themes.dart';
import '../theme/tokens.dart';
import '../utils/haptics.dart';
import '../widgets/market.dart';

class ThemePickerScreen extends StatelessWidget {
  const ThemePickerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt, svc = ThemeService.instance;
    final unlocked = svc.unlockedThemes(context.watch<CollectionProvider>());
    return Scaffold(
      backgroundColor: bt.surface,
      body: SafeArea(child: Column(children: [
        const MarketTopBar('Themes'),
        // The cards paint on this Material, so the list can clip them.
        Expanded(child: Material(type: MaterialType.transparency, child: GridView(
          padding: const EdgeInsets.fromLTRB(BrikSpace.lg, BrikSpace.sm,
              BrikSpace.lg, BrikSpace.xl),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 240, mainAxisExtent: 232,
              mainAxisSpacing: BrikSpace.md, crossAxisSpacing: BrikSpace.md),
          children: [
            for (final m in allThemeMeta)
              _ThemeCard(meta: m, locked: !unlocked.contains(m.id),
                  selected: svc.currentTheme == m.id, onTap: () {
                BrikHaptics.medium();
                svc.setTheme(m.id);
              }),
          ],
        ))),
      ])),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  final BrikThemeMeta meta;
  final bool locked, selected;
  final VoidCallback onTap;
  const _ThemeCard({required this.meta, required this.locked,
      required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Semantics(button: true, selected: selected, enabled: !locked,
      child: InkWell(
        onTap: locked ? null : onTap,
        borderRadius: BorderRadius.circular(BrikRadius.card),
        child: Ink(
          decoration: BoxDecoration(
            color: bt.cardBg,
            borderRadius: BorderRadius.circular(BrikRadius.card),
            border: Border.all(color: selected ? bt.primary : bt.hairline,
                width: selected ? 2 : 1),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(BrikRadius.card - 2)),
              child: Opacity(opacity: locked ? .45 : 1,
                  child: _Preview(BrikColors.forTheme(meta.id))),
            )),
            Padding(
              padding: const EdgeInsets.all(BrikSpace.md),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(children: [
                  Expanded(child: Text(meta.name, maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: BrikType.ui(size: 15, color: bt.tx,
                          weight: FontWeight.w700))),
                  if (locked || selected)
                    Icon(locked ? Icons.lock_outline_rounded
                            : Icons.check_circle_rounded, size: 18,
                        color: locked ? bt.tx2 : bt.primary),
                ]),
                const SizedBox(height: 2),
                SizedBox(height: 34, child: Text(
                    locked ? meta.unlockCondition : meta.description,
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: BrikType.ui(size: 12, color: bt.tx2, height: 1.35))),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// The Dashboard in miniature, in the theme's own colors.
class _Preview extends StatelessWidget {
  final BrikStaxColors c;
  const _Preview(this.c);

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h, Color color) => Container(width: w, height: h,
        decoration: BoxDecoration(color: color,
            borderRadius: BorderRadius.circular(h / 2)));
    return Container(
      color: c.surface,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: c.card(radius: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            bar(44, 4, c.tx2),
            const SizedBox(height: 7),
            Text('\$4,820', style: BrikType.num(size: 17, color: c.tx,
                weight: FontWeight.w700)),
            Text('+31.2%', style: BrikType.num(size: 11, color: c.positive)),
          ]),
        ),
        const SizedBox(height: 8),
        Row(children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(child: Container(
              height: 26, alignment: Alignment.center,
              decoration: c.card(radius: 7),
              child: bar(10, 10, c.primary),
            )),
          ],
        ]),
      ]),
    );
  }
}
