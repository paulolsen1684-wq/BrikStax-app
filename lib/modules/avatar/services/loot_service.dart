// lib/modules/avatar/services/loot_service.dart
//
// The loot pool is every BackgroundCosmetic (backgrounds) PLUS every
// PixelCosmetic (head/hat/torso/legs/item -- the live figure catalog) minus
// each slot's starter/default item (nobody should "win" the thing they
// already start with) and minus anything reserved for a hidden theme /
// bundle / secret drop. Pixel items joined the pool once the catalog grew
// past a small preview batch and got real rarity data -- see
// PixelRarityX.asCosmeticRarity for how its 4 tiers map onto this file's
// existing 5-tier CosmeticRarity economy rather than needing a second one.
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../../providers/collection.dart';
import '../data/bundles.dart';
import '../data/hidden_themes.dart';
import '../data/pixel_cosmetics.dart' as pixel;
import '../data/background_cosmetics.dart' as bg;
import '../models/avatar_state.dart';
import '../models/bundle.dart';
import '../models/loot_roll.dart';
import 'achievement_service.dart';

/// Result of a claim or purchase: the roll plus any Briks earned.
class ClaimResult {
  final LootRoll roll;
  final int      briksEarned; // includes the +1 daily drip and any dupe payout
  final bool     wasDupe;
  const ClaimResult({
    required this.roll,
    this.briksEarned = 0,
    this.wasDupe = false,
  });
}

/// One rollable reward: an id from either catalog plus its rarity, unified
/// so the roll/pool logic doesn't need to care which catalog it came from.
class _RewardEntry {
  final String id;
  final bg.CosmeticRarity rarity;
  const _RewardEntry(this.id, this.rarity);
}

// Starter items every player begins with -- excluded from the pool, same
// as the old catalog's isDefault flag did. Only the background
// side of the pool uses this; the pixel side below uses
// AvatarState.starterIds instead, which is the figure catalog's starter
// set. 'bg_cream' is the only entry now -- head_01/helmet_38/outfit_34
// (stale ids from the retired figure catalog) were removed 2026-08-12
// along with the rest of that system's leftovers.
const _starterIds = {'bg_cream'};

// isSecret background cosmetics are excluded from the normal pool -- they'd
// otherwise just be an ordinary roll at whatever rarity they're tagged,
// no rarer than any other legendary item. _maybeSecretDrop below is the
// separate, much-lower-odds check that actually reaches them.
//
// Hidden-theme and bundle rewards are excluded too, for the same reason:
// they're meant to be exclusive to completing that theme/bundle, not also
// winnable as an ordinary random roll.
final Set<String> _themeAndBundleIds = {
  for (final theme in HiddenThemes.all)
    for (final tier in theme.tiers) tier.rewardCosmetic,
  for (final bundle in AllBundles.all) ...bundle.cosmeticIds,
};

List<_RewardEntry> get _rewardPool => [
  ...bg.allBackgroundCosmetics
      .where((c) =>
          !_starterIds.contains(c.id) &&
          !c.isSecret &&
          !c.isQuestExclusive &&
          !_themeAndBundleIds.contains(c.id))
      .map((c) => _RewardEntry(c.id, c.rarity)),
  ...pixel.allPixelCosmetics
      .where((c) =>
          !AvatarState.starterIds.contains(c.id) &&
          !c.isSecret &&
          !c.isQuestExclusive &&
          !_themeAndBundleIds.contains(c.id))
      .map((c) => _RewardEntry(c.id, c.rarity.asCosmeticRarity)),
];

// extends ChangeNotifier as of 2026-09-05 -- this class previously had no
// way to tell anything it had changed, which meant every screen showing
// derived state (briks, streak.canClaim, unlocked bundles) had to remember
// to force its own rebuild by hand after any call here. Real bug this
// caused: dashboard_avatar_card.dart's DailyBrickClaimCard listened to
// AchievementService instead (the wrong service) since that's what its
// ListenableBuilder happened to be wrapped in already -- it only looked
// correct because claimDaily() also touches AchievementService on a
// non-dupe roll. On a DUPE roll (paid out as Briks instead, AchievementService
// untouched) the card never rebuilt at all, staying stuck on "Claim" even
// though the claim had actually gone through. Every public method that
// mutates streak/briks/unlockedBundles now calls notifyListeners() at the
// end so ListenableBuilder/context.watch can depend on this service
// directly instead of piggybacking on a different one's notifications.
class LootService extends ChangeNotifier {
  LootService._();
  static final instance = LootService._();

  Database? _db;
  DailyStreak _streak = DailyStreak.empty;
  final Set<String> _unlockedBundles = {}; // condition met
  final Set<String> _grantedBundles = {};  // pieces actually handed over
  int _briks = 0;
  final _rng = Random.secure();

  // `canClaim` is normally only ever recomputed against the current date
  // by DailyStreak.fromJson, called exclusively from init() at cold app
  // start. There's no AppLifecycleState observer anywhere in this app, so
  // nothing rechecks it if the session stays alive across local midnight
  // (backgrounded, not force-quit) -- every one of this getter's 4 call
  // sites (daily_claim_screen, dashboard_avatar_card,
  // DailyFiveService.isDone(checkin), claimDaily's own guard) would keep
  // showing yesterday's "already claimed" state until a full restart.
  // Self-corrects here instead, at the one shared read path, rather than
  // needing every call site to remember an ensureToday()-style call first.
  DailyStreak get streak {
    if (!_streak.canClaim && _streak.lastClaim != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final lastDay = DateTime(
          _streak.lastClaim!.year, _streak.lastClaim!.month, _streak.lastClaim!.day);
      if (lastDay.isBefore(today)) {
        _streak = DailyStreak(
          streak:    _streak.streak,
          longest:   _streak.longest,
          lastClaim: _streak.lastClaim,
          canClaim:  true,
          nextTier:  _streak.nextTier,
        );
        // Fire-and-forget, deliberately not awaited -- this is a getter, and
        // this getter is read directly inside build() methods (daily_claim_
        // screen, DailyBrickClaimCard), so calling notifyListeners()
        // SYNCHRONOUSLY here (as _saveStreak does at its end) would risk a
        // "called during build" reentrancy error if a widget reading .streak
        // is itself what triggered this self-correction. Calling the async
        // _saveStreak() without awaiting defers its notifyListeners() to a
        // later microtask, after the current build has finished -- and as a
        // bonus this now actually PERSISTS the corrected canClaim:true
        // instead of leaving it real only in memory until the next explicit
        // claim (a second, smaller gap the original self-correction had:
        // force-quitting the app right after midnight but before claiming
        // would have re-lost the correction on next cold start).
        _saveStreak();
      }
    }
    return _streak;
  }

  int get briks => _briks;

  /// Earned bundles whose pieces haven't been handed over yet. Anything
  /// earned before 2026-12-19 lands here too: the popup that grants the
  /// pieces was never opened by anything, so those were recorded but never
  /// given out.
  List<CosmeticBundle> get pendingBundles => [
    for (final b in AllBundles.all)
      if (_unlockedBundles.contains(b.id) && !_grantedBundles.contains(b.id)) b,
  ];

  // ── Briks economy table ────────────────────────────────────────────────
  // Dupe payout = full rarity value. Guaranteed roll cost = same number,
  // so 2 dupes of a tier always buy 1 roll of the tier above.
  static int brikValue(bg.CosmeticRarity r) => switch (r) {
    bg.CosmeticRarity.common    => 1,
    bg.CosmeticRarity.uncommon  => 2,
    bg.CosmeticRarity.rare      => 4,
    bg.CosmeticRarity.epic      => 8,
    bg.CosmeticRarity.legendary => 16,
  };

  static int brikCost(bg.CosmeticRarity r) => brikValue(r);

  /// Rarity of any catalog id, background or pixel (figure) -- used
  /// to price dupe payouts for grants that don't go through the normal roll
  /// pool (bundle pieces, hidden-theme rewards).
  bg.CosmeticRarity? rarityOf(String id) =>
      bg.backgroundCosmeticsById[id]?.rarity ??
      pixel.pixelCosmeticsById[id]?.rarity.asCosmeticRarity;

  /// Unlocks [id] into [unlockedIds] if it's new; otherwise returns its
  /// rarity's Brik value as dupe compensation (0 if unlocked but newly
  /// added, or if the id doesn't resolve to a real rarity). Mutates
  /// [unlockedIds] in place -- callers still own persisting the result.
  ///
  /// Shared by every grant path that can hand out an id the player might
  /// already own: claimDaily, grantBonusRoll, equipBundle, unlockBundle
  /// here, and HiddenThemeService.checkAndGrant. All five used to
  /// reimplement this same "already owned? pay Briks : unlock" branch by
  /// hand.
  int unlockOrDupePayout(String id, Set<String> unlockedIds) {
    if (unlockedIds.contains(id)) {
      final r = rarityOf(id);
      return r != null ? brikValue(r) : 0;
    }
    unlockedIds.add(id);
    return 0;
  }

  // ── Secret drops ─────────────────────────────────────────────────────────
  // A flat, independent ~1.5% chance per free/earned roll (daily claim or
  // bonus roll -- NOT the paid guaranteed roll, since buying a specific
  // rarity on demand should never be able to shortcut a surprise). Checked
  // before the normal tier-distribution roll; a hit replaces that roll for
  // this claim rather than stacking an extra grant on top, keeping "one
  // thing per claim" simple. Pulls from every isSecret background cosmetic the
  // player hasn't already unlocked -- add more by tagging new catalog
  // entries isSecret: true, nothing here needs to change.
  static const double _secretDropChance = 0.015;

  String? _maybeSecretDrop() {
    final owned = AchievementService.instance.state.unlockedIds;
    final pool = <String>[
      ...bg.allBackgroundCosmetics
          .where((c) => c.isSecret && !owned.contains(c.id))
          .map((c) => c.id),
      ...pixel.allPixelCosmetics
          .where((c) => c.isSecret && !owned.contains(c.id))
          .map((c) => c.id),
    ];
    if (pool.isEmpty) return null; // every secret already found
    if (_rng.nextDouble() >= _secretDropChance) return null;
    return pool[_rng.nextInt(pool.length)];
  }

  /// How many rewards of [r] the player does NOT yet own.
  int remainingOfRarity(bg.CosmeticRarity r) {
    final owned = AchievementService.instance.state.unlockedIds;
    return _rewardPool
        .where((c) => c.rarity == r && !owned.contains(c.id))
        .length;
  }

  Future<Database> get _database async {
    _db ??= await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'brikstax_loot.db');
    return openDatabase(
      path,
      version: 2,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE loot_state (
            id   INTEGER PRIMARY KEY DEFAULT 1,
            data TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE bundle_state (
            id   INTEGER PRIMARY KEY DEFAULT 1,
            data TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE wallet (
            id    INTEGER PRIMARY KEY DEFAULT 1,
            briks INTEGER NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldV, newV) async {
        if (oldV < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS wallet (
              id    INTEGER PRIMARY KEY DEFAULT 1,
              briks INTEGER NOT NULL
            )
          ''');
        }
      },
    );
  }

  /// The saved Briks, streak and bundles couldn't be read. Nothing is saved
  /// while that is so, or an empty wallet would replace the real one.
  bool _unread = false;

  Future<void> init() async {
    for (var tries = 1; ; tries++) {
      try {
        await _read();
        _unread = false;
        break;
      } catch (e, stack) {
        _unread = true;
        if (tries == 4) {
          Sentry.captureException(e, stackTrace: stack);
          break;
        }
        await Future.delayed(Duration(milliseconds: 300 * tries));
      }
    }
    notifyListeners();
  }

  Future<void> _read() async {
    final db    = await _database;
    final sRows = await db.query('loot_state', where: 'id = 1');
    final bRows = await db.query('bundle_state', where: 'id = 1');
    // Row 2 of the same table, so no schema change was needed.
    final gRows = await db.query('bundle_state', where: 'id = 2');
    final wRows = await db.query('wallet', where: 'id = 1');
    if (wRows.isNotEmpty) _briks = wRows.first['briks'] as int;
    // A damaged row stays damaged: go on without it.
    try {
      if (sRows.isNotEmpty) {
        _streak = DailyStreak.fromJson(
            jsonDecode(sRows.first['data'] as String) as Map<String, dynamic>);
      }
    } catch (_) {}
    for (final (rows, into) in [
      (bRows, _unlockedBundles), (gRows, _grantedBundles),
    ]) {
      try {
        if (rows.isNotEmpty) {
          into.addAll((jsonDecode(rows.first['data'] as String) as List)
              .cast<String>());
        }
      } catch (_) {}
    }
  }

  // All three save helpers notify at the end, after the write attempt --
  // whether or not persistence actually succeeds, the in-memory state (what
  // every listener actually reads) has already changed by the time any of
  // these is called, so the UI should reflect it regardless. This is also
  // the one shared choke point every public mutator (claimDaily, addBriks,
  // spendBriks, equipBundle, unlockBundle, etc.) already passes through, so
  // notifying here covers all of them without needing a call in each.
  Future<void> _saveStreak() async {
    if (_unread) return notifyListeners();
    try {
      final db = await _database;
      await db.insert('loot_state',
          {'id': 1, 'data': jsonEncode(_streak.toJson())},
          conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _saveBundles() async {
    if (_unread) return notifyListeners();
    try {
      final db = await _database;
      await db.insert('bundle_state',
          {'id': 1, 'data': jsonEncode(_unlockedBundles.toList())},
          conflictAlgorithm: ConflictAlgorithm.replace);
      await db.insert('bundle_state',
          {'id': 2, 'data': jsonEncode(_grantedBundles.toList())},
          conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _saveBriks() async {
    if (_unread) return notifyListeners();
    try {
      final db = await _database;
      await db.insert('wallet', {'id': 1, 'briks': _briks},
          conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> addBriks(int n) async {
    _briks += n;
    await _saveBriks();
  }

  /// Returns false (and spends nothing) if the balance is insufficient.
  Future<bool> spendBriks(int n) async {
    if (_briks < n) return false;
    _briks -= n;
    await _saveBriks();
    return true;
  }

  // ── Daily odds and streak days (also shown on the Daily Reward screen) ───
  /// Percent chance per rarity, common to legendary, for each brick tier.
  static const _odds = {
    BrickTier.common: [50.0, 30.0, 14.0, 5.0, 1.0],
    BrickTier.rare:   [0.0, 10.0, 40.0, 38.0, 12.0],
    BrickTier.epic:   [0.0, 0.0, 0.0, 25.0, 75.0],
  };

  static bg.CosmeticRarity? _guaranteeFor(int day) => switch (day) {
    7   => bg.CosmeticRarity.rare,
    30  => bg.CosmeticRarity.epic,
    100 => bg.CosmeticRarity.legendary,
    _   => null,
  };

  /// Real odds for a claim on [day] of a streak, milestone floor included.
  static List<double> oddsForDay(int day) {
    final odds = [..._odds[DailyStreak.tierForStreak(day - 1)]!];
    final floor = _guaranteeFor(day)?.index ?? 0;
    for (var i = 0; i < floor; i++) {
      odds[floor] += odds[i];
      odds[i] = 0;
    }
    return odds;
  }

  /// The streak day a claim at [now] counts as: 1 after a missed day.
  static int claimDay(DailyStreak s, DateTime now) {
    final last = s.lastClaim;
    if (last == null) return 1;
    // Built from the date, not "24 hours ago": a day is 23 or 25 hours long
    // when the clocks change, which used to break the streak.
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    return DateTime(last.year, last.month, last.day) == yesterday
        ? s.streak + 1 : 1;
  }

  /// Days in a row as of [now]: 0 once a day has been missed, even though
  /// the old count is kept until the next claim.
  static int daysInARow(DailyStreak s, DateTime now) =>
      s.canClaim ? claimDay(s, now) - 1 : s.streak;

  // ── Daily claim ──────────────────────────────────────────────────────────
  Future<ClaimResult?> claimDaily() async {
    if (!_streak.canClaim) return null;

    final now     = DateTime.now();
    final newStreak = claimDay(_streak, now);
    final minRarity = _guaranteeFor(newStreak);

    final tier = DailyStreak.tierForStreak(newStreak - 1);
    final roll = _maybeSecretDrop() ?? _rollLoot(tier, minRarity: minRarity);

    _streak = DailyStreak(
      streak:    newStreak,
      longest:   max(newStreak, _streak.longest),
      lastClaim: now,
      canClaim:  false,
      nextTier:  DailyStreak.tierForStreak(newStreak),
    );
    await _saveStreak();

    // Grant the cosmetic — or, if it's a dupe, pay out Briks instead
    final svc     = AchievementService.instance;
    final state   = svc.state;
    final wasDupe = state.unlockedIds.contains(roll);

    final newUnlocked = Set<String>.from(state.unlockedIds);
    final earned = 1 + unlockOrDupePayout(roll, newUnlocked); // daily drip — every claim pays at least 1 Brik
    if (!wasDupe) await svc.updateState(state.copyWith(unlockedIds: newUnlocked));
    await addBriks(earned);

    return ClaimResult(
      roll: LootRoll(
        cosmeticId: roll,
        tier:       tier,
        rolledAt:   now,
      ),
      briksEarned: earned,
      wasDupe:     wasDupe,
    );
  }

  String _rollLoot(BrickTier tier, {bg.CosmeticRarity? minRarity}) {
    final double roll = _rng.nextDouble();

    var target = bg.CosmeticRarity.legendary;
    var sum = 0.0;
    for (final (i, p) in _odds[tier]!.indexed) {
      sum += p;
      if (roll * 100 < sum) {
        target = bg.CosmeticRarity.values[i];
        break;
      }
    }

    // Apply streak milestone guarantee: never roll below minRarity
    if (minRarity != null && target.index < minRarity.index) {
      target = minRarity;
    }

    // Get rewards of that rarity not yet unlocked
    final state = AchievementService.instance.state;
    final pool  = _rewardPool.where((c) => c.rarity == target).toList();
    final unlocked = pool.where((c) => !state.unlockedIds.contains(c.id)).toList();

    // If all of target rarity are owned, pick any not owned
    final candidates = unlocked.isNotEmpty
        ? unlocked
        : _rewardPool.where((c) => !state.unlockedIds.contains(c.id)).toList();

    // If everything is owned, pick any reward (claimDaily converts to Briks)
    if (candidates.isEmpty) {
      final all = _rewardPool;
      return all[_rng.nextInt(all.length)].id;
    }

    return candidates[_rng.nextInt(candidates.length)].id;
  }

  // ── Brik Shop: buy a guaranteed roll of a chosen rarity ─────────────────
  /// Returns null if balance is insufficient or no unowned items of that
  /// rarity remain. Otherwise spends Briks, grants a random unowned reward
  /// of exactly [rarity], and returns the result for the reveal popup.
  Future<ClaimResult?> buyGuaranteedRoll(bg.CosmeticRarity rarity) async {
    final cost = brikCost(rarity);
    if (_briks < cost) return null;

    final svc   = AchievementService.instance;
    final state = svc.state;
    final pool  = _rewardPool
        .where((c) => c.rarity == rarity && !state.unlockedIds.contains(c.id))
        .toList();
    if (pool.isEmpty) return null;

    final pick = pool[_rng.nextInt(pool.length)];

    final ok = await spendBriks(cost);
    if (!ok) return null;

    final newUnlocked = Set<String>.from(state.unlockedIds)..add(pick.id);
    await svc.updateState(state.copyWith(unlockedIds: newUnlocked));

    return ClaimResult(
      roll: LootRoll(
        cosmeticId: pick.id,
        tier: switch (rarity) {
          bg.CosmeticRarity.common   => BrickTier.common,
          bg.CosmeticRarity.uncommon => BrickTier.common,
          bg.CosmeticRarity.rare     => BrickTier.rare,
          _                            => BrickTier.epic,
        },
        rolledAt: DateTime.now(),
      ),
    );
  }

  // ── Bonus rolls (scanner rewards etc. — wire up when scanner goes live) ──
  /// Grants a free roll, optionally with a rarity floor. First-ever barcode
  /// scan should call this with minRarity: CosmeticRarity.epic; every 10th
  /// scan calls it with no floor.
  Future<ClaimResult?> grantBonusRoll({bg.CosmeticRarity? minRarity}) async {
    final roll = _maybeSecretDrop() ?? _rollLoot(BrickTier.common, minRarity: minRarity);
    final svc     = AchievementService.instance;
    final state   = svc.state;
    final wasDupe = state.unlockedIds.contains(roll);

    final newUnlocked = Set<String>.from(state.unlockedIds);
    final earned = unlockOrDupePayout(roll, newUnlocked);
    if (wasDupe) {
      await addBriks(earned);
    } else {
      await svc.updateState(state.copyWith(unlockedIds: newUnlocked));
    }

    return ClaimResult(
      roll: LootRoll(
        cosmeticId: roll,
        tier:       BrickTier.common,
        rolledAt:   DateTime.now(),
      ),
      briksEarned: earned,
      wasDupe:     wasDupe,
    );
  }

  // ── Bundle checking ──────────────────────────────────────────────────────
  Future<List<CosmeticBundle>> checkBundles(CollectionProvider col) async {
    if (_unread) return []; // everything would look newly completed
    final newBundles = <CosmeticBundle>[];

    for (final bundle in AllBundles.all) {
      if (_unlockedBundles.contains(bundle.id)) continue;
      if (_meetsBundleCondition(bundle.id, col)) {
        newBundles.add(bundle);
        _unlockedBundles.add(bundle.id);
      }
    }

    if (newBundles.isNotEmpty) await _saveBundles();
    return newBundles;
  }

  bool _meetsBundleCondition(String bundleId, CollectionProvider col) {
    final sets   = col.sets;
    final market = col.totalMarket;
    final roi    = col.portfolioRoi ?? 0;

    switch (bundleId) {
      case 'bundle_xwing':
        return sets.where((s) =>
            s.theme?.toLowerCase().contains('star wars') ?? false).length >= 5;
      case 'bundle_ucs':
        return sets.where((s) =>
            (s.subtheme?.toLowerCase().contains('ultimate collector') ?? false) ||
            (s.theme?.toLowerCase().contains('ultimate collector') ?? false)).length >= 3;
      case 'bundle_castle':
        return sets.any((s) => s.theme?.toLowerCase().contains('castle') ?? false);
      case 'bundle_viking':
        return sets.length >= 25;
      case 'bundle_city':
        return sets.length >= 10;
      case 'bundle_master':
        return sets.length >= 50;
      case 'bundle_space':
        return market >= 5000;
      case 'bundle_gold':
        return market >= 10000;
      case 'bundle_pearl':
        return roi >= 100;

      // ── Phase-2 theme bundles ──────────────────────────────────────────
      case 'bundle_spellbound':
        return _themeCount(sets, ['harry potter', 'wizarding']) >= 5;
      case 'bundle_botanical':
        return _themeCount(sets, ['botanical']) >= 3;
      case 'bundle_grandprix':
        return _themeCount(sets, ['speed champions']) >= 5;
      case 'bundle_storm':
        return _themeCount(sets, ['ninjago']) >= 8;
      case 'bundle_landmark':
        return _themeCount(sets, ['icons', 'architecture']) >= 3;
      case 'bundle_frostfall':
        return _themeCount(sets, ['winter village', 'winter']) >= 2;
      case 'bundle_curio':
        return _themeCount(sets, ['ideas']) >= 3;

      default:
        return false;
    }
  }

  /// Counts sets whose theme OR subtheme contains any of [needles]
  /// (all lower-case substrings).
  int _themeCount(List sets, List<String> needles) {
    return sets.where((s) {
      final t  = (s.theme as String?)?.toLowerCase() ?? '';
      final st = (s.subtheme as String?)?.toLowerCase() ?? '';
      return needles.any((n) => t.contains(n) || st.contains(n));
    }).length;
  }

  // ── Equip a full bundle ──────────────────────────────────────────────────
  // Both grant paths claim the id in _grantedBundles before their first
  // await, so a bundle can only ever pay out once.
  Future<void> equipBundle(String bundleId) async {
    final bundle = AllBundles.byId[bundleId];
    if (bundle == null || !_grantedBundles.add(bundleId)) return;

    final svc   = AchievementService.instance;
    var   state = svc.state;

    // Unlock all pieces — a piece already owned (reused across bundles/
    // theme tiers) pays out Briks instead of granting nothing, same as any
    // other dupe.
    final newUnlocked = Set<String>.from(state.unlockedIds);
    var earned = 0;
    for (final id in bundle.cosmeticIds) {
      earned += unlockOrDupePayout(id, newUnlocked);
    }
    state = state.copyWith(unlockedIds: newUnlocked);

    // Equip each piece -- background resolves against the background catalog,
    // every figure slot (head/hat/torso/legs/item) against the pixel
    // catalog now that bundle.cosmeticIds points at it.
    for (final id in bundle.cosmeticIds) {
      final sc = bg.backgroundCosmeticsById[id];
      if (sc != null) {
        if (sc.slot == bg.CosmeticSlot.background) {
          state = state.copyWith(backgroundId: id);
        }
        continue;
      }
      final pc = pixel.pixelCosmeticsById[id];
      if (pc == null) continue;
      state = switch (pc.slot) {
        pixel.PixelSlot.head  => state.copyWith(headId: id),
        pixel.PixelSlot.hat   => state.copyWith(hatId: id),
        pixel.PixelSlot.torso => state.copyWith(torsoId: id),
        pixel.PixelSlot.legs  => state.copyWith(legsId: id),
        pixel.PixelSlot.item  => state.copyWith(itemId: id),
      };
    }

    await svc.updateState(state);
    await _saveBundles();
    if (earned > 0) await addBriks(earned);
  }

  /// Dev mode off takes every piece back, so earned bundles must be offered
  /// again: some of their pieces can't be had any other way.
  Future<void> resetBundleGrants() async {
    _grantedBundles.clear();
    await _saveBundles();
  }

  // ── Unlock bundle pieces only (no equip) ─────────────────────────────────
  Future<void> unlockBundle(String bundleId) async {
    final bundle = AllBundles.byId[bundleId];
    if (bundle == null || !_grantedBundles.add(bundleId)) return;

    final svc   = AchievementService.instance;
    final state = svc.state;
    final newUnlocked = Set<String>.from(state.unlockedIds);
    var earned = 0;
    for (final id in bundle.cosmeticIds) {
      earned += unlockOrDupePayout(id, newUnlocked);
    }
    await svc.updateState(state.copyWith(unlockedIds: newUnlocked));
    await _saveBundles();
    if (earned > 0) await addBriks(earned);
  }
}
