// lib/modules/avatar/data/trophy_sets.dart
//
// The two animated sets handed out with the Den's Bronze / Silver / Gold
// trophies (2026-12-19), on top of each achievement's own reward. Art:
// tools/avatar_base/milestone.js.
// Trophies earned before the sets existed pay out too, see
// AchievementService.check.

class TrophyPiece {
  final String id;     // pixel_cosmetics.dart
  final String trophy; // "Sealed Vault Gold"
  final String goal;   // "25 sealed sets"
  const TrophyPiece(this.id, this.trophy, this.goal);
}

/// Achievement id -> piece. One set per trophy row; the floor items come from
/// the other two rows.
const trophyPieces = <String, TrophyPiece>{
  // Neon Arcade
  'sealed_5':  TrophyPiece('px_legs_neon', 'Sealed Vault Bronze', '5 sealed sets'),
  'sealed_10': TrophyPiece('px_torso_neon', 'Sealed Vault Silver', '10 sealed sets'),
  'sealed_25': TrophyPiece('px_hat_neon', 'Sealed Vault Gold', '25 sealed sets'),
  'roi_200':   TrophyPiece('px_item_arcade', 'ROI Master Silver', 'a set at 200% ROI'),
  // Storm Keeper
  'sets_10':        TrophyPiece('px_legs_storm', 'Collection Bronze', '10 sets'),
  'sets_50':        TrophyPiece('px_torso_storm', 'Collection Silver', '50 sets'),
  'legendary_sets': TrophyPiece('px_hat_storm', 'Collection Gold', '250 sets'),
  'value_10k':      TrophyPiece('px_item_stormjar', 'Portfolio Silver', r'$10K value'),
};

final trophyPieceById = {for (final p in trophyPieces.values) p.id: p};
