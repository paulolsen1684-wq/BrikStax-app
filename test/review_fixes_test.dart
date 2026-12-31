// Bugs found by the full review of 2.5.2.
import 'dart:convert';
import 'dart:io';
import 'package:brikstax/models/lego_set.dart';
import 'package:brikstax/models/wishlist_item.dart';
import 'package:brikstax/modules/avatar/models/avatar_state.dart';
import 'package:brikstax/modules/avatar/services/achievement_service.dart';
import 'package:brikstax/modules/avatar/services/loot_service.dart';
import 'package:brikstax/modules/avatar/widgets/brick_den.dart';
import 'package:brikstax/providers/collection.dart';
import 'package:brikstax/services/affiliate_links.dart';
import 'package:brikstax/services/api.dart';
import 'package:brikstax/services/theme_service.dart';
import 'package:brikstax/services/wishlist_service.dart';
import 'package:brikstax/theme/app_themes.dart';
import 'package:brikstax/utils/barcode.dart';
import 'package:brikstax/utils/ebay_affiliate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:sqflite_common/src/factory.dart' show SqfliteDatabaseFactory;

class _Db implements Database {
  final tables = <String, Map<Object?, Map<String, Object?>>>{};
  var broken = false;
  @override
  Future<int> insert(String table, Map<String, Object?> v,
      {String? nullColumnHack, ConflictAlgorithm? conflictAlgorithm}) async {
    (tables[table] ??= {})[v['id'] ?? v['key'] ?? v['theme_id']] = v;
    return 1;
  }
  @override
  Future<List<Map<String, Object?>>> query(String table, {bool? distinct,
      List<String>? columns, String? where, List<Object?>? whereArgs,
      String? groupBy, String? having, String? orderBy, int? limit,
      int? offset}) async {
    if (broken) throw StateError('locked');
    final t = tables[table] ?? {};
    final id = RegExp(r'^id = (\d+)$').firstMatch(where ?? '')?[1];
    if (id != null) return [if (t[int.parse(id)] != null) t[int.parse(id)]!];
    if (whereArgs == null) return t.values.toList();
    return [if (t[whereArgs.first] != null) t[whereArgs.first]!];
  }
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Factory implements SqfliteDatabaseFactory {
  @override Future<String> getDatabasesPath() async => '/db';
  @override Future<Database> openDatabase(String path,
      {OpenDatabaseOptions? options}) async => _db;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

final _db = _Db();
http.Response Function(http.Request) _answer = (_) => http.Response('', 500);

LegoSet _set(String num, {double? paid, double? price, int qty = 1,
    double? retail, int? minifigs}) => LegoSet(id: num, num: num, name: num,
    status: 'sealed', qty: qty, paid: paid, retail: retail,
    minifigs: minifigs, ebaySealed: price, addedAt: DateTime(2026));

Future<CollectionProvider> _collection(List<LegoSet> sets) async {
  final col = CollectionProvider();
  await col.importJson([for (final s in sets) s.toJson()]);
  await pumpEventQueue();
  return col;
}

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    databaseFactoryOrNull = _Factory();
    http.runWithClient(() => Api.instance,
        () => MockClient((r) async => _answer(r)));
  });
  setUp(() {
    _db.tables.clear();
    _db.broken = false;
  });

  test('gain only compares sets with both prices', () {
    expect(gainOf([_set('1', paid: 100)]), isNull);
    expect(gainOf([_set('1', price: 100)]), isNull);
    final g = gainOf([
      _set('1', paid: 100, price: 150, qty: 2),
      _set('2', paid: 500), _set('3', price: 5000),
    ])!;
    expect(g.amount, 100);
    expect(g.percent, 50);
  });

  test('a set without a paid price does not earn the return rewards', () async {
    await AchievementService.instance.updateState(AvatarState.defaults);
    await _collection([_set('1', paid: 100, price: 100), _set('2', price: 900)]);
    expect(AchievementService.instance.state.earnedIds,
        isNot(contains('legendary_roi')));
  });

  test('an edit keeps prices that came in meanwhile', () async {
    final col = await _collection([_set('1')]);
    final id = col.sets.single.id;
    await col.update(col.sets.single.copyWith(ebaySealed: 80));
    await col.edit(id, (s) => s.copyWith(paid: 50));
    expect(col.sets.single.ebaySealed, 80);
    expect(col.sets.single.paid, 50);
  });

  test('filling retail keeps a typed price', () async {
    _answer = (_) => http.Response(jsonEncode({'status': 'success', 'sets': [
          {'minifigs': 4, 'LEGOCom': {'US': {'retailPrice': 100}}}]}), 200);
    final col = await _collection([_set('1', retail: 80), _set('2')]);
    expect(await col.fillRetail(), 2);
    LegoSet of(String n) => col.sets.firstWhere((s) => s.num == n);
    expect(of('1').retail, 80);
    expect(of('1').minifigs, 4);
    expect(of('2').retail, 100);
  });

  group('a failed read', () {
    test('does not wipe the avatar', () async {
      final saved = {'id': 1, 'data': jsonEncode(AvatarState.defaults.copyWith(
          unlockedIds: {...AvatarState.starterIds, 'bg_skyline'},
          earnedIds: {'first_set'}).toJson())};
      _db.tables['avatar_state'] = {1: saved};
      final svc = AchievementService.instance;
      _db.broken = true;
      await svc.updateState(AvatarState.defaults);
      await svc.init();
      await _collection([_set('1')]);
      expect(svc.state.earnedIds, isEmpty, reason: 'nothing given out');
      expect(_db.tables['avatar_state']![1], saved);

      _db.broken = false;
      await svc.init();
      expect(svc.state.unlockedIds, contains('bg_skyline'));
      expect(svc.state.earnedIds, contains('first_set'));
    });

    test('does not empty the wallet', () async {
      _db.tables['wallet'] = {1: {'id': 1, 'briks': 700}};
      _db.broken = true;
      await LootService.instance.init();
      await LootService.instance.addBriks(5);
      expect(_db.tables['wallet']![1]!['briks'], 700);
      _db.broken = false;
      await LootService.instance.init();
      await LootService.instance.addBriks(5);
      expect(_db.tables['wallet']![1]!['briks'], 705);
    });

    test('a damaged avatar is kept aside', () async {
      _db.tables['avatar_state'] = {1: {'id': 1, 'data': '{oops'}};
      await AchievementService.instance.init();
      expect(_db.tables['avatar_state']![2]!['data'], '{oops');
    });
  });

  group('checking wishlist prices', () {
    final svc = WishlistService.instance;
    setUp(() async {
      await svc.init();
      await svc.add(WishlistItem(id: 'a', num: '75192', name: 'Falcon',
          addedAt: DateTime(2026)));
      await pumpEventQueue(); // the sync at start-up
    });
    test('asks for a price and keeps edits made meanwhile', () async {
      _answer = (r) {
        if (r.url.path.endsWith('wanted')) return http.Response('', 404);
        expect(r.method, 'POST');
        svc.update(svc.items.single.copyWith(targetPrice: 49.99));
        return http.Response(jsonEncode(
            {'avg': 60, 'count': 3, 'source': 'cache', 'age_hours': 48}), 200);
      };
      final r = await svc.checkAll();
      expect((r.found, r.failed), (1, 0));
      final w = svc.items.single;
      expect(w.currentPrice, 60);
      expect(w.targetPrice, 49.99);
      expect(DateTime.now().difference(w.lastChecked!).inHours, 48);
    });
    test('has no limit, and looks up 10 a day', () async {
      SharedPreferences.setMockInitialValues({});
      for (var i = 0; i < 12; i++) {
        await svc.add(WishlistItem(id: 'n$i', num: '${1000 + i}', name: '',
            addedAt: DateTime(2026)));
      }
      expect(svc.count, 13);
      var calls = 0;
      _answer = (r) {
        if (r.url.path.endsWith('wanted')) return http.Response('', 404);
        calls++;
        return http.Response(jsonEncode({'avg': null, 'source': 'live'}), 200);
      };
      final before = svc.items.where((w) => w.lastChecked == null).length;
      final r = await svc.checkAll();
      expect((calls, r.left), (10, before - 10));
      await svc.checkAll();
      expect(calls, 10);
      for (var i = 0; i < 12; i++) {
        await svc.remove('n$i');
      }
    }, timeout: const Timeout(Duration(seconds: 40)));
    test('picks up overnight prices, sending only set numbers', () async {
      SharedPreferences.setMockInitialValues({});
      await svc.update(svc.items.single.copyWith(lastChecked: DateTime(2026)));
      final priced = DateTime.now().subtract(const Duration(hours: 5));
      final asked = <String>[];
      _answer = (r) {
        asked.add(r.body);
        return http.Response(jsonEncode({'prices': {'75192': {'avg': 612.5,
            'fetched_at': priced.millisecondsSinceEpoch}}}), 200);
      };
      final points = svc.items.single.priceHistory.length;
      expect((await svc.sync()).found, 1);
      expect(svc.items.single.currentPrice, 612.5);
      expect(asked, ['{"sets":["75192"]}']);
      // Not again so soon, and never the same price twice.
      await svc.sync();
      expect(asked.length, 1);
      expect((await svc.sync(always: true)).found, 0);
      expect(svc.items.single.priceHistory.length, points + 1);
    });
    test('says when it failed', () async {
      SharedPreferences.setMockInitialValues({});
      await svc.update(svc.items.single.copyWith(
          lastChecked: DateTime(2026)));
      _answer = (_) => http.Response('', 500);
      final r = await svc.checkAll();
      expect((r.found, r.failed), (0, 1));
    });
  });

  test('US barcodes are the same on every phone', () {
    expect(printedBarcode('0673419355681'), '673419355681');
    expect(printedBarcode('5702017153186'), '5702017153186');
    expect(printedBarcode('673419355681'), '673419355681');
  });

  test('eBay links carry every required part', () {
    for (final link in [ebaySearchUrl('75192', 'Falcon'),
        ebayAffiliateSoldSearchUrl(setNum: '75192')]) {
      expect(Uri.parse(link).queryParameters, allOf(
          containsPair('mkrid', '711-53200-19255-0'), contains('campid'),
          contains('mkevt'), contains('mkcid'), contains('toolid')));
    }
  });

  test('Android can show the reminder and opens links once', () {
    final m = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(m, contains('.ScheduledNotificationReceiver"'));
    expect(m, contains('.ScheduledNotificationBootReceiver"'));
    expect(m, matches(RegExp(
        r'flutter_deeplinking_enabled"\s+android:value="false"')));
  });

  testWidgets('messages are readable on every theme', (t) async {
    for (final id in BrikTheme.values) {
      await ThemeService.instance.setTheme(id);
      final bar = ThemeService.instance.activeTheme.snackBarTheme;
      final a = bar.contentTextStyle!.color!.computeLuminance();
      final b = bar.backgroundColor!.computeLuminance();
      final hi = a > b ? a : b, lo = a > b ? b : a;
      expect((hi + .05) / (lo + .05), greaterThan(4.5), reason: '$id');
    }
  });

  testWidgets('the Den survives folding and unfolding', (t) async {
    addTearDown(t.view.reset);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(750, 832);
    await t.pumpWidget(ChangeNotifierProvider(
        create: (_) => CollectionProvider(), child: MaterialApp(
            theme: ThemeService.instance.activeTheme,
            home: const BrickDenScreen())));
    for (final size in const [Size(400, 850), Size(750, 832), Size(400, 850)]) {
      t.view.physicalSize = size;
      await t.pump();
      expect(t.takeException(), isNull, reason: '$size');
      await t.pump(const Duration(seconds: 2));
    }
    await t.pumpWidget(const SizedBox());
  });
}
