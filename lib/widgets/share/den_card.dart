// lib/widgets/share/den_card.dart — share card for the Den (mockup E): the
// room fills the image, the avatar and floor item stand in front. Drawn on the
// 360-wide canvas of share_studio.dart, in fixed Market colors.
import 'package:flutter/material.dart';
import '../../modules/avatar/data/backgrounds_art.dart';
import '../../modules/avatar/services/achievement_service.dart';
import '../../modules/avatar/widgets/pixel_avatar_widget.dart';
import '../../providers/collection.dart';
import '../../screens/market_dashboard.dart' show fmtCount, fmtMoney;
import '../../theme/app_themes.dart';
import '../../theme/tokens.dart';
import 'photo_backdrop.dart';
import 'set_cards.dart' show ShareBrand;
import 'share_studio.dart';

const _c = BrikColors.slate;

enum DenCardStyle {
  room('Room'),
  stats('Stats'),
  trophies('Trophies');

  final String label;
  const DenCardStyle(this.label);
}

class DenShareCard extends StatelessWidget {
  final DenCardStyle style;
  final CollectionProvider col;
  final ShareOptions options;
  const DenShareCard({super.key, required this.style, required this.col,
      required this.options});

  static const _families = [
    ('Collection', ['sets_10', 'sets_50', 'legendary_sets']),
    ('Sealed Vault', ['sealed_5', 'sealed_10', 'sealed_25']),
    ('Portfolio', ['value_1k', 'value_10k', 'legendary_portfolio']),
    ('ROI Master', ['roi_50', 'roi_200', 'roi_500']),
  ];
  static const _metals = [('Bronze', Color(0xFFD88B45)),
      ('Silver', Color(0xFFCBD3DC)), ('Gold', Color(0xFFF5B942))];

  @override
  Widget build(BuildContext context) {
    final story = options.format == ShareFormat.story;
    final state = AchievementService.instance.state;
    final art = denImageAsset(state.backgroundId);
    final palette = bgPalettes[state.backgroundId] ?? bgPalettes['bg_cream']!;
    final footer = switch (style) {
      DenCardStyle.room => null,
      DenCardStyle.stats => _stats(state.earnedIds),
      DenCardStyle.trophies => _trophies(state.earnedIds),
    };
    // Room for the panel, so it never covers the avatar's feet.
    final floor = footer == null ? 44.0 : style == DenCardStyle.stats
        ? 118.0 : 156.0;

    return Stack(fit: StackFit.expand, children: [
      if (art != null)
        // Biased left: the shelf and table sit on the right of every room.
        Image.asset(art, fit: BoxFit.cover, alignment: const Alignment(-.1, 0))
      else
        DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          stops: const [0, .68, .68, 1],
          colors: [palette.denWall, palette.denWall, palette.denFloor,
              palette.denFloor],
        ))),
      DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        stops: const [0, .26, .62, 1],
        colors: [_c.surface.withValues(alpha: .86),
            _c.surface.withValues(alpha: 0), _c.surface.withValues(alpha: 0),
            _c.surface.withValues(alpha: footer == null ? .45 : .92)],
      ))),
      const Positioned(left: 24, top: 24, child: ShareBrand()),
      Positioned(left: 24, right: 24, top: story ? 62 : 56,
          child: Text('Welcome to my Den', style: BrikType.ui(
              size: story ? 31 : 27, color: _c.tx, weight: FontWeight.w800)
              .copyWith(letterSpacing: -.7))),
      Positioned(left: 20, right: 20, bottom: floor,
        height: story ? 330 : 236,
        child: FittedBox(alignment: Alignment.bottomLeft,
          child: PixelAvatarWidget(size: 280, animated: false,
              state: PixelAvatarState(headId: state.headId,
                  hatId: state.hatId, torsoId: state.torsoId,
                  legsId: state.legsId, itemId: state.itemId)))),
      if (footer != null)
        Positioned(left: 24, right: 24, bottom: 24, child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: _c.card(color: _c.cardBg.withValues(alpha: .92)),
          child: footer,
        )),
    ]);
  }

  Widget _stats(Set<String> earned) {
    final roi = col.portfolioRoi;
    final trophies = _families.where((f) => f.$2.any(earned.contains)).length;
    Widget stat(String value, String label, [Color? color]) => Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(value, style: BrikType.num(size: 20, color: color ?? _c.tx,
          weight: FontWeight.w700)),
      Text(label, style: BrikType.ui(size: 13, color: _c.tx2)),
    ]);
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      stat(fmtCount(col.count), 'Sets'),
      if (options.dollars && col.totalMarket > 0)
        stat(fmtMoney(col.totalMarket), 'Value')
      else
        stat('$trophies', 'Trophies', _c.primary),
      if (roi != null)
        stat('${roi >= 0 ? '+' : ''}${roi.round()}%', 'Gain', _c.delta(roi)),
    ]);
  }

  Widget _trophies(Set<String> earned) => Column(children: [
        for (var row = 0; row < 2; row++) ...[
          if (row > 0) const SizedBox(height: 12),
          Row(children: [
            for (final f in _families.skip(row * 2).take(2))
              Expanded(child: Builder(builder: (_) {
                final tier = f.$2.lastIndexWhere(earned.contains);
                final color = tier < 0 ? _c.tx2 : _metals[tier].$2;
                return Row(children: [
                  Icon(tier < 0 ? Icons.lock_outline_rounded
                      : Icons.emoji_events_rounded, size: 24, color: color),
                  const SizedBox(width: 8),
                  Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(f.$1, maxLines: 1, style: BrikType.ui(size: 13,
                        color: _c.tx, weight: FontWeight.w600)),
                    Text(tier < 0 ? 'Not yet' : _metals[tier].$1,
                        style: BrikType.ui(size: 12, color: color,
                            weight: FontWeight.w600)),
                  ])),
                ]);
              })),
          ]),
        ],
      ]);
}
