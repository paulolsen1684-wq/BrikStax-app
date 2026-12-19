// lib/modules/avatar/data/trophy_sets.dart
//
// The two animated sets handed out with the Den's Bronze / Silver / Gold
// trophies (2026-12-19), on top of each achievement's own reward. Art:
// tools/avatar_base/milestone.js.
//
// They only exist in the redrawn art style, so like the rest of it they are
// dev-mode-only for now. Pieces for trophies someone already has are handed
// over as soon as that changes, see AchievementService.check.
import '../services/dev_mode.dart';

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

/// False = the app behaves as if these pieces don't exist.
bool get trophyPiecesOn => DevMode.instance.isOn;

/// True when [id] must not be drawn or listed (see above).
bool trophyPieceHidden(String? id) =>
    !trophyPiecesOn && trophyPieceById.containsKey(id);
