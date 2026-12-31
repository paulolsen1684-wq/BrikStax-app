// The new player's checklist, and the price a set gets when it is added.
import 'dart:convert';
import 'package:brikstax/models/lego_set.dart';
import 'package:brikstax/modules/avatar/data/item_source.dart';
import 'package:brikstax/modules/avatar/data/pixel_cosmetics.dart';
import 'package:brikstax/modules/avatar/models/avatar_state.dart';
import 'package:brikstax/modules/avatar/services/achievement_service.dart';
import 'package:brikstax/modules/avatar/services/loot_service.dart';
import 'package:brikstax/modules/avatar/widgets/base_avatar_figure.dart';
import 'package:brikstax/providers/collection.dart';
import 'package:brikstax/screens/market_dashboard.dart';
import 'package:brikstax/screens/pick_look_screen.dart';
import 'package:brikstax/services/api.dart';
import 'package:brikstax/services/first_steps_service.dart';
import 'package:brikstax/services/theme_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:sqflite_common/src/factory.dart' show SqfliteDatabaseFactory;

class _Db implements Database {
  final tables = <String, Map<Object?, Map<String, Object?>>>{};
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
    final t = tables[table] ?? {};
    if (whereArgs == null) return t.values.toList();
    return [if (t[whereArgs.first] != null) t[whereArgs.first]!];
  }
  @override
  Future<int> delete(String table,
      {String? where, List<Object?>? whereArgs}) async {
    tables[table]?.remove(whereArgs!.first);
    return 1;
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
final _asked = <String>[]; // eBay lookups, by condition
var _status = 200;
Map<String, Object?> _price(String cond) =>
    {'source': 'cache', 'avg': cond == 'sealed' ? 200 : 90, 'count': 5};

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  final svc = FirstStepsService.instance;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    databaseFactoryOrNull = _Factory();
    http.runWithClient(() => Api.instance, () => MockClient((r) async {
      if (!r.url.path.endsWith('ebay')) return http.Response('', 500);
      final cond = (jsonDecode(r.body) as Map)['condition'] as String;
      _asked.add(cond);
      return http.Response(jsonEncode(_price(cond)), _status);
    }));
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    _db.tables.clear();
    _asked.clear();
    _status = 200;
    await LootService.instance.init();
    await svc.init();
    await AchievementService.instance.updateState(AvatarState.defaults);
  });

  Future<CollectionProvider> launch() async {
    final c = CollectionProvider();
    await c.init();
    await pumpEventQueue();
    return c;
  }

  group('automatic price', () {
    test('a new set gets its price without using a refresh', () async {
      final c = await launch();
      final left = c.quotaLeft;
      await c.addSet(num: '75355', status: 'open');
      expect(c.pricing, isTrue);
      await pumpEventQueue();
      expect(c.pricing, isFalse);
      expect(_asked, ['open', 'sealed']);
      expect(c.sets.single.ebayAvg, 90);
      expect(c.sets.single.ebaySealed, 200);
      expect(c.quotaLeft, left);
      expect((await launch()).sets.single.ebayAvg, 90, reason: 'saved');
    });

    test('a failed check leaves no price and can be tried again', () async {
      final c = await launch();
      _status = 429;
      final s = await c.addSet(num: '75355');
      await pumpEventQueue();
      expect(_asked, ['sealed'], reason: 'does not keep asking');
      expect(c.sets.single.ebayFetchedAt, isNull);
      expect(svc.isDone(FirstStep.seeWorth), isFalse);
      _status = 200;
      await c.fetchPrice(s.id);
      expect(c.sets.single.ebayAvg, 200);
      expect(svc.isDone(FirstStep.seeWorth), isTrue);
    });

    test('stops after ten sets in a day', () async {
      final c = await launch();
      for (var i = 0; i < 12; i++) {
        await c.addSet(num: '${1000 + i}');
        await pumpEventQueue();
      }
      expect(c.sets.where((s) => s.ebayAvg != null).length,
          CollectionProvider.autoPricesPerDay);
      expect(c.pricing, isFalse);
    });

    test('a set removed during the check does not come back', () async {
      final c = await launch();
      final s = await c.addSet(num: '75355');
      await c.remove(s.id);
      await pumpEventQueue();
      expect(c.sets, isEmpty);
      expect((await launch()).sets, isEmpty);
    });
  });

  group('first steps', () {
    test('only for people with no sets yet', () async {
      await _db.insert('sets', {'id': 'a', 'data': jsonEncode(LegoSet(
          id: 'a', num: '1', name: 'Old', addedAt: DateTime(2026)).toJson())});
      final briks = LootService.instance.briks;
      await launch();
      expect(svc.visible, isFalse);
      await svc.init();
      _db.tables.clear();
      await launch();
      expect(svc.visible, isFalse, reason: 'decided once');
      expect(LootService.instance.briks, briks);
    });

    test('each step pays once, also after a restart', () async {
      final start = LootService.instance.briks;
      var c = await launch();
      expect(svc.next, FirstStep.addSet);
      await c.addSet(num: '75355');
      await pumpEventQueue();
      expect(svc.doneCount, 2);
      expect(svc.next, FirstStep.pickLook);
      svc.finish(FirstStep.pickLook);
      svc.finish(FirstStep.pickLook);
      await pumpEventQueue();
      expect(LootService.instance.briks, start + 30);
      await svc.init();
      c = await launch();
      await c.remove(c.sets.single.id);
      await c.addSet(num: '10283');
      await pumpEventQueue();
      expect(svc.doneCount, 3);
      expect(LootService.instance.briks, start + 30);
    });

    testWidgets('the card ticks off steps and can be hidden', (t) async {
      final c = CollectionProvider();
      await t.runAsync(() async { await c.init(); await pumpEventQueue(); });
      await t.pumpWidget(ChangeNotifierProvider.value(value: c,
          child: MaterialApp(theme: ThemeService.instance.activeTheme,
              home: Scaffold(body: ListenableBuilder(listenable: svc,
                  builder: (_, __) => !svc.visible ? const SizedBox()
                      : SingleChildScrollView(
                          child: FirstStepsCard(col: c)))))));
      expect(find.textContaining('0 of 4'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Add your first set'),
          findsOneWidget);
      for (final s in FirstStep.values.take(3)) { svc.finish(s); }
      await t.pump();
      expect(find.widgetWithText(FilledButton, 'Claim today\'s reward'),
          findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(3));
      svc.finish(FirstStep.claimReward);
      await t.pump();
      expect(find.text('Hide'), findsNothing);
      await t.tap(find.widgetWithText(FilledButton, 'Done'));
      await t.pump();
      expect(find.byType(FirstStepsCard), findsNothing);
    });
  });

  group('pick your look', () {
    Set<String> owned() => AchievementService.instance.state.unlockedIds;

    test('enough free pieces, all with new art and none promised', () async {
      expect(freeCommons(PixelSlot.hat), hasLength(5));
      expect(freeCommons(PixelSlot.torso), hasLength(4));
      expect(freeCommons(PixelSlot.legs), hasLength(10));
      for (var i = 0; i < 50; i++) {
        SharedPreferences.setMockInitialValues({});
        await svc.init();
        final deal = svc.deal();
        expect(deal, hasLength(4));
        for (final o in deal) {
          expect(BaseAvatarFigure.of(headId: 'px_head_01', hatId: o.hat,
              torsoId: o.torso, legsId: o.legs), isNotNull);
        }
        expect({for (final o in deal) ...[o.hat, o.torso, o.legs]},
            hasLength(12), reason: 'no repeats');
      }
    });

    test('the same four after a restart, and two are kept once', () async {
      await launch();
      final briks = LootService.instance.briks;
      final deal = svc.deal();
      await svc.init();
      expect(svc.deal(), deal);
      await svc.keep([deal[0]]);
      expect(owned(), hasLength(4), reason: 'needs two');
      await Future.wait([svc.keep([deal[0], deal[1]]),
          svc.keep([deal[2], deal[3]])]);
      await svc.keep([deal[2], deal[3]]);
      await pumpEventQueue();
      expect(owned(), containsAll([deal[0].hat, deal[1].legs]));
      expect(owned(), hasLength(10));
      expect(LootService.instance.briks, briks + 10);
      await svc.init();
      expect(sourceOfOwned(deal[0].hat), 'From your first outfits');
    });

    for (final size in const [Size(360, 640), Size(411, 914), Size(840, 933)]) {
      testWidgets('pick, keep and wear at $size', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.runAsync(() async { await launch(); });
        await t.pumpWidget(MaterialApp(
            theme: ThemeService.instance.activeTheme,
            home: Builder(builder: (c) => TextButton(
                onPressed: () => Navigator.push(c, MaterialPageRoute(
                    builder: (_) => const PickLookScreen())),
                child: const Text('go')))));
        await t.tap(find.text('go'));
        await t.pumpAndSettle();
        final figures = find.byType(BaseAvatarFigure);
        expect(figures, findsNWidgets(4));
        expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed,
            isNull);
        final deal = svc.deal();
        // 0, 1, then 2: the first choice makes room.
        for (final i in [0, 1, 2]) {
          await t.ensureVisible(figures.at(i));
          await t.tap(figures.at(i));
          await t.pump();
        }
        await t.tap(find.text('Keep these two'));
        await t.runAsync(pumpEventQueue);
        await t.pumpAndSettle();
        await t.ensureVisible(find.text('Outfit 2'));
        await t.tap(find.text('Outfit 2'));
        await t.pumpAndSettle();
        await t.tap(find.text('Wear it'));
        await t.runAsync(pumpEventQueue);
        await t.pumpAndSettle();
        expect(find.text('go'), findsOneWidget);
        final s = AchievementService.instance.state;
        expect((hat: s.hatId, torso: s.torsoId, legs: s.legsId),
            (hat: deal[2].hat, torso: deal[2].torso, legs: deal[2].legs));
        expect(owned(), isNot(contains(deal[0].hat)));
      });
    }
  });
}
