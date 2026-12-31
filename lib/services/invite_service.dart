// lib/services/invite_service.dart
//
// Invite a friend. Each phone has one code. A friend enters it, and it counts
// once they have [setsNeeded] sets. Only the inviter is rewarded: Apple has
// rejected apps that reward the new person for joining. The Worker keeps the
// count (/invite/...), and each reward is paid once, here on the device.
//
// Hidden until the Worker's FEATURE_INVITES switch is on (or in dev mode).
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/lego_set.dart';
import '../modules/avatar/services/achievement_service.dart';
import '../modules/avatar/services/dev_mode.dart';
import '../modules/avatar/services/loot_service.dart';
import 'constants.dart';
import 'device_identity.dart';
import 'feature_flag_service.dart';

class InviteReward {
  final int friends, briks;
  final List<String> items; // an outfit (legs, torso, hat) or a Den room
  final String name;
  const InviteReward(this.friends, this.name,
      {this.briks = 0, this.items = const []});

  bool get isRoom => items.length == 1;
}

const inviteRewards = [
  InviteReward(1, '100 Briks', briks: 100),
  InviteReward(3, 'Block Party outfit', items: ['px_legs_party',
    'px_torso_party', 'px_hat_party']),
  InviteReward(5, 'Clubhouse room', items: ['bg_clubhouse']),
];

/// Items that only come from inviting friends.
final inviteItemIds = {for (final r in inviteRewards) ...r.items};

class InviteService extends ChangeNotifier {
  InviteService._();
  static final instance = InviteService._();

  static const setsNeeded = 3;
  static const newPlayerDays = 30;
  static const _kCode = 'invite_code', _kFriends = 'invite_friends',
      _kPaid = 'invite_paid', _kUsed = 'invite_used_code',
      _kConfirmed = 'invite_confirmed';

  @visibleForTesting late http.Client client = http.Client();

  SharedPreferences? _prefs;
  String? _code, _used;
  int _friends = 0, _waiting = 0;
  bool _confirmed = false, _confirming = false;
  Set<int> _paid = {};
  final List<InviteReward> _pending = [];

  String? get code => _code;
  int get friends => _friends;
  /// Friends who entered the code but don't have enough sets yet.
  int get waiting => _waiting;
  String? get usedCode => _used;
  /// Rewards earned but not shown yet, see RewardPopupHost.
  List<InviteReward> get pending => List.unmodifiable(_pending);
  InviteReward? get next =>
      inviteRewards.where((r) => r.friends > _friends).firstOrNull;

  bool get enabled => FeatureFlagService.instance.invitesEnabled ||
      DevMode.instance.isOn;

  static String linkFor(String code) => '$kSiteUrl/invite?c=$code';

  /// A code only counts for someone new: no sets yet, or the first one added
  /// in the last [newPlayerDays] days.
  static bool canUseCode(Iterable<LegoSet> sets, DateTime now) =>
      sets.every((s) => now.difference(s.addedAt).inDays < newPlayerDays);

  Future<void> init() async {
    final p = _prefs = await SharedPreferences.getInstance();
    _code = p.getString(_kCode);
    _friends = p.getInt(_kFriends) ?? 0;
    _used = p.getString(_kUsed);
    _confirmed = p.getBool(_kConfirmed) ?? false;
    _paid = {...?p.getStringList(_kPaid)?.map(int.parse)};
    _waiting = 0;
    _pending.clear();
  }

  /// At launch: has anyone joined? Only for people who have shared a code.
  Future<void> checkFriends() async {
    if (enabled && _code != null) await refresh();
  }

  /// Gets the code (making it the first time) and the count, then pays what
  /// was earned. False when the server can't be reached.
  Future<bool> refresh() async {
    final (status, d) = await _post('code');
    final code = d['code'];
    if (status != 200 || code is! String) return false;
    _code = code;
    _friends = (d['friends'] as num?)?.toInt() ?? _friends;
    _waiting = (d['waiting'] as num?)?.toInt() ?? 0;
    await _prefs?.setString(_kCode, code);
    await _prefs?.setInt(_kFriends, _friends);
    await _pay();
    notifyListeners();
    return true;
  }

  Future<void> _pay() async {
    for (final r in inviteRewards) {
      // Added before the first await, so two refreshes can't pay twice.
      if (_friends < r.friends || !_paid.add(r.friends)) continue;
      final svc = AchievementService.instance;
      if (r.items.isNotEmpty) {
        await svc.updateState(svc.state.copyWith(
            unlockedIds: {...svc.state.unlockedIds, ...r.items}));
      }
      if (r.briks > 0) await LootService.instance.addBriks(r.briks);
      await _prefs?.setStringList(_kPaid, [for (final n in _paid) '$n']);
      _pending.add(r);
    }
  }

  void dismiss(InviteReward r) => _pending.remove(r);

  /// Null when it worked, otherwise what to tell the person.
  Future<String?> useCode(String raw, List<LegoSet> sets) async {
    final code = raw.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
    if (code.length != 6) return 'A code has 6 letters and numbers.';
    if (_used != null) return 'You already used a friend\'s code.';
    if (!canUseCode(sets, DateTime.now())) {
      return 'Friend codes are for new collectors.';
    }
    final (status, d) = await _post('use', {'code': code});
    if (status != 200) {
      return switch (d['error']) {
        'unknown_code' => 'That code doesn\'t match anyone. Check it and try again.',
        'own_code' => 'That\'s your own code.',
        'already_friends' => 'That friend already used your code.',
        'already_used' => 'You already used a friend\'s code.',
        _ => 'Couldn\'t check the code. Try again in a moment.',
      };
    }
    _used = code;
    await _prefs?.setString(_kUsed, code);
    notifyListeners();
    unawaited(checkIn(sets));
    return null;
  }

  /// Tells the server once this phone has enough sets. Safe to call often.
  Future<void> checkIn(List<LegoSet> sets) async {
    if (_used == null || _confirmed || _confirming) return;
    if (sets.length < setsNeeded) return;
    _confirming = true;
    final (status, _) = await _post('confirm');
    _confirming = false;
    if (status != 200) return; // tried again on the next launch or added set
    _confirmed = true;
    await _prefs?.setBool(_kConfirmed, true);
  }

  Future<(int, Map<String, dynamic>)> _post(String action,
      [Map<String, String> extra = const {}]) async {
    try {
      final r = await client.post(Uri.parse('${K.workerUrl}invite/$action'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'user_id': DeviceIdentity.instance.id, ...extra}))
          .timeout(const Duration(seconds: 10));
      final d = jsonDecode(r.body);
      return (r.statusCode, d is Map<String, dynamic> ? d : <String, dynamic>{});
    } catch (_) {
      return (0, <String, dynamic>{});
    }
  }
}
