// lib/services/wishlist_service.dart
// Manages the wishlist: persistence (sqflite), price checks
// against the Worker's eBay endpoint, and alert detection. Notifications are
// handled separately (see notification_service.dart) so this works without that
// dependency — it computes which items have alerts; the UI/notifier consumes them.
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/wishlist_item.dart';
import '../models/lego_set.dart' show PricePoint;
import 'api.dart';
import 'currency_service.dart';

class WishlistService extends ChangeNotifier {
  WishlistService._();
  static final WishlistService instance = WishlistService._();

  /// Prices looked up on eBay per day. Every player shares one monthly
  /// allowance, and the wishlist itself has no limit.
  static const checksPerDay = 10;
  static const _kChecks = 'wishlist_checks';
  static const _kSynced = 'wishlist_synced';

  // A drop of this fraction since last check counts as a "price drop" alert.
  static const double dropThreshold = 0.10; // 10%

  Database? _db;
  final List<WishlistItem> _items = [];

  List<WishlistItem> get items => List.unmodifiable(_items);
  int  get count => _items.length;

  // ── Storage ────────────────────────────────────────────────────────────────

  Future<Database> _open() async {
    final path = join(await getDatabasesPath(), 'brikstax_wishlist.db');
    return openDatabase(path, version: 1, onCreate: (db, _) async {
      await db.execute('''
        CREATE TABLE wishlist (
          id   TEXT PRIMARY KEY,
          data TEXT NOT NULL,
          added INTEGER NOT NULL
        )
      ''');
    });
  }

  Future<Database> get _database async {
    _db ??= await _open();
    return _db!;
  }

  /// Targets set while the app only knew dollars.
  int get targetsInDollars => _items.where((w) =>
      w.targetPrice != null && w.targetIn == Currency.usd).length;

  /// They were typed in [c] all along: the numbers stay as they are.
  Future<void> readTargetsAs(Currency c) async {
    for (final w in _items.toList()) {
      if (w.targetPrice != null && w.targetIn == Currency.usd) {
        await update(w.withTargetIn(c));
      }
    }
  }

  Future<void> init() async {
    CurrencyService.instance
      ..removeListener(notifyListeners)
      ..addListener(notifyListeners);
    try {
      final db = await _database;
      final rows = await db.query('wishlist', orderBy: 'added DESC');
      _items.clear();
      for (final r in rows) {
        try {
          _items.add(WishlistItem.fromJson(
              jsonDecode(r['data'] as String) as Map<String, dynamic>));
        } catch (_) {}
      }
      notifyListeners();
    } catch (_) {}
    unawaited(sync());
  }

  Future<void> _persist(WishlistItem item) async {
    try {
      final db = await _database;
      await db.insert('wishlist', {
        'id': item.id,
        'data': jsonEncode(item.toJson()),
        'added': item.addedAt.millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (_) {}
  }

  // ── CRUD ─────────────────────────────────────────────────────────────────

  Future<void> add(WishlistItem item) async {
    if (_items.any((w) => w.num == item.num)) return; // already there
    _items.insert(0, item);
    await _persist(item);
    notifyListeners();
    unawaited(sync(always: true));
  }

  /// Puts back a backup's items. One already here for the same set is
  /// replaced.
  Future<int> restore(List<WishlistItem> saved) async {
    var n = 0;
    for (final w in saved) {
      if (w.num.isEmpty) continue;
      final i = _items.indexWhere((x) => x.num == w.num);
      final id = i >= 0 ? _items[i].id
          : _items.any((x) => x.id == w.id) ? w.num : w.id;
      final item = WishlistItem.fromJson({...w.toJson(), 'id': id});
      if (i >= 0) {
        _items[i] = item;
      } else {
        _items.add(item);
      }
      await _persist(item);
      n++;
    }
    _items.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    notifyListeners();
    unawaited(sync(always: true));
    return n;
  }

  Future<void> remove(String id) async {
    _items.removeWhere((w) => w.id == id);
    try {
      final db = await _database;
      await db.delete('wishlist', where: 'id = ?', whereArgs: [id]);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> update(WishlistItem item) async {
    final i = _items.indexWhere((w) => w.id == item.id);
    if (i < 0) return;
    _items[i] = item;
    await _persist(item);
    notifyListeners();
  }

  bool contains(String num) => _items.any((w) => w.num == num);

  // ── Price checking ─────────────────────────────────────────────────────────

  /// Fetch the latest market price for one item from the Worker (sealed).
  /// Updates currentPrice, lastChecked, and appends a price-history point.
  /// Throws an [ApiException] when the price can't be looked up.
  Future<PriceCheck> checkPrice(String id) async {
    final asked = _items.where((w) => w.id == id).firstOrNull;
    if (asked == null) return const PriceCheck();
    final data = await Api.instance.fetchEbay(asked.num, asked.name, sealed: true);
    final price = data?['avg'] as double?;
    final live = data?['source'] != 'cache';
    // Read again: it may have been edited or removed during the lookup.
    final item = _items.where((w) => w.id == id).firstOrNull;
    if (price == null || item == null) return PriceCheck(live: live);
    // The server shares prices for up to a week, so say how old this one is.
    final priced = DateTime.now()
        .subtract(Duration(hours: data?['age_hours'] as int? ?? 0));

    return PriceCheck(found: true, live: live,
        alert: await _applyPrice(item, price, priced));
  }

  Future<WishlistAlert?> _applyPrice(
      WishlistItem item, double price, DateTime priced) async {
    final prev = item.currentPrice;
    final history = List<PricePoint>.from(item.priceHistory)
      ..add(PricePoint(date: priced, avg: price));

    final updated = item.copyWith(
      currentPrice: price,
      lastChecked: priced,
      priceHistory: history,
    );
    await update(updated);

    // Determine alert
    WishlistAlert? alert;
    if (updated.notifyOnTarget && updated.atOrBelowTarget) {
      alert = WishlistAlert(updated, WishlistAlertKind.target);
    } else if (updated.notifyOnDrop && prev != null && prev > 0) {
      final dropFrac = (prev - price) / prev;
      if (dropFrac >= dropThreshold) {
        alert = WishlistAlert(updated, WishlistAlertKind.drop);
      }
    }
    return alert;
  }

  static String _plain(String num) => num.replaceAll(RegExp(r'-\d+$'), '');

  /// Picks up the prices the server looked up overnight, and tells it which
  /// sets are wanted (just the numbers). About twice a day unless [always].
  Future<({List<WishlistAlert> alerts, int found})> sync(
      {bool always = false}) async {
    final alerts = <WishlistAlert>[];
    var found = 0;
    if (_items.isEmpty) return (alerts: alerts, found: found);
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now().millisecondsSinceEpoch;
      final since = now - (prefs.getInt(_kSynced) ?? 0);
      if (!always && since >= 0 && since < 12 * 3600000) {
        return (alerts: alerts, found: found);
      }
      final nums = {for (final w in _items) _plain(w.num)}.toList();
      for (var i = 0; i < nums.length; i += 500) {
        final prices = await Api.instance.fetchWanted(
            nums.sublist(i, i + 500 > nums.length ? nums.length : i + 500));
        if (prices == null) return (alerts: alerts, found: found);
        for (final w in [..._items]) {
          final p = prices[_plain(w.num)];
          // checkPrice only knows the age in whole hours, so a price that
          // close is the one it already has.
          if (p == null || (w.lastChecked != null &&
              p.date.difference(w.lastChecked!).inMinutes < 60)) {
            continue;
          }
          final item = _items.where((x) => x.id == w.id).firstOrNull;
          if (item == null) continue;
          final alert = await _applyPrice(item, p.avg, p.date);
          found++;
          if (alert != null) alerts.add(alert);
        }
      }
      await prefs.setInt(_kSynced, now);
    } catch (_) {}
    return (alerts: alerts, found: found);
  }

  /// Checks the wishes with no price from the last week, the longest waiting
  /// first. [left] counts those that have to wait for tomorrow.
  Future<({List<WishlistAlert> alerts, int found, int failed, int left})>
      checkAll() async {
    // Prices the server already has cost no lookup.
    final shared = await sync(always: true);
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final day = '${now.year}-${now.month}-${now.day}';
    // Today's lookups, and when each set was last asked about (a set without
    // recent sales has no price to go by).
    final log = _checkLog(prefs.getString(_kChecks));
    var used = log['day'] == day ? log['used'] as int? ?? 0 : 0;
    final asked = Map<String, dynamic>.from(log['asked'] as Map? ?? {});

    DateTime? last(WishlistItem w) {
      final ms = asked[w.num] as int?;
      final a = ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
      final p = w.lastChecked;
      if (a == null || p == null) return a ?? p;
      return a.isAfter(p) ? a : p;
    }
    final due = [
      for (final w in _items)
        if (last(w) == null || now.difference(last(w)!).inDays >= 7) w,
    ]..sort((a, b) => (last(a) ?? DateTime(0)).compareTo(last(b) ?? DateTime(0)));

    final alerts = shared.alerts;
    var found = shared.found, failed = 0, left = due.length, wait = false;
    for (final w in due) {
      if (used >= checksPerDay) break;
      left--;
      // eBay's price service refuses calls that come too close together.
      if (wait) await Future.delayed(const Duration(milliseconds: 1200));
      try {
        final check = await checkPrice(w.id);
        wait = check.live;
        if (check.live) {
          used++;
          asked[w.num] = now.millisecondsSinceEpoch;
        }
        if (check.found) found++;
        if (check.alert != null) alerts.add(check.alert!);
      } on ApiException {
        used++;
        failed++;
        wait = true;
      }
    }
    asked.removeWhere((num, _) => !contains(num));
    await prefs.setString(_kChecks,
        jsonEncode({'day': day, 'used': used, 'asked': asked}));
    return (alerts: alerts, found: found, failed: failed, left: left);
  }

  static Map<String, dynamic> _checkLog(String? saved) {
    try {
      return jsonDecode(saved ?? '{}') as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  /// Items currently at/below target (for the dashboard "near target" hook).
  List<WishlistItem> get atTarget =>
      _items.where((w) => w.atOrBelowTarget).toList();

  /// Items within a few dollars / close to target (for "almost" prompts).
  List<WishlistItem> nearTarget({double withinPct = 0.10}) {
    return _items.where((w) {
      if (w.atOrBelowTarget) return true;
      final p = w.progressToTarget;
      return p != null && p >= (1 - withinPct);
    }).toList();
  }
}

class PriceCheck {
  /// A price came back.
  final bool found;
  /// Looked up on eBay just now, not shared from an earlier lookup.
  final bool live;
  final WishlistAlert? alert;
  const PriceCheck({this.found = false, this.live = false, this.alert});
}

enum WishlistAlertKind { target, drop }

class WishlistAlert {
  final WishlistItem item;
  final WishlistAlertKind kind;
  const WishlistAlert(this.item, this.kind);

  String get message => switch (kind) {
    WishlistAlertKind.target =>
      '🎯 ${item.name.isNotEmpty ? item.name : item.num} hit your target price!',
    WishlistAlertKind.drop =>
      '📉 ${item.name.isNotEmpty ? item.name : item.num} just dropped in price!',
  };
}
