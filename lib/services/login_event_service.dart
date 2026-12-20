// lib/services/login_event_service.dart
//
// Log-in events: for a set run of dates, one small gift a day, and an
// exclusive item for collecting enough of the days. Events are scheduled on
// the Worker (GET /events, authored in quest-admin.html) and work on any app
// version, unlike What's New quests. Progress is kept on the device.
//
// The last fetched list is saved, so a running event survives being offline.
// "Today" is the player's own date.
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../modules/avatar/data/background_cosmetics.dart';
import '../modules/avatar/data/pixel_cosmetics.dart';
import '../modules/avatar/data/trophy_sets.dart';
import '../modules/avatar/services/achievement_service.dart';
import '../modules/avatar/services/loot_service.dart';
import 'constants.dart';

/// Whole days only, held in UTC so clock changes can't skew the counting.
DateTime _day(DateTime d) => DateTime.utc(d.year, d.month, d.day);
String _key(DateTime day) => day.toIso8601String().substring(0, 10);

class LoginEvent {
  final String id, title, prizeId;
  final DateTime start, end; // both inclusive
  final int daysNeeded, dailyBriks;
  const LoginEvent({required this.id, required this.title,
      required this.prizeId, required this.start, required this.end,
      required this.daysNeeded, required this.dailyBriks});

  int get length => end.difference(start).inDays + 1;
  String get prizeName => backgroundCosmeticsById[prizeId]?.name ??
      pixelCosmeticsById[prizeId]?.name ?? '';

  /// Null when the data is unusable, or the prize isn't in this build.
  static LoginEvent? tryParse(Object? json) {
    try {
      final j = json as Map<String, dynamic>;
      final prize = j['prizeId'] as String;
      final known = backgroundCosmeticsById.containsKey(prize) ||
          pixelCosmeticsById.containsKey(prize) && !trophyPieceHidden(prize);
      final e = LoginEvent(
        id: j['id'] as String, title: j['title'] as String, prizeId: prize,
        start: _day(DateTime.parse(j['startsAt'] as String)),
        end: _day(DateTime.parse(j['endsAt'] as String)),
        daysNeeded: j['daysNeeded'] as int, dailyBriks: j['dailyBriks'] as int,
      );
      return known && e.daysNeeded > 0 && e.daysNeeded <= e.length ? e : null;
    } catch (_) {
      return null;
    }
  }
}

/// What one day's gift contained.
class LoginGift {
  final int briks;
  final bool wonPrize;
  final bool prizeWasOwned;
  final int prizeBriks; // paid instead, when it was already owned
  const LoginGift(this.briks, {this.wonPrize = false,
      this.prizeWasOwned = false, this.prizeBriks = 0});
}

class LoginEventService extends ChangeNotifier {
  LoginEventService._();
  static final instance = LoginEventService._();

  static const _cacheKey  = 'login_events_cache';
  static const _claimsKey = 'login_events_claims'; // {event id: [dates]}
  static const _prizesKey = 'login_events_prizes'; // event ids paid out

  @visibleForTesting
  DateTime Function() clock = DateTime.now;

  List<LoginEvent> _events = [];
  Map<String, Set<String>> _claims = {};
  Set<String> _prizes = {};
  DateTime? _fetchedAt;

  DateTime get today => _day(clock());

  /// Reads saved state, then checks the server without holding up launch.
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final claims = jsonDecode(prefs.getString(_claimsKey) ?? '{}') as Map;
      _claims = {for (final e in claims.entries)
        e.key as String: {...(e.value as List).cast<String>()}};
    } catch (_) {}
    _prizes = {...?prefs.getStringList(_prizesKey)};
    _read(prefs.getString(_cacheKey));
    unawaited(refresh());
  }

  void _read(String? body) {
    if (body == null) return;
    try {
      final list = (jsonDecode(body) as Map)['events'] as List;
      _events = list.map(LoginEvent.tryParse).nonNulls.toList();
      notifyListeners();
    } catch (_) {}
  }

  /// At most once an hour; any failure keeps the saved list.
  Future<void> refresh() async {
    final now = DateTime.now();
    if (_fetchedAt != null && now.difference(_fetchedAt!).inMinutes < 60) return;
    _fetchedAt = now;
    try {
      final r = await http.get(Uri.parse('${K.workerUrl}events'))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return;
      _read(r.body);
      (await SharedPreferences.getInstance()).setString(_cacheKey, r.body);
    } catch (_) {
      _fetchedAt = null; // offline: try again next time
    }
  }

  /// The running event that ends soonest, or null.
  LoginEvent? get active {
    final running = _events.where((e) =>
        !today.isBefore(e.start) && !today.isAfter(e.end)).toList()
      ..sort((a, b) => a.end.compareTo(b.end));
    return running.firstOrNull;
  }

  int collected(LoginEvent e) => _claims[e.id]?.length ?? 0;
  bool claimedOn(LoginEvent e, DateTime day) =>
      _claims[e.id]?.contains(_key(day)) ?? false;
  bool giftReady(LoginEvent e) => !claimedOn(e, today);
  bool hasPrize(LoginEvent e) => _prizes.contains(e.id);

  /// Days left to play, today included.
  int daysLeft(LoginEvent e) => e.end.difference(today).inDays + 1;

  /// Days that can still be missed. Negative = the prize is out of reach.
  int slack(LoginEvent e) => daysLeft(e) - (giftReady(e) ? 0 : 1) -
      (e.daysNeeded - collected(e));

  Future<LoginGift?> claim(LoginEvent e) async {
    if (today.isBefore(e.start) || today.isAfter(e.end)) return null;
    // Recorded before the first await, so a double tap pays once.
    if (!(_claims[e.id] ??= {}).add(_key(today))) return null;
    final won = collected(e) >= e.daysNeeded && _prizes.add(e.id);
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_claimsKey, jsonEncode(
        {for (final c in _claims.entries) c.key: c.value.toList()}));
    if (e.dailyBriks > 0) await LootService.instance.addBriks(e.dailyBriks);
    if (!won) return LoginGift(e.dailyBriks);

    final svc = AchievementService.instance;
    final owned = svc.state.unlockedIds.contains(e.prizeId);
    final unlocked = {...svc.state.unlockedIds};
    final instead = LootService.instance.unlockOrDupePayout(e.prizeId, unlocked);
    if (owned) {
      await LootService.instance.addBriks(instead);
    } else {
      await svc.updateState(svc.state.copyWith(unlockedIds: unlocked));
    }
    await prefs.setStringList(_prizesKey, _prizes.toList());
    return LoginGift(e.dailyBriks, wonPrize: true, prizeWasOwned: owned,
        prizeBriks: owned ? instead : 0);
  }
}
