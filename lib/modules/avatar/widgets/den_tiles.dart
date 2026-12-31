// lib/modules/avatar/widgets/den_tiles.dart
//
// The tiles under the Den's room: next trophy, trophies, best sets, badges,
// and the sheet a trophy opens. Mockup: docs/redesign/den_combined.png.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/lego_set.dart';
import '../../../providers/collection.dart';
import '../../../utils/money.dart';
import '../../../screens/invite_screen.dart';
import '../../../screens/market_shell.dart';
import '../../../services/invite_service.dart';
import '../../../screens/set_detail.dart';
import '../../../theme/app_themes.dart';
import '../../../theme/tokens.dart';
import '../../../widgets/atoms.dart' show SheetHandle;
import '../../../widgets/market.dart' show MarketLinkCard;
import '../../../widgets/set_image.dart';
import '../data/den_trophies.dart';
import '../data/item_source.dart' show progressFor;
import '../services/achievement_service.dart';
import 'trophy_art.dart';

const _badges = [
  ('theme_starwars', 'Galactic', Icons.star_outline_rounded, Color(0xFF7FB2E8)),
  ('theme_ucs', 'UCS', Icons.workspace_premium_outlined, Color(0xFFB28BFF)),
  ('theme_icons', 'Icons', Icons.home_outlined, Color(0xFF4CC38A)),
  ('theme_technic', 'Technic', Icons.settings_outlined, Color(0xFFFF7A66)),
];

class DenTiles extends StatelessWidget {
  final GlobalKey? setsKey; // on the best sets tile, to scroll to it
  const DenTiles({super.key, this.setsKey});

  @override
  Widget build(BuildContext context) {
    final col = context.watch<CollectionProvider>();
    return ListenableBuilder(
      listenable: AchievementService.instance,
      builder: (context, _) {
        final earned = AchievementService.instance.state.earnedIds;
        const gap = SizedBox(height: BrikSpace.md);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _Next(col, earned), gap,
          _trophies(context, col, earned), gap,
          KeyedSubtree(key: setsKey, child: _bestSets(context, col)), gap,
          _badgeTile(context, col, earned),
          if (InviteService.instance.enabled) ...[
            gap,
            MarketLinkCard(emoji: '🎉', title: 'Invite a friend',
                subtitle: 'Earn an outfit and a new room',
                open: (_) => const InviteScreen()),
          ],
        ]);
      },
    );
  }

  Widget _trophies(BuildContext context, CollectionProvider col,
      Set<String> earned) {
    final bt = context.bt;
    final n = DenTrophy.values.fold(0, (s, t) => s + t.level(earned));
    return _Tile(title: 'Trophies', trailing: '$n of 12', child: Row(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final t in DenTrophy.values)
          Expanded(child: Semantics(
            button: true, excludeSemantics: true,
            label: '${t.label}, ${t.tier(earned).label}, '
                '${t.progress(col, earned)}',
            onTap: () => TrophySheet.show(context, t),
            child: InkWell(
              borderRadius: BorderRadius.circular(BrikRadius.control),
              onTap: () => TrophySheet.show(context, t),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(children: [
                  TrophyArt(t.shape, t.tier(earned)),
                  const SizedBox(height: 8),
                  FittedBox(fit: BoxFit.scaleDown, child: Text(t.label,
                      style: BrikType.ui(size: 12, color: bt.tx,
                          weight: FontWeight.w600))),
                  const SizedBox(height: 8),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: _Bar(t.fraction(col, earned))),
                ]),
              ),
            ),
          )),
      ],
    ));
  }

  Widget _bestSets(BuildContext context, CollectionProvider col) {
    final bt = context.bt;
    final best = [...col.sets]
      ..sort((a, b) => (b.ebayAvg ?? 0).compareTo(a.ebayAvg ?? 0));
    if (best.isEmpty) {
      return _Tile(title: 'Best sets', child: Text(
          'Add a set and your most valuable ones show up here.',
          style: BrikType.ui(size: 14, color: bt.tx2, height: 1.4)));
    }
    Widget cell(LegoSet s) => Expanded(child: InkWell(
      borderRadius: BorderRadius.circular(BrikRadius.control),
      onTap: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => SetDetailScreen(setId: s.id))),
      child: Padding(padding: const EdgeInsets.all(4), child: Column(children: [
        SizedBox(height: 66, child: SetImage(s.imageUrl)),
        const SizedBox(height: 6),
        Text(s.name, maxLines: 2, overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center, style: BrikType.ui(size: 12,
                color: bt.tx, weight: FontWeight.w600, height: 1.25)),
        if (s.ebayAvg case final v?)
          Padding(padding: const EdgeInsets.only(top: 2), child: Text(
              fmtMoney(v), style: BrikType.num(size: 13, color: bt.primary))),
      ])),
    ));
    return _Tile(title: 'Best sets', trailing: 'See all',
      onTrailing: () => MarketShell.go(context, MarketTab.inventory),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < 3; i++)
          i < best.length ? cell(best[i]) : const Spacer(),
      ]));
  }

  Widget _badgeTile(BuildContext context, CollectionProvider col,
      Set<String> earned) {
    final bt = context.bt;
    final n = _badges.where((b) => earned.contains(b.$1)).length;
    return _Tile(title: 'Theme badges', trailing: '$n of ${_badges.length}',
      child: Row(children: [
        for (final (id, name, icon, color) in _badges)
          Expanded(child: MergeSemantics(child: Column(children: [
            BadgeArt(icon, color, earned: earned.contains(id)),
            const SizedBox(height: 6),
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: BrikType.ui(size: 12, color: bt.tx,
                    weight: FontWeight.w600)),
            const SizedBox(height: 1),
            Text(earned.contains(id) ? 'Earned'
                : () { final p = progressFor(id, col)!;
                    return '${p.have.floor()} of ${p.goal.floor()}'; }(),
                maxLines: 1, style: BrikType.num(size: 12, color: bt.tx2,
                    weight: FontWeight.w500)),
          ]))),
      ]));
  }
}

/// What to go for next, and what it gives.
class _Next extends StatelessWidget {
  final CollectionProvider col;
  final Set<String> earned;
  const _Next(this.col, this.earned);

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final t = DenTrophy.next(col, earned);
    if (t == null) {
      return _Tile(tint: TrophyTier.gold.color, child: Row(children: [
        const TrophyArt(TrophyShape.chest, TrophyTier.gold, size: 64),
        const SizedBox(width: BrikSpace.lg),
        Expanded(child: Text('Every trophy is gold. Nothing left to win here.',
            style: BrikType.ui(size: 16, color: bt.tx, height: 1.35,
                weight: FontWeight.w700))),
      ]));
    }
    final level = t.level(earned), tier = DenTrophy.levels[level];
    final reward = t.rewards(level).firstOrNull;
    Widget half(String over, Widget art, String title, String sub, Color tint,
            [Widget? extra]) =>
        Expanded(child: _Tile(tint: tint,
          onTap: () => TrophySheet.show(context, t),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(over, style: BrikType.ui(size: 13, color: bt.tx2,
                weight: FontWeight.w600)),
            const SizedBox(height: 8),
            Center(child: SizedBox(height: 82, child: art)),
            const SizedBox(height: 10),
            Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: BrikType.ui(size: 15, color: bt.tx,
                    weight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(sub, style: BrikType.num(size: 13, color: bt.tx2,
                weight: FontWeight.w500)),
            if (extra != null) ...[const SizedBox(height: 9), extra],
          ])));
    return IntrinsicHeight(child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        half('Next trophy', TrophyArt(t.shape, tier, size: 82),
            '${t.label} ${tier.label}', t.toGo(col, level), tier.color,
            _Bar(t.fraction(col, earned))),
        if (reward != null) ...[
          const SizedBox(width: BrikSpace.md),
          half('You will unlock', _RewardArt(reward), reward.name, reward.kind,
              const Color(0xFF8B5CF6)),
        ],
      ],
    ));
  }
}

class _RewardArt extends StatelessWidget {
  final DenReward reward;
  const _RewardArt(this.reward);

  @override
  Widget build(BuildContext context) => reward.asset == null
      ? const Icon(Icons.card_giftcard_rounded)
      : ClipRRect(borderRadius: BorderRadius.circular(BrikRadius.badge),
          child: Image.asset(reward.asset!, fit: BoxFit.contain,
              cacheHeight: 300, filterQuality: FilterQuality.medium));
}

class _Bar extends StatelessWidget {
  final double fraction;
  const _Bar(this.fraction);

  @override
  Widget build(BuildContext context) => ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: LinearProgressIndicator(value: fraction, minHeight: 6,
          color: context.bt.primary, backgroundColor: context.bt.surface3));
}

class _Tile extends StatelessWidget {
  final String? title, trailing;
  final VoidCallback? onTrailing, onTap;
  final Color? tint;
  final Widget child;
  const _Tile({this.title, this.trailing, this.onTrailing, this.onTap,
      this.tint, required this.child});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final trail = trailing == null ? null : Text(trailing!, style: BrikType.num(
        size: 13, color: onTrailing == null ? bt.tx2 : bt.primary));
    return Material(color: Colors.transparent, child: InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(BrikRadius.card),
      child: Ink(
        decoration: tint == null ? bt.card() : bt.card().copyWith(
            gradient: LinearGradient(begin: Alignment.topLeft,
                end: Alignment.bottomRight, stops: const [0, .75], colors: [
              Color.alphaBlend(tint!.withValues(alpha: .17), bt.cardBg),
              bt.cardBg])),
        padding: const EdgeInsets.all(14),
        child: title == null ? child : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text(title!, style: BrikType.ui(size: 16,
                  color: bt.tx, weight: FontWeight.w700))),
              if (trail != null) onTrailing == null ? trail : InkWell(
                  onTap: onTrailing, child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 6, 0, 6),
                      child: trail)),
            ]),
            const SizedBox(height: BrikSpace.md),
            child,
          ]),
      ),
    ));
  }
}

/// All three levels of one trophy: what they take and what they give.
class TrophySheet extends StatelessWidget {
  final DenTrophy trophy;
  const TrophySheet(this.trophy, {super.key});

  static Future<void> show(BuildContext context, DenTrophy t) =>
      showModalBottomSheet<void>(context: context, isScrollControlled: true,
          backgroundColor: context.bt.cardBg, builder: (_) => TrophySheet(t));

  @override
  Widget build(BuildContext context) {
    final bt = context.bt, t = trophy;
    final col = context.watch<CollectionProvider>();
    final earned = AchievementService.instance.state.earnedIds;
    final level = t.level(earned);
    return SafeArea(child: ConstrainedBox(
      constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .85),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, BrikSpace.md, 18, BrikSpace.lg),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SheetHandle(),
          const SizedBox(height: BrikSpace.sm),
          Row(children: [
            TrophyArt(t.shape, t.tier(earned), size: 74),
            const SizedBox(width: BrikSpace.lg),
            Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.label, style: BrikType.ui(size: 21, color: bt.tx,
                  weight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text(level == 3 ? 'Gold, the highest level'
                  : t.progress(col, earned),
                  style: BrikType.num(size: 14, color: bt.tx2,
                      weight: FontWeight.w500)),
              const SizedBox(height: 9),
              _Bar(t.fraction(col, earned)),
            ])),
          ]),
          const SizedBox(height: BrikSpace.lg),
          for (var i = 0; i < 3; i++) ...[
            Divider(height: 1, color: bt.hairline),
            _level(bt, col, i, i < level),
          ],
        ]),
      ),
    ));
  }

  Widget _level(BrikStaxColors bt, CollectionProvider col, int i, bool got) {
    final tier = DenTrophy.levels[i], rewards = trophy.rewards(i);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: BrikSpace.md),
      child: Row(children: [
        TrophyArt(trophy.shape, got ? tier : TrophyTier.none, size: 42),
        const SizedBox(width: BrikSpace.md),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          Text(tier.label, style: BrikType.ui(size: 15, color: bt.tx,
              weight: FontWeight.w700)),
          Text(trophy.goalText(i), style: BrikType.num(size: 13,
              color: bt.tx2, weight: FontWeight.w500)),
          const SizedBox(height: 2),
          Text(got ? 'Earned' : trophy.toGo(col, i), style: BrikType.num(
              size: 13, color: got ? bt.positive : bt.tx2)),
        ])),
        const SizedBox(width: BrikSpace.sm),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end,
            children: [
          for (final r in rewards)
            Text(r.name, textAlign: TextAlign.right, style: BrikType.ui(
                size: 13, height: 1.35, weight: FontWeight.w600,
                color: r == rewards.first ? bt.tx : bt.tx2)),
        ])),
        for (final r in rewards) ...[
          const SizedBox(width: 6),
          Container(width: 46, height: 46, padding: const EdgeInsets.all(5),
              decoration: bt.inset(radius: BrikRadius.chip),
              child: _RewardArt(r)),
        ],
      ]),
    );
  }
}
