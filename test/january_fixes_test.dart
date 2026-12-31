// Bugs fixed for the January 11, 2027 update.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:brikstax/models/lego_set.dart';
import 'package:brikstax/models/minifig.dart';
import 'package:brikstax/models/wishlist_item.dart';
import 'package:brikstax/providers/collection.dart';
import 'package:brikstax/screens/set_lookup_screen.dart';
import 'package:brikstax/services/api.dart';
import 'package:brikstax/services/backup_service.dart';
import 'package:brikstax/services/minifig_service.dart';
import 'package:brikstax/services/part_check_service.dart';
import 'package:brikstax/services/theme_service.dart';
import 'package:brikstax/services/wishlist_service.dart';
import 'package:brikstax/utils/price_input.dart';
import 'package:brikstax/widgets/set_added_celebration.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:sqflite_common/src/factory.dart' show SqfliteDatabaseFactory;

class _Batch implements Batch {
  final _Db db;
  _Batch(this.db);
  final _todo = <(String, Map<String, Object?>)>[];
  @override
  void insert(String table, Map<String, Object?> v,
          {String? nullColumnHack, ConflictAlgorithm? conflictAlgorithm}) =>
      _todo.add((table, v));
  @override
  Future<List<Object?>> commit(
      {bool? exclusive, bool? noResult, bool? continueOnError}) async {
    for (final (t, v) in _todo) {
      await db.insert(t, v);
    }
    return const [];
  }
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Db implements Database {
  final tables = <String, Map<Object?, Map<String, Object?>>>{};
  @override
  Batch batch() => _Batch(this);
  @override
  Future<int> insert(String table, Map<String, Object?> v,
      {String? nullColumnHack, ConflictAlgorithm? conflictAlgorithm}) async {
    final key = table == 'part_check'
        ? '${v['set_num']}/${v['part_id']}' : v['id'] ?? v['key'];
    (tables[table] ??= {})[key] = v;
    return 1;
  }
  @override
  Future<int> delete(String table,
      {String? where, List<Object?>? whereArgs}) async => 0;
  @override
  Future<List<Map<String, Object?>>> query(String table, {bool? distinct,
      List<String>? columns, String? where, List<Object?>? whereArgs,
      String? groupBy, String? having, String? orderBy, int? limit,
      int? offset}) async {
    final rows = (tables[table] ?? {}).values;
    return [for (final r in rows)
      if (table != 'part_check' || whereArgs == null ||
          r['set_num'] == whereArgs.first) r];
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
FutureOr<http.Response> Function(http.Request) _answer =
    (_) => http.Response('', 500);
http.Response _json(Object o) => http.Response.bytes(
    utf8.encode(jsonEncode(o)), 200);

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    databaseFactoryOrNull = _Factory();
    http.runWithClient(() => Api.instance,
        () => MockClient((r) async => _answer(r)));
  });
  setUp(() async {
    _db.tables.clear();
    _answer = (_) => http.Response('', 500);
    await WishlistService.instance.init();
    await MinifigService.instance.init();
  });

  Future<CollectionProvider> collection(List<Map<String, dynamic>> sets) async {
    final col = CollectionProvider();
    await col.importJson(sets);
    await pumpEventQueue();
    return col;
  }

  group('backup', () {
    test('brings back everything, past the wishlist cap', () async {
      final col = await collection([{'id': 's', 'num': '75192'}]);
      final now = DateTime(2026);
      final wishes = [for (var i = 0; i < 7; i++) WishlistItem(id: 'w$i',
          num: '100$i', targetPrice: 49.99, addedAt: now)];
      await WishlistService.instance.restore(wishes);
      await MinifigService.instance.add(Minifig(id: 'fig-1', figNum: 'fig-1',
          name: 'Luke', qty: 2, addedAt: now));
      await PartCheckService.instance.setHave('75355-1', '3001__0', 4);
      final saved = jsonEncode(await buildBackup(col));

      _db.tables.clear();
      await WishlistService.instance.init();
      await MinifigService.instance.init();
      expect(WishlistService.instance.items, isEmpty);

      final fresh = CollectionProvider();
      final n = await restoreBackup(fresh, jsonDecode(saved));
      expect(n, (sets: 1, wishlist: 7, minifigs: 1, checks: 1));
      expect(fresh.sets.single.num, '75192');
      expect(WishlistService.instance.items.first.targetPrice, 49.99);
      expect(MinifigService.instance.items.single.qty, 2);
      expect(await PartCheckService.instance.load('75355'), {'3001__0': 4});

      // Twice doesn't double anything.
      await restoreBackup(fresh, jsonDecode(saved));
      expect(fresh.sets, hasLength(1));
      expect(WishlistService.instance.items, hasLength(7));
      expect(MinifigService.instance.items, hasLength(1));
    });

    test('still reads old backups and skips damaged entries', () async {
      final col = CollectionProvider();
      expect((await restoreBackup(col, {'sets': [{'num': '1'}], 'v': 'v2'})).sets, 1);
      expect((await restoreBackup(col, [{'num': '2'}])).sets, 1);
      final n = await restoreBackup(col,
          {'wishlist': [5, {'num': '3', 'qty': 'x'}, {}], 'parts': 'no'});
      expect(n, (sets: 0, wishlist: 1, minifigs: 0, checks: 0));
    });
  });

  test('a failed Rebrickable import is an error, not "0 sets"', () async {
    await expectLater(CollectionProvider().importFromRebrickable('bad'),
        throwsA(isA<ApiException>()));
  });

  test('parts lists include minifig parts', () async {
    final asked = <Uri>[];
    _answer = (r) {
      asked.add(r.url);
      return http.Response('', 404);
    };
    await Api.instance.fetchPartsChecklist('75355');
    expect(asked.first.queryParameters['inc_minifig_parts'], '1');
    expect(File('cloudflare-site/site.js').readAsStringSync(),
        contains('inc_minifig_parts=1'));
  });

  test('a missing theme is filled in, and the picture kept', () async {
    _answer = (r) => _json(r.url.path.contains('/themes/')
        ? {'id': 1, 'name': 'Castle', 'parent_id': null}
        : {'set_num': '1-1', 'name': 'A', 'theme_id': 1, 'set_img_url': 'new'});
    final col = await collection([{'num': '1', 'img': 'mine'}]);
    expect(await col.fillImages(), 1);
    expect(col.sets.single.theme, 'Castle');
    expect(col.sets.single.imageUrl, 'mine');
    expect(await col.fillImages(), 0);
  });

  test('a failed price refresh says so and can be repeated', () async {
    final col = await collection([{'num': '1'}]);
    final said = <String>[];
    col.addListener(() => said.add(col.ebayStatus));
    await col.refreshEbay(forceAll: true);
    expect(said, contains(contains('Couldn\'t update')));
    expect(col.ebayState, RefreshState.idle);
  });

  test('target prices keep their cents', () {
    expect(priceText(49.99), '49.99');
    expect(priceText(50), '50');
  });

  test('the Random Set widget gets a set at launch', () async {
    final sent = <Object?, Object?>{};
    const channel = MethodChannel('home_widget');
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(channel, (c) async {
      if (c.method == 'saveWidgetData') {
        sent[c.arguments['id']] = c.arguments['data'];
      }
      return true;
    });
    addTearDown(() => m.setMockMethodCallHandler(channel, null));
    await collection([
      {'num': '75192', 'name': 'Falcon', 'retail': 849.99, 'year': 2017}]);
    expect(sent['random_set_name'], 'Falcon');
    expect(sent['random_set_retail'], '\$850');
    expect(sent['random_set_sealed'], '—');
  });

  testWidgets('the "Added!" text is not underlined', (t) async {
    await t.pumpWidget(MaterialApp(home: Builder(builder: (c) => TextButton(
        onPressed: () => showSetAddedCelebration(c), child: const Text('go')))));
    await t.tap(find.text('go'));
    await t.pump();
    final style = t.widget<RichText>(find.descendant(
        of: find.text('Added!'), matching: find.byType(RichText))).text.style!;
    expect(style.decoration, isNot(TextDecoration.underline));
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('Set Lookup shows the number that is typed', (t) async {
    final slow = Completer<void>();
    _answer = (r) async {
      final num = RegExp(r'/sets/(\d+)-1/').firstMatch(r.url.path)?[1];
      if (num == null) return http.Response('', 500);
      if (num == '1111') await slow.future;
      return _json({'set_num': '$num-1', 'name': 'Set named $num'});
    };
    await t.pumpWidget(ChangeNotifierProvider(
        create: (_) => CollectionProvider(), child: MaterialApp(
            theme: ThemeService.instance.activeTheme,
            home: const SetLookupScreen())));
    Future<void> type(String s) async {
      await t.enterText(find.byType(TextField), s);
      await t.pump(const Duration(milliseconds: 700));
      await t.pump();
      await t.pump();
    }
    await type('1111');
    await type('2222');
    slow.complete();
    await t.pump();
    await t.pump();
    expect(find.text('Set named 2222'), findsOneWidget);
    expect(find.text('Set named 1111'), findsNothing);

    await type('22');
    expect(find.text('Set named 2222'), findsNothing);
    await type('2222');
    expect(find.text('Set named 2222'), findsOneWidget);
    expect(find.text('Checking retirement status…'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });
}
