// lib/modules/avatar/services/achievement_service.dart
//
// Two equip paths: equipPixel() for the live figure catalog (head/hat/
// torso/legs/item, data/pixel_cosmetics.dart) and equipBackground() for
// background only (data/background_cosmetics.dart, renamed 2026-08-12 from
// sprite_cosmetics.dart -- was equipSprite() before the same rename).
//
// Every achievement/bundle/hidden-theme reward id was re-pointed at real
// catalog entries (pixel_cosmetics.dart grew to ~103 items with real
// rarity data) at some point outside any session Claude was present for --
// checked exhaustively 2026-08-12, all resolve. No remaining dead reward
// ids as of that check.

import 'package:flutter/material.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import '../../../providers/collection.dart';
import '../data/achievements.dart';
import '../data/pixel_cosmetics.dart';
import '../data/trophy_sets.dart';
import '../data/background_cosmetics.dart' as bg;
import '../models/avatar_state.dart';
import 'avatar_storage.dart';

class AchievementService extends ChangeNotifier {
  AchievementService._();
  static final instance = AchievementService._();

  AvatarState _state = AvatarState.defaults;
  AvatarState get state => _state;

  final List<String> _pendingUnlocks = [];
  List<String> get pendingUnlocks => List.unmodifiable(_pendingUnlocks);

  /// Trophy set pieces just handed over, not shown to the player yet.
  final List<String> _pendingPieces = [];
  List<String> get pendingPieces => List.unmodifiable(_pendingPieces);
  void dismissPiece(String id) {
    _pendingPieces.remove(id);
    notifyListeners();
  }

  /// Looks at every earned trophy, not just new ones, so anyone who earned
  /// them before the sets existed gets their pieces too.
  Future<void> _grantTrophyPieces() async {
    final fresh = [
      for (final e in trophyPieces.entries)
        if (_state.earnedIds.contains(e.key) &&
            !_state.unlockedIds.contains(e.value.id)) e.value.id,
    ];
    if (fresh.isEmpty) return;
    _state = _state.copyWith(unlockedIds: {..._state.unlockedIds, ...fresh});
    _pendingPieces.addAll(fresh);
    await AvatarStorage.instance.save(_state);
    notifyListeners();
  }

  /// The saved avatar hasn't been read, so [_state] isn't the player's own.
  bool _unread = false;

  /// Waits for the saved avatar, but not forever: after 15 seconds the app
  /// opens anyway, and the avatar is put in place when it does arrive.
  Future<void> init() {
    _unread = true;
    var late = false;
    return _restore(() => late)
        .timeout(const Duration(seconds: 15), onTimeout: () => late = true);
  }

  Future<void> _restore(bool Function() late) async {
    AvatarState saved;
    for (var tries = 1; ; tries++) {
      try {
        saved = await AvatarStorage.instance.load();
        break;
      } catch (e, stack) {
        if (tries == 4) {
          Sentry.captureException(e, stackTrace: stack);
          return;
        }
        await Future.delayed(Duration(milliseconds: 300 * tries));
      }
    }
    // A SAVED state only has whatever ids existed in AvatarState.starterIds
    // at the time it was written -- if that starter set ever grows (a new
    // required-slot default, say), an existing save wouldn't have the new
    // id and could end up with a required slot pointing at nothing
    // unlocked. Re-union against the CURRENT starter set on every load so
    // that can't happen. Deliberately NOT unioning against the full pixel
    // catalog anymore -- that was a placeholder for when there was no real
    // unlock/loot economy yet (see loot_service.dart's reward pool now);
    // doing it here would silently re-unlock everything on every launch and
    // defeat the whole reward system.
    final unlocked = {
      ...saved.unlockedIds,
      ...AvatarState.starterIds,
      if (late()) ..._state.unlockedIds, // won while waiting
    };
    _state = saved.copyWith(unlockedIds: unlocked);
    _unread = false;
    if (unlocked.length != saved.unlockedIds.length) {
      await AvatarStorage.instance.save(_state);
    }
    notifyListeners();
  }

  Future<void> updateState(AvatarState newState) async {
    _state = newState;
    await AvatarStorage.instance.save(_state);
    notifyListeners();
  }

  Future<List<String>> check(CollectionProvider col) async {
    if (_unread) return []; // everything would look newly earned
    final newlyEarned = <String>[];

    for (final achievement in AllAchievements.all) {
      if (_state.earnedIds.contains(achievement.id)) continue;
      if (_meetsCondition(achievement.id, col)) newlyEarned.add(achievement.id);
    }
    if (newlyEarned.isEmpty) {
      await _grantTrophyPieces();
      return [];
    }

    final newUnlocked = Set<String>.from(_state.unlockedIds);
    final newEarned   = Set<String>.from(_state.earnedIds);

    for (final id in newlyEarned) {
      final achievement = AllAchievements.byId[id]!;
      newUnlocked.add(achievement.cosmeticId);
      newEarned.add(id);
    }

    final allOtherIds = AllAchievements.all
        .where((a) => a.id != 'legendary_all')
        .map((a) => a.id)
        .toSet();
    if (allOtherIds.every((id) => newEarned.contains(id)) &&
        !newEarned.contains('legendary_all')) {
      final la = AllAchievements.byId['legendary_all']!;
      newUnlocked.add(la.cosmeticId);
      newEarned.add('legendary_all');
      newlyEarned.add('legendary_all');
    }

    // "gold set" = px_torso_icetroopersuit + px_legs_icetrooper (from
    // roi_100 / legendary_roi) -- was head_18 + outfit_18 against the old
    // retired sprite catalog, remapped onto the pixel catalog's Ice Base
    // Trooper set. legendary_gold's own reward (px_hat_icetrooper) is a
    // separate bonus piece, not part of the set itself, so it can be part
    // of its own trigger condition without the old circularity bug (a
    // gold-set piece requiring itself to unlock).
    if (newUnlocked.containsAll(['px_torso_icetroopersuit', 'px_legs_icetrooper']) &&
        !newEarned.contains('legendary_gold')) {
      final lg = AllAchievements.byId['legendary_gold']!;
      newUnlocked.add(lg.cosmeticId);
      newEarned.add('legendary_gold');
      newlyEarned.add('legendary_gold');
    }

    _state = _state.copyWith(unlockedIds: newUnlocked, earnedIds: newEarned);
    _pendingUnlocks.addAll(newlyEarned);

    await AvatarStorage.instance.save(_state);
    notifyListeners();
    await _grantTrophyPieces();
    return newlyEarned;
  }

  bool _meetsCondition(String id, CollectionProvider col) {
    final sets   = col.sets;
    final market = col.totalMarket;
    final roi    = col.portfolioRoi ?? 0;

    switch (id) {
      case 'first_set':      return sets.isNotEmpty;
      case 'first_ebay':     return sets.any((s) => s.ebayAvg != null);
      case 'sets_10':        return sets.length >= 10;
      case 'sets_25':        return sets.length >= 25;
      case 'sets_50':        return sets.length >= 50;
      case 'sets_100':       return sets.length >= 100;
      case 'legendary_sets': return sets.length >= 250;

      case 'sealed_5':  return sets.where((s) => s.status == 'sealed').length >= 5;
      case 'sealed_10': return sets.where((s) => s.status == 'sealed').length >= 10;
      case 'sealed_25': return sets.where((s) => s.status == 'sealed').length >= 25;

      case 'value_1k':          return market >= 1000;
      case 'value_5k':          return market >= 5000;
      case 'value_10k':         return market >= 10000;
      case 'value_25k':         return market >= 25000;
      case 'legendary_portfolio': return market >= 50000;

      case 'roi_50':  return sets.any((s) => (s.roi ?? 0) >= 50);
      case 'roi_100': return sets.any((s) => (s.roi ?? 0) >= 100);
      case 'roi_200': return sets.any((s) => (s.roi ?? 0) >= 200);
      case 'roi_500': return sets.any((s) => (s.roi ?? 0) >= 500);
      case 'legendary_roi': return roi >= 100;

      case 'theme_starwars':
        return sets.where((s) =>
            s.theme?.toLowerCase().contains('star wars') ?? false).length >= 5;
      case 'theme_ucs':
        return sets.where((s) =>
            (s.subtheme?.toLowerCase().contains('ultimate collector') ?? false) ||
            (s.theme?.toLowerCase().contains('ultimate collector') ?? false)).length >= 3;
      case 'theme_icons':
        return sets.where((s) =>
            s.theme?.toLowerCase().contains('icons') ?? false).length >= 5;
      case 'theme_technic':
        return sets.where((s) =>
            s.theme?.toLowerCase().contains('technic') ?? false).length >= 5;

      default: return false;
    }
  }

  void dismissUnlock(String achievementId) {
    _pendingUnlocks.remove(achievementId);
    notifyListeners();
  }

  // Background only -- bg.CosmeticSlot has just the one value now
  // (background), so the slot check below is really just a defensive
  // guard rather than filtering out other real cases.
  Future<void> equipBackground(bg.BackgroundCosmetic cosmetic) async {
    if (!_state.unlockedIds.contains(cosmetic.id)) return;
    if (cosmetic.slot != bg.CosmeticSlot.background) return;

    _state = _state.copyWith(backgroundId: cosmetic.id);
    await AvatarStorage.instance.save(_state);
    notifyListeners();
  }

  // Equip a cosmetic from the pixel-art figure catalog (head/hat/torso/
  // legs/item) -- the live equip path for everything except background.
  Future<void> equipPixel(PixelCosmetic cosmetic) async {
    if (!_state.unlockedIds.contains(cosmetic.id)) return;

    _state = switch (cosmetic.slot) {
      PixelSlot.head  => _state.copyWith(headId: cosmetic.id),
      PixelSlot.hat   => _state.copyWith(hatId: cosmetic.id),
      PixelSlot.torso => _state.copyWith(torsoId: cosmetic.id),
      PixelSlot.legs  => _state.copyWith(legsId: cosmetic.id),
      PixelSlot.item  => _state.copyWith(itemId: cosmetic.id),
    };
    await AvatarStorage.instance.save(_state);
    notifyListeners();
  }

  Future<void> unequipPixel(PixelSlot slot) async {
    _state = switch (slot) {
      PixelSlot.hat  => _state.copyWith(clearHat: true),
      PixelSlot.item => _state.copyWith(clearItem: true),
      _ => _state,
    };
    await AvatarStorage.instance.save(_state);
    notifyListeners();
  }
}
