// lib/modules/avatar/data/den_trophies.dart
//
// The Den's four trophies: how far along each one is, and what every level
// gives. Unlocking itself is AchievementService's job; the numbers here
// mirror its rules (test/den_test.dart compares them).
import 'dart:math' as math;
import '../../../providers/collection.dart';
import '../../../screens/market_dashboard.dart' show fmtCount, fmtMoney;
import '../widgets/base_avatar_figure.dart';
import '../widgets/trophy_art.dart';
import 'achievements.dart';
import 'background_cosmetics.dart' show backgroundCosmeticsById;
import 'backgrounds_art.dart' show denImageAsset;
import 'item_source.dart' show progressFor;
import 'pixel_cosmetics.dart';
import 'trophy_sets.dart';

class DenReward {
  final String id, name, kind;
  final String? asset;
  const DenReward(this.id, this.name, this.kind, this.asset);

  static DenReward? of(String id) {
    if (pixelCosmeticsById[id] case final p?) {
      final kind = switch (p.slot) {
        PixelSlot.hat => 'hat', PixelSlot.torso => 'top',
        PixelSlot.legs => 'pants', PixelSlot.head => 'head',
        PixelSlot.item => 'item',
      };
      return DenReward(id, BaseAvatarFigure.nameFor(id) ?? p.name,
          trophyPieceById.containsKey(id) ? 'Animated $kind'
              : 'New $kind', BaseAvatarFigure.thumbFor(id) ?? p.assetPath);
    }
    final b = backgroundCosmeticsById[id];
    return b == null ? null
        : DenReward(id, b.name, 'New room', denImageAsset(id));
  }
}

enum DenTrophy {
  vault('Sealed Vault', TrophyShape.chest,
      ['sealed_5', 'sealed_10', 'sealed_25'], [5, 10, 25]),
  collection('Collection', TrophyShape.bricks,
      ['sets_10', 'sets_50', 'legendary_sets'], [10, 50, 250]),
  roi('ROI Master', TrophyShape.bars,
      ['roi_50', 'roi_200', 'roi_500'], [50, 200, 500]),
  portfolio('Portfolio', TrophyShape.coin,
      ['value_1k', 'value_10k', 'legendary_portfolio'], [1000, 10000, 50000]);

  final String label;
  final TrophyShape shape;
  final List<String> ids; // achievement per level: bronze, silver, gold
  final List<int> goals;
  const DenTrophy(this.label, this.shape, this.ids, this.goals);

  static const levels = [TrophyTier.bronze, TrophyTier.silver, TrophyTier.gold];

  /// Levels earned, 0 to 3. Kept even if sets are removed later.
  int level(Set<String> earned) => ids.lastIndexWhere(earned.contains) + 1;
  TrophyTier tier(Set<String> earned) => TrophyTier.values[level(earned)];

  double have(CollectionProvider col) => this == roi
      ? col.sets.fold(0.0, (m, s) => math.max(m, s.roi ?? 0))
      : progressFor(ids.first, col)!.have;

  /// Progress to the next level; 1 once it's gold.
  double fraction(CollectionProvider col, Set<String> earned) {
    final l = level(earned);
    return l == 3 ? 1 : (have(col) / goals[l]).clamp(0, 1).toDouble();
  }

  /// "22 of 25 sealed sets"
  String progress(CollectionProvider col, Set<String> earned) {
    final goal = goals[math.min(level(earned), 2)], n = have(col).floor();
    return switch (this) {
      vault => '${fmtCount(n)} of $goal sealed sets',
      collection => '${fmtCount(n)} of $goal sets',
      roi => 'Best set: ${fmtCount(n)}% of $goal%',
      portfolio => '${fmtMoney(n.toDouble())} of ${fmtMoney(goal.toDouble())}',
    };
  }

  /// "3 sets to go"
  String toGo(CollectionProvider col, int level) {
    final n = math.max(0, goals[level] - have(col)).ceil();
    return switch (this) {
      vault || collection => n == 1 ? '1 set to go' : '${fmtCount(n)} sets to go',
      roi => '${fmtCount(n)}% to go',
      portfolio => '${fmtMoney(n.toDouble())} to go',
    };
  }

  String goalText(int level) => switch (this) {
    vault => '${goals[level]} sealed sets',
    collection => '${goals[level]} sets',
    roi => 'One set at ${goals[level]}% ROI',
    portfolio => '${fmtMoney(goals[level].toDouble())} value',
  };

  /// The animated piece first, then the achievement's own reward.
  List<DenReward> rewards(int level) => [
    for (final id in [trophyPieces[ids[level]]?.id,
        AllAchievements.byId[ids[level]]?.cosmeticId])
      if (id != null)
        if (DenReward.of(id) case final r?) r,
  ];

  /// The unfinished trophy that's closest to its next level.
  static DenTrophy? next(CollectionProvider col, Set<String> earned) {
    DenTrophy? best;
    for (final t in values) {
      if (t.level(earned) == 3) continue;
      if (best == null ||
          t.fraction(col, earned) > best.fraction(col, earned)) {
        best = t;
      }
    }
    return best;
  }
}
