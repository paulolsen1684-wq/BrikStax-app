// lib/services/first_steps_service.dart
//
// The Dashboard's "First steps" checklist for new players: four steps, each
// paying a few Briks once. Someone who already had sets when this arrived
// never sees it. It stays until they hide it or finish it.
import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/lego_set.dart';
import '../modules/avatar/data/achievements.dart';
import '../modules/avatar/data/bundles.dart';
import '../modules/avatar/data/hidden_themes.dart';
import '../modules/avatar/data/pixel_cosmetics.dart';
import '../modules/avatar/data/trophy_sets.dart';
import '../modules/avatar/models/avatar_state.dart';
import '../modules/avatar/services/achievement_service.dart';
import '../modules/avatar/services/loot_service.dart';

/// Saved by name: don't rename.
enum FirstStep {
  addSet('Add your first set'),
  seeWorth('See what it\'s worth'),
  pickLook('Pick your look'),
  claimReward('Claim today\'s reward');

  final String label;
  const FirstStep(this.label);
}

typedef Outfit = ({String hat, String torso, String legs});

/// Common hats, tops or legs that no other reward promises: giving those away
/// would spoil a prize someone is working towards.
List<String> freeCommons(PixelSlot slot) {
  final promised = {
    for (final a in AllAchievements.all) a.cosmeticId,
    for (final b in AllBundles.all) ...b.cosmeticIds,
    for (final t in HiddenThemes.all)
      for (final x in t.tiers) x.rewardCosmetic,
    ...trophyPieceById.keys,
    ...AvatarState.starterIds,
  };
  return [for (final c in allPixelCosmetics)
    if (c.slot == slot && c.rarity == PixelRarity.common && !c.isSecret &&
        !c.isQuestExclusive && !promised.contains(c.id)) c.id];
}

class FirstStepsService extends ChangeNotifier {
  FirstStepsService._();
  static final instance = FirstStepsService._();

  static const briksPerStep = 10;
  static const outfitsDealt = 4, outfitsKept = 2;
  static const _kDeal = 'first_steps_outfits', _kKept = 'first_steps_kept';
  static const _kShown = 'first_steps_shown', _kDone = 'first_steps_done';

  SharedPreferences? _prefs;
  bool? _shown; // null until the first launch has decided
  Set<String> _done = {}, _kept = {};
  List<Outfit> _deal = const [];

  /// Pieces of the outfits they chose.
  Set<String> get kept => _kept;

  bool get visible => _shown ?? false;
  bool isDone(FirstStep s) => _done.contains(s.name);
  int get doneCount => FirstStep.values.where(isDone).length;
  FirstStep? get next => FirstStep.values.where((s) => !isDone(s)).firstOrNull;

  Future<void> init() async {
    final p = _prefs = await SharedPreferences.getInstance();
    _shown = p.getBool(_kShown);
    _done = {...?p.getStringList(_kDone)};
    _kept = {...?p.getStringList(_kKept)};
    _deal = [for (final o in p.getStringList(_kDeal) ?? const <String>[])
      if (o.split(' ') case [final h, final t, final l])
        (hat: h, torso: t, legs: l)];
    LootService.instance.removeListener(_checkClaim);
    LootService.instance.addListener(_checkClaim);
  }

  /// Once the collection has loaded: a new player is one with no sets.
  void start(List<LegoSet> sets) {
    if (_shown == null && _prefs != null) _show(sets.isEmpty);
    check(sets);
  }

  void check(List<LegoSet> sets) {
    if (sets.isNotEmpty) finish(FirstStep.addSet);
    // Also counts when eBay had no sales: there is nothing more to see.
    if (sets.any((s) => s.ebayFetchedAt != null)) finish(FirstStep.seeWorth);
    _checkClaim();
  }

  void _checkClaim() {
    if (LootService.instance.streak.lastClaim != null) {
      finish(FirstStep.claimReward);
    }
  }

  /// Four random outfits. Dealt once: leaving and coming back must not be a
  /// way to get a better mix.
  List<Outfit> deal([Random? random]) {
    if (_deal.isNotEmpty) return _deal;
    final owned = AchievementService.instance.state.unlockedIds;
    List<String> draw(PixelSlot slot) {
      final all = freeCommons(slot)..shuffle(random);
      // What they already won comes last, only when the rest runs out.
      return [...all.where((id) => !owned.contains(id)),
          ...all.where(owned.contains)];
    }
    final hats = draw(PixelSlot.hat), tops = draw(PixelSlot.torso),
        legs = draw(PixelSlot.legs);
    _deal = [for (var i = 0; i < outfitsDealt; i++)
      (hat: hats[i], torso: tops[i], legs: legs[i])]..shuffle(random);
    unawaited(_prefs?.setStringList(_kDeal,
        [for (final o in _deal) '${o.hat} ${o.torso} ${o.legs}']));
    return _deal;
  }

  /// Unlocks the chosen outfits, once.
  Future<void> keep(List<Outfit> outfits) async {
    if (_kept.isNotEmpty || outfits.length != outfitsKept) return;
    _kept = {for (final o in outfits) ...[o.hat, o.torso, o.legs]};
    final svc = AchievementService.instance;
    await svc.updateState(svc.state.copyWith(
        unlockedIds: {...svc.state.unlockedIds, ..._kept}));
    await _prefs?.setStringList(_kKept, [..._kept]);
    finish(FirstStep.pickLook);
  }

  void finish(FirstStep s) {
    if (!visible || !_done.add(s.name)) return;
    unawaited(_pay());
    notifyListeners();
  }

  Future<void> _pay() async {
    // Saved first: a crash in between must not pay twice.
    await _prefs?.setStringList(_kDone, [..._done]);
    await LootService.instance.addBriks(briksPerStep);
  }

  void hide() => _show(false);

  void _show(bool on) {
    _shown = on;
    unawaited(_prefs?.setBool(_kShown, on));
    notifyListeners();
  }
}
