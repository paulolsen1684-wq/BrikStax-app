// lib/modules/avatar/data/item_source.dart
//
// Where an avatar item comes from, in words, for the avatar editor's item
// card. Conditions and counts mirror AchievementService._meetsCondition and
// LootService._meetsBundleCondition; change them together
// (test/item_source_test.dart compares them).
import '../../../models/lego_set.dart';
import '../../../providers/collection.dart';
import '../../../services/first_steps_service.dart';
import '../../../services/invite_service.dart';
import '../models/avatar_state.dart';
import 'achievements.dart';
import 'bundles.dart';
import 'hidden_themes.dart';
import 'background_cosmetics.dart' show backgroundCosmeticsById;
import 'pixel_cosmetics.dart';
import 'trophy_sets.dart';

class ItemSource {
  final String text;
  final double? have, goal; // null when it can't be counted
  final bool money;
  const ItemSource(this.text, {this.have, this.goal, this.money = false});

  double? get fraction => goal == null ? null : (have! / goal!).clamp(0, 1);

  /// "22 of 250", "$4,820 of $10,000".
  String? get progress =>
      goal == null ? null : '${_fmt(have!)} of ${_fmt(goal!)}';

  String _fmt(double v) {
    final n = v.floor().toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
    return money ? '\$$n' : n;
  }
}

typedef ItemCount = ({double have, double goal, bool money});

ItemCount? progressFor(String id, CollectionProvider col) {
  final sets = col.sets;
  ItemCount n(num have, num goal) =>
      (have: have.toDouble(), goal: goal.toDouble(), money: false);
  ItemCount value(num goal) =>
      (have: col.totalMarket, goal: goal.toDouble(), money: true);
  int sealed() => sets.where((s) => s.status == 'sealed').length;
  int theme(List<String> needles, {bool sub = true}) => sets.where((LegoSet s) {
        final t = s.theme?.toLowerCase() ?? '';
        final st = sub ? s.subtheme?.toLowerCase() ?? '' : '';
        return needles.any((x) => t.contains(x) || st.contains(x));
      }).length;

  return switch (id) {
    'first_set'      => n(sets.length, 1),
    'sets_10' || 'bundle_city'   => n(sets.length, 10),
    'sets_25' || 'bundle_viking' => n(sets.length, 25),
    'sets_50' || 'bundle_master' => n(sets.length, 50),
    'sets_100'       => n(sets.length, 100),
    'legendary_sets' => n(sets.length, 250),
    'sealed_5'  => n(sealed(), 5),
    'sealed_10' => n(sealed(), 10),
    'sealed_25' => n(sealed(), 25),
    'value_1k'  => value(1000),
    'value_5k' || 'bundle_space' => value(5000),
    'value_10k' || 'bundle_gold' => value(10000),
    'value_25k' => value(25000),
    'legendary_portfolio' => value(50000),
    'theme_starwars' || 'bundle_xwing' => n(theme(['star wars'], sub: false), 5),
    'theme_ucs' || 'bundle_ucs' => n(theme(['ultimate collector']), 3),
    'theme_icons'   => n(theme(['icons'], sub: false), 5),
    'theme_technic' => n(theme(['technic'], sub: false), 5),
    'bundle_castle'     => n(theme(['castle'], sub: false), 1),
    'bundle_spellbound' => n(theme(['harry potter', 'wizarding']), 5),
    'bundle_botanical'  => n(theme(['botanical']), 3),
    'bundle_grandprix'  => n(theme(['speed champions']), 5),
    'bundle_storm'      => n(theme(['ninjago']), 8),
    'bundle_landmark'   => n(theme(['icons', 'architecture']), 3),
    'bundle_frostfall'  => n(theme(['winter village', 'winter']), 2),
    'bundle_curio'      => n(theme(['ideas']), 3),
    _ => null,
  };
}

({bool secret, bool event}) _flags(String id) {
  final p = pixelCosmeticsById[id], b = backgroundCosmeticsById[id];
  return (
    secret: p?.isSecret ?? b?.isSecret ?? false,
    event: p?.isQuestExclusive ?? b?.isQuestExclusive ?? false,
  );
}

/// Shown for an item the player has.
String sourceOfOwned(String id) {
  if (AvatarState.starterIds.contains(id)) return 'Yours from the start';
  if (_flags(id).secret) return 'A rare surprise';
  if (trophyPieceById[id] case final p?) return '${p.trophy} trophy';
  if (inviteItemIds.contains(id)) return 'From inviting friends';
  if (FirstStepsService.instance.kept.contains(id)) {
    return 'From your first outfits';
  }
  if (_flags(id).event) {
    return 'Special event item';
  }
  for (final b in AllBundles.all) {
    if (b.cosmeticIds.contains(id)) return 'Part of the ${b.name} bundle';
  }
  for (final a in AllAchievements.all) {
    if (a.cosmeticId == id) return '${a.name} reward';
  }
  if (HiddenThemes.all.any((t) =>
      t.tiers.any((x) => x.rewardCosmetic == id))) {
    return 'Hidden theme reward';
  }
  return 'Daily reward item';
}

/// How to get an item the player is missing. With several ways, the one
/// they're closest to finishing.
ItemSource sourceOfMissing(String id, CollectionProvider col,
    {Set<String> earned = const {}}) {
  ItemSource of(String key, String text) {
    final c = progressFor(key, col);
    return ItemSource(text, have: c?.have, goal: c?.goal,
        money: c?.money ?? false);
  }

  if (_flags(id).secret) {
    return const ItemSource('A rare surprise. Keep opening your daily reward.');
  }
  for (final e in trophyPieces.entries) {
    if (e.value.id != id) continue;
    return of(e.key, '${e.value.trophy} trophy: '
        '${AllAchievements.byId[e.key]!.condition}');
  }
  for (final r in inviteRewards) {
    if (r.items.contains(id)) {
      return ItemSource('Invite ${r.friends} friends',
          have: InviteService.instance.friends.toDouble(),
          goal: r.friends.toDouble());
    }
  }
  if (_flags(id).event) {
    return const ItemSource('From special events. Watch the Dashboard.');
  }

  final ways = [
    for (final a in AllAchievements.all)
      if (a.cosmeticId == id && !earned.contains(a.id)) of(a.id, a.condition),
    for (final b in AllBundles.all)
      if (b.cosmeticIds.contains(id))
        of(b.id, '${b.name} bundle: ${b.unlockCondition}'),
  ]..sort((a, b) => (b.fraction ?? -1).compareTo(a.fraction ?? -1));
  if (ways.isNotEmpty) return ways.first;

  for (final t in HiddenThemes.all) {
    if (t.tiers.any((x) => x.rewardCosmetic == id)) {
      return ItemSource('Hidden theme: "${t.hint}"');
    }
  }
  return const ItemSource('From your daily reward or the Brik Shop.');
}
