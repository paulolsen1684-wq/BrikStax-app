// lib/providers/collection.dart
import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/lego_set.dart';
import '../modules/avatar/services/achievement_service.dart';
import '../modules/avatar/services/loot_service.dart';
import '../services/api.dart';
import '../services/first_steps_service.dart';
import '../services/invite_service.dart';
import '../services/review_service.dart';
import '../services/storage.dart';
import '../modules/avatar/services/dev_mode.dart';
import '../modules/avatar/services/secret_item_service.dart';
import '../services/widget_service.dart';
import '../services/verified.dart';
import '../services/currency_service.dart';
import '../services/wishlist_service.dart';
import '../utils/money.dart';

enum RefreshState { idle, running, done }

class CollectionProvider extends ChangeNotifier {
  final _storage = Storage.instance;
  final _api     = Api.instance;
  final _uuid    = const Uuid();

  // ── State ──────────────────────────────────────────────────────────────────
  List<LegoSet> _sets       = [];
  bool          _loading    = true;
  String?       _error;
  int           _quotaLeft  = 3;
  RefreshState  _ebayState  = RefreshState.idle;
  String        _ebayStatus = '';

  List<LegoSet>  get sets       => _sets;
  bool           get loading    => _loading;
  String?        get error      => _error;
  int            get quotaLeft  => _quotaLeft;
  RefreshState   get ebayState  => _ebayState;
  String         get ebayStatus => _ebayStatus;

  // ── Aggregates ─────────────────────────────────────────────────────────────
  int    get count          => _sets.length;
  int    get sealedCount    => _sets.where((s) => s.status == 'sealed').length;
  // Dollar totals count every copy (paid/retail/ebayAvg are per copy). The
  // set counts above are distinct sets on purpose.
  double get totalPaid      => _sets.fold(0, (a, s) => a + (s.paid ?? 0) * s.qty);
  double get totalEffective => _sets.fold(0, (a, s) => a + (s.effectivePaid ?? s.paid ?? 0) * s.qty);
  double get totalMarket    => _sets.fold(0, (a, s) => a + (s.ebayAvg ?? 0) * s.qty);
  double get totalInsider   => _sets.fold(0, (a, s) => a + (s.insiderPoints ?? 0) * s.qty);
  double? get portfolioRoi => gainOf(_sets)?.percent;
  List<LegoSet> get topGainers {
    final priced = _sets.where((s) => s.roi != null).toList();
    priced.sort((a, b) => (b.roi!).compareTo(a.roi!));
    return priced.take(5).toList();
  }
  /// Sets currently in their ~18-24 month post-retirement price-climb
  /// window, soonest-to-age-out-of-the-window first.
  List<LegoSet> get inRetirementWindow {
    final sets = _sets.where((s) => s.inRetirementWindow).toList();
    sets.sort((a, b) => (b.monthsSinceRetirement!).compareTo(a.monthsSinceRetirement!));
    return sets;
  }
  Map<String, int> get byTheme {
    final map = <String, int>{};
    for (final s in _sets) {
      final t = s.theme?.split(' > ').first ?? 'Unknown';
      map[t] = (map[t] ?? 0) + 1;
    }
    final entries = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(entries);
  }

  void _syncWidget() {
    WidgetService.instance.updateWidget(
      setCount: count,
      portfolioValue: totalMarket,
    );
    final s = _sets.isEmpty ? null : _sets[Random().nextInt(_sets.length)];
    String money(double? v) => v == null ? '—' : fmtMoney(v);
    WidgetService.instance.updateRandomSetWidget(
      setName: s == null ? 'No sets' : s.name.isEmpty ? 'Set ${s.num}' : s.name,
      setNum: s?.num ?? '',
      setYear: s?.year?.toString() ?? '',
      pieces: s?.pieces?.toString() ?? '—',
      retail: money(s?.retail),
      sealedValue: money(s?.ebaySealed),
    );
  }

  /// Runs after anything that can change what's been earned, and once at
  /// launch so rewards missed by older versions are caught up.
  void _checkRewards() {
    AchievementService.instance.check(this);
    LootService.instance.checkBundles(this);
    unawaited(InviteService.instance.checkIn(_sets));
    FirstStepsService.instance.check(_sets);
  }

  /// Every price on screen changes with the currency, the widget's too.
  void _onCurrency() {
    notifyListeners();
    if (!_loading) _syncWidget();
  }

  @override
  void dispose() {
    CurrencyService.instance.removeListener(_onCurrency);
    super.dispose();
  }

  /// Paid prices typed while the app only knew dollars.
  int get paidInDollars => _sets.where((s) =>
      s.paid != null && s.paidIn == Currency.usd).length;

  /// They were typed in [c] all along: the numbers stay as they are.
  Future<void> readPaidAs(Currency c) async {
    for (var i = 0; i < _sets.length; i++) {
      final s = _sets[i];
      if (s.paid == null || s.paidIn != Currency.usd) continue;
      final read = _sets[i] = s.withPaidIn(c);
      await _storage.save(read);
    }
    notifyListeners();
    _checkRewards();
  }

  // ── Init ───────────────────────────────────────────────────────────────────
  Future<void> init() async {
    CurrencyService.instance
      ..removeListener(_onCurrency)
      ..addListener(_onCurrency);
    _loading = true;
    notifyListeners();
    try {
      _sets      = await _storage.loadAll();
      _quotaLeft = await _storage.quotaRemaining();
    } catch (e) {
      _error = e.toString();
    }
    _loading = false;
    notifyListeners();
    if (_error == null) {
      _syncWidget();
      FirstStepsService.instance.start(_sets);
      unawaited(CurrencyService.instance.start(
          isNew: _sets.isEmpty && WishlistService.instance.items.isEmpty,
          country: PlatformDispatcher.instance.locale.countryCode));
    }
    _checkRewards();
  }

  // ── CRUD ───────────────────────────────────────────────────────────────────
  Future<LegoSet> addSet({
    required String  num,
    String           name            = '',
    String           status          = 'sealed',
    int              qty             = 1,
    double?          retail,
    double?          paid,
    Currency         retailIn        = Currency.usd,
    Currency         paidIn          = Currency.usd,
    String           notes           = '',
    int?             pieces,
    int?             year,
    String?          imageUrl,
    String?          theme,
    String?          subtheme,
    bool             retired         = false,
    DateTime?        exitDate,
    int?             minifigs,
    OpenExtras       openExtras      = const OpenExtras(),
    PurchaseSource   purchaseSource  = PurchaseSource.other,
    double?          insiderPointsOverride,
    // Null (the default) defers to manualEntryDefaultVerified -- true while
    // kScannerLive is false (every entry trusted), false once it's on
    // (manual entries need a human to vouch for them). Pass true explicitly
    // for a set that actually came off a real barcode scan (see
    // scanner.dart's AddSetScreen(fromScan: true) hop) so it's verified
    // regardless of how manual entries are being treated.
    bool?            verified,
    }) async {
      if (await DevMode.instance.handleMagicId(num)) {
        return LegoSet(id: 'devmode', num: num, name: 'dev', addedAt: DateTime.now());
      }
      final secretName = await SecretItemService.instance.handleCode(num);
      if (secretName != null) {
        // id: 'secret' is a marker add_set.dart checks for to show a
        // confirmation toast -- same early-return-before-touching-the-
        // collection pattern as the DevMode branch above.
        return LegoSet(id: 'secret', num: num, name: secretName, addedAt: DateTime.now());
      }
      final set = LegoSet(      id:                   _uuid.v4(),
      num:                  num.replaceAll(RegExp(r'-\d+$'), ''),
      name:                 name,
      status:               status,
      qty:                  qty,
      retail:               retail,
      paid:                 paid,
      retailIn:             retailIn,
      paidIn:               paidIn,
      notes:                notes,
      pieces:               pieces,
      year:                 year,
      imageUrl:             imageUrl,
      theme:                theme,
      subtheme:             subtheme,
      retired:              retired,
      exitDate:             exitDate,
      minifigs:             minifigs,
      openExtras:           openExtras,
      purchaseSource:       purchaseSource,
      insiderPointsOverride:insiderPointsOverride,
      verified:             verified ?? manualEntryDefaultVerified,
      addedAt:              DateTime.now(),
    );
    _sets.insert(0, set);
    await _storage.save(set);
    notifyListeners();
    _syncWidget();
    _checkRewards();
    unawaited(ReviewService.instance.maybeAsk(_sets, _storage));
    unawaited(fetchPrice(set.id));
    return set;
  }

  Future<void> update(LegoSet updated) async {
    final i = _sets.indexWhere((s) => s.id == updated.id);
    if (i < 0) return;
    _sets[i] = updated;
    await _storage.save(updated);
    notifyListeners();
    _syncWidget();
    _checkRewards();
  }

  /// Changes the set as it is now. An eBay refresh may have added prices
  /// since the screen last read it.
  Future<void> edit(String id, LegoSet Function(LegoSet) change) async {
    final i = _sets.indexWhere((s) => s.id == id);
    if (i >= 0) await update(change(_sets[i]));
  }

  Future<void> remove(String id) async {
    _sets.removeWhere((s) => s.id == id);
    await _storage.delete(id);
    notifyListeners();
    _syncWidget();
  }

  // ── Rebrickable lookup ─────────────────────────────────────────────────────
  Future<Map<String, dynamic>?> lookupSet(String num) =>
      _api.fetchSet(num);

  // ── Fill missing images and themes ────────────────────────────────────────────────────
  Future<int> fillImages({void Function(int done, int total)? onProgress}) async {
    final missing = _sets
        .where((s) => s.imageUrl == null || s.theme == null).toList();
    int ok = 0;
    for (int i = 0; i < missing.length; i++) {
      onProgress?.call(i, missing.length);
      final d = await _api.fetchSet(missing[i].num);
      if (d != null) {
        final idx = _sets.indexWhere((s) => s.id == missing[i].id);
        if (idx >= 0) {
          final s = _sets[idx];
          final filled = s.copyWith(
            imageUrl: s.imageUrl ?? d['set_img_url'] as String?,
            pieces:   s.pieces ?? d['num_parts'] as int?,
            year:     s.year   ?? d['year'] as int?,
            theme:    s.theme  ?? d['theme_name'] as String?,
          );
          if (filled.imageUrl != s.imageUrl || filled.theme != s.theme) {
            _sets[idx] = filled;
            await _storage.save(filled);
            ok++;
          }
        }
      }
      if (i < missing.length - 1) {
        await Future.delayed(const Duration(milliseconds: 300));
      }
    }
    onProgress?.call(missing.length, missing.length);
    notifyListeners();
    _checkRewards(); // this fills in missing themes
    return ok;
  }

  // ── Fill missing retail (retirement date + minifigs, same BrickSet call) ──
  Future<int> fillRetail({void Function(int done, int total)? onProgress}) async {
    final missing = _sets
        .where((s) => s.retail == null || (s.retired && s.exitDate == null)
            || s.minifigs == null)
        .toList();
    int ok = 0;
    for (int i = 0; i < missing.length; i++) {
      onProgress?.call(i, missing.length);
      final details = await _api.fetchSetDetails(missing[i].num);
      if (details != null &&
          (details.retail != null || details.exitDate != null || details.minifigs != null)) {
        final idx = _sets.indexWhere((s) => s.id == missing[i].id);
        if (idx >= 0) {
          // Only what's missing: the rest may have been typed in.
          final s = _sets[idx];
          final adds = (s.retail == null && details.retail != null) ||
              (s.exitDate == null && details.exitDate != null) ||
              (s.minifigs == null && details.minifigs != null);
          if (adds) {
            _sets[idx] = s.copyWith(
              retail: s.retail == null ? details.retail : null,
              exitDate: s.exitDate ?? details.exitDate,
              minifigs: s.minifigs ?? details.minifigs,
            );
            await _storage.save(_sets[idx]);
            ok++;
          }
        }
      }
      if (i < missing.length - 1) {
        await Future.delayed(const Duration(milliseconds: 500));
      }
    }
    onProgress?.call(missing.length, missing.length);
    notifyListeners();
    return ok;
  }

  // ── eBay refresh ───────────────────────────────────────────────────────────
  Future<void> refreshEbay({
    bool forceAll = false,
    void Function(String error)? onError,
  }) async {
    if (_ebayState == RefreshState.running) return;
    if (_quotaLeft <= 0) {
      onError?.call('Weekly eBay quota reached. Resets in 7 days.');
      return;
    }
    _ebayState  = RefreshState.running;
    _ebayStatus = '';
    notifyListeners();
    try {
      await _refreshEbay(forceAll: forceAll, onError: onError);
    } catch (_) {
      _ebayStatus = 'Couldn\'t update prices. Try again later.';
    }
    // Always ends, or the button would stay stuck until a restart.
    _ebayState = RefreshState.done;
    notifyListeners();
    _checkRewards();

    await Future.delayed(const Duration(seconds: 3));
    _ebayState = RefreshState.idle;
    notifyListeners();
    _syncWidget();
  }

  Future<void> _refreshEbay({
    required bool forceAll,
    void Function(String error)? onError,
  }) async {

    // Only fetch stale sets unless forced
    final targets = forceAll
        ? _sets.toList() // sets can be added or removed meanwhile
        : _sets.where((s) => s.ebayIsStale).toList();

    // Bypass the Worker's shared D1 cache only for dev-mode "Force refresh
    // all" -- see Api.fetchEbay's doc comment. A regular user's "Force
    // refresh all" still only ignores *local* staleness, exactly as
    // before; it doesn't start spending extra RapidAPI calls that used to
    // be free cache hits.
    final forceLive = forceAll && DevMode.instance.isOn;

    int ok = 0, fail403 = 0, failed = 0;

    for (int i = 0; i < targets.length; i++) {
      final s = targets[i];
      _ebayStatus = '${s.name.isEmpty ? s.num : s.name} (${i+1}/${targets.length})';
      notifyListeners();

      Map<String, dynamic>? sealedData;
      Map<String, dynamic>? openData;

      try {
        sealedData = await _api.fetchEbay(s.num, s.name, sealed: true, force: forceLive);
        // If data came from cache, no need for delay before open fetch
        final fromCache = sealedData?['source'] == 'cache';
        if (!fromCache) await Future.delayed(const Duration(milliseconds: 1200));
      } on ApiException catch (e) {
        failed++;
        if (e.code == 'not_subscribed') { fail403++; }
      }

      if (fail403 >= 2) {
        onError?.call(
          'eBay API: Not subscribed.\n\n'
          'Go to your Cloudflare Worker → Settings → Variables\n'
          'and confirm EBAY_KEY is set correctly.',
        );
        break;
      }

      try {
        openData = await _api.fetchEbay(s.num, s.name, sealed: false, force: forceLive);
      } on ApiException catch (_) {}

      if ((sealedData != null || openData != null) &&
          await _savePrices(s.id, sealedData, openData)) {
        ok++;
      }

      if (i < targets.length - 1) {
        await Future.delayed(const Duration(milliseconds: 2000));
      }
    }

    if (ok > 0) {
      await _storage.recordQuotaCall();
      _quotaLeft = await _storage.quotaRemaining();
      unawaited(ReviewService.instance.maybeAsk(_sets, _storage));
    }

    _ebayStatus = ok > 0 ? 'Updated $ok set${ok != 1 ? "s" : ""}'
        : failed > 0 ? 'Couldn\'t update prices. Try again later.'
        : 'Nothing to update';
  }

  /// Adds a price check to the set. False if it was removed meanwhile.
  Future<bool> _savePrices(String id, Map<String, dynamic>? sealedData,
      Map<String, dynamic>? openData) async {
      final now = DateTime.now();
      final idx = _sets.indexWhere((x) => x.id == id);
      if (idx < 0) return false;

      final newPhS = sealedData != null
          ? [
              ..._sets[idx].phSealed,
              PricePoint(
                date:   now,
                avg:    sealedData['avg'],
                median: sealedData['median'],
                min:    sealedData['min'],
                max:    sealedData['max'],
                count:  sealedData['count'] ?? 0,
              ),
            ]
          : _sets[idx].phSealed;

      final newPhO = openData != null
          ? [
              ..._sets[idx].phOpen,
              PricePoint(
                date:   now,
                avg:    openData['avg'],
                median: openData['median'],
                min:    openData['min'],
                max:    openData['max'],
                count:  openData['count'] ?? 0,
              ),
            ]
          : _sets[idx].phOpen;

      // Distinguish "checked, found a real price" from "checked, found
      // nothing" from "never checked" — see LegoSet.sealedZeroResults /
      // openZeroResults. A successful fetch with a real avg always clears
      // the zero-results flag; a successful fetch with count==0 sets it.
      final sealedFoundNow = sealedData != null && sealedData['avg'] != null;
      final openFoundNow   = openData   != null && openData['avg']   != null;

      _sets[idx] = _sets[idx].copyWith(
        ebaySealed:    sealedData?['avg'] ?? _sets[idx].ebaySealed,
        ebayOpen:      openData?['avg']   ?? _sets[idx].ebayOpen,
        ebayFetchedAt: now,
        phSealed: newPhS.length > 52 ? newPhS.sublist(newPhS.length - 52) : newPhS,
        phOpen:   newPhO.length > 52 ? newPhO.sublist(newPhO.length - 52) : newPhO,
        sealedZeroResults: sealedFoundNow
            ? false
            : (sealedData != null && (sealedData['count'] ?? 0) == 0)
                ? true
                : _sets[idx].sealedZeroResults,
        openZeroResults: openFoundNow
            ? false
            : (openData != null && (openData['count'] ?? 0) == 0)
                ? true
                : _sets[idx].openZeroResults,
      );
    await _storage.save(_sets[idx]);
    return true;
  }

  // ── Price of a set that was just added ────────────────────────────────────
  /// How many sets a day get their price on their own. eBay lookups are
  /// limited for everyone together; the weekly refresh does the rest.
  static const autoPricesPerDay = 10;
  static const _kAutoPrices = 'auto_prices';
  final _pricing = <String>{};

  bool isPricing(String id) => _pricing.contains(id);
  bool get pricing => _pricing.isNotEmpty;

  /// Looks up one set that has no price yet, without using up a weekly
  /// refresh. Quiet when it fails: Refresh eBay is still there.
  Future<void> fetchPrice(String id) async {
    final s = _sets.where((x) => x.id == id).firstOrNull;
    if (s == null || s.ebayFetchedAt != null || !_pricing.add(id)) return;
    notifyListeners();
    try {
      if (!await _takeAutoPrice()) return;
      // Its own condition first, so its value shows as soon as possible.
      final sealed = s.status == 'sealed';
      for (final cond in [sealed, !sealed]) {
        final d = await _api.fetchEbay(s.num, s.name, sealed: cond);
        if (d == null) break;
        if (!await _savePrices(id, cond ? d : null, cond ? null : d)) break;
        notifyListeners();
        if (cond == sealed && d['source'] != 'cache') {
          await Future.delayed(const Duration(milliseconds: 1200));
        }
      }
    } catch (_) {
      // No connection, or the monthly limit.
    } finally {
      _pricing.remove(id);
      notifyListeners();
      _syncWidget();
      _checkRewards();
    }
  }

  Future<bool> _takeAutoPrice() async {
    final now = DateTime.now();
    final today = '${now.year}-${now.month}-${now.day}';
    final saved = (await _storage.getPref(_kAutoPrices) ?? '').split(' ');
    final used = saved.first == today ? int.tryParse(saved.last) ?? 0 : 0;
    if (used >= autoPricesPerDay) return false;
    await _storage.setPref(_kAutoPrices, '$today ${used + 1}');
    return true;
  }

  // ── Import from Rebrickable ────────────────────────────────────────────────
  Future<int> importFromRebrickable(String token) async {
    final items = await _api.fetchUserCollection(token);
    int imported = 0;
    for (final item in items) {
      final num = (item['set_num'] as String? ?? '')
          .replaceAll(RegExp(r'-\d+$'), '');
      if (num.isEmpty) continue;
      if (_sets.any((s) => s.num == num)) continue;

      // Resolve theme_id -> full "Parent > Child" name the same way every
      // other set-lookup path does (Api.fetchSet, AddSetScreen, fillImages)
      // -- without this, every bulk-imported set permanently had
      // theme: null. fillImages' own theme backfill only runs for sets
      // missing an image, and these already have one from the collection
      // endpoint, so nothing else in the app ever fixed it after the fact:
      // zero theme-based achievements/bundles/hidden-themes and no theme
      // badge/dashboard grouping for anything imported this way. Real gap,
      // not cosmetic -- fixed 2026-08-15.
      final themeId = item['theme_id'] as int?;
      final themeName = themeId != null ? await _api.resolveTheme(themeId) : null;

      final set = LegoSet(
        id:       _uuid.v4(),
        num:      num,
        name:     item['name'] as String? ?? '',
        pieces:   item['num_parts'] as int?,
        year:     item['year'] as int?,
        imageUrl: item['set_img_url'] as String?,
        theme:    themeName,
        qty:      item['_qty'] as int? ?? 1,
        addedAt:  DateTime.now(),
      );
      _sets.insert(0, set);
      await _storage.save(set);
      imported++;
    }
    notifyListeners();
    _syncWidget();
    _checkRewards();
    return imported;
  }

  // ── Import / export JSON ───────────────────────────────────────────────────
  /// A set already here is replaced: the one with the same id, or else one
  /// with the same number and condition. It keeps its id here, or its old
  /// row would come back as a second copy on the next launch.
  Future<int> importJson(List<dynamic> data) async {
    int imported = 0;
    final done = <String>{};
    for (final item in data) {
      try {
        // Restore accepts arbitrary pasted JSON (Settings > Restore from
        // backup), not guaranteed to already be this app's own clean
        // exportJson() output -- normalize `num` the same way addSet/
        // importFromRebrickable do (strip a trailing "-1" variant suffix)
        // or a suffixed num silently fails the dedup check below and
        // duplicates an existing set instead of updating it.
        final map = Map<String, dynamic>.from(item as Map<String, dynamic>);
        final rawNum = map['num'] as String? ?? '';
        map['num'] = rawNum.replaceAll(RegExp(r'-\d+$'), '');
        if (map['num'] == '') continue;
        var s = LegoSet.fromJson(map);
        var idx = _sets.indexWhere(
            (x) => x.id == s.id && x.num == s.num && !done.contains(x.id));
        if (idx < 0) {
          idx = _sets.indexWhere((x) => x.num == s.num &&
              x.status == s.status && !done.contains(x.id));
        }
        final id = idx >= 0 ? _sets[idx].id
            : map['id'] == null || _sets.any((x) => x.id == s.id)
                ? _uuid.v4() : s.id;
        if (id != s.id) s = LegoSet.fromJson({...map, 'id': id});
        done.add(id);
        if (idx >= 0) {
          _sets[idx] = s;
        } else {
          _sets.insert(0, s);
        }
        await _storage.save(s);
        imported++;
      } catch (_) {}
    }
    notifyListeners();
    _syncWidget();
    _checkRewards();
    return imported;
  }

  List<Map<String, dynamic>> exportJson() =>
      _sets.map((s) => s.toJson()).toList();
}
