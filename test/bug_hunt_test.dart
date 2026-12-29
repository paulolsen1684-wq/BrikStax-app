// Bugs found while testing 2.5.2.
import 'dart:convert';
import 'package:brikstax/models/lego_set.dart';
import 'package:brikstax/providers/collection.dart';
import 'package:brikstax/screens/add_set.dart';
import 'package:brikstax/screens/deal_history_screen.dart';
import 'package:brikstax/screens/settings.dart';
import 'package:brikstax/services/api.dart';
import 'package:brikstax/services/deals_service.dart';
import 'package:brikstax/services/theme_service.dart';
import 'package:brikstax/utils/price_input.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:sqflite_common/src/factory.dart' show SqfliteDatabaseFactory;

/// Just enough of a database to save, load and delete sets.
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
  final _Db db;
  _Factory(this.db);
  @override Future<String> getDatabasesPath() async => '/db';
  @override Future<Database> openDatabase(String path,
      {OpenDatabaseOptions? options}) async => db;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

final _db = _Db();

LegoSet _set(String id, String num, {String status = 'sealed'}) => LegoSet(
    id: id, num: num, name: 'Set $num', status: status, addedAt: DateTime(2026));

Widget _app(CollectionProvider col, Widget home) =>
    ChangeNotifierProvider.value(value: col, child: MaterialApp(
        theme: ThemeService.instance.activeTheme, home: home));

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    databaseFactoryOrNull = _Factory(_db);
    // Api keeps the client it is made with.
    http.runWithClient(() => Api.instance, catalog);
  });
  setUp(() => _db.tables.clear());

  Future<CollectionProvider> restart() async {
    final c = CollectionProvider();
    await c.init();
    return c;
  }

  group('restoring a backup', () {
    test('does not bring a set back twice after a restart', () async {
      var c = await restart();
      await c.importJson([_set('here', '10283').toJson()]);
      await c.importJson([_set('from-backup', '10283').toJson()]);
      expect(c.count, 1);
      c = await restart();
      expect(c.count, 1);
    });

    test('keeps a sealed and an open copy of the same set', () async {
      final c = await restart();
      await c.importJson([_set('a', '10283').toJson(),
          _set('b', '10283', status: 'open').toJson()]);
      expect(c.count, 2);
    });
  });

  test('a second eBay refresh does not start while one is running', () async {
    final c = await restart();
    await c.importJson([_set('a', '10283').toJson()]);
    var starts = 0;
    c.addListener(() {
      if (c.ebayState == RefreshState.running && c.ebayStatus.isEmpty) starts++;
    });
    final first = c.refreshEbay();
    await c.refreshEbay();
    expect(starts, 1);
    await first;
  });

  group('deals', () {
    test('last through the day they expire on', () {
      final d = DateTime.now();
      final today = '${d.year}-${'${d.month}'.padLeft(2, '0')}-'
          '${'${d.day}'.padLeft(2, '0')}';
      expect(Deal.fromJson({'expires': today}).isExpired, isFalse);
      expect(Deal.fromJson({'expires': '2026-01-01'}).isExpired, isTrue);
    });

    test('have a clean link', () => expect(
        Deal.fromJson({'url': 'https://x.com/?a=1&amp;tag=b'}).url,
        'https://x.com/?a=1&tag=b'));

    testWidgets('show a readable end date', (tester) async {
      await tester.pumpWidget(MaterialApp(
          theme: ThemeService.instance.activeTheme,
          home: Scaffold(body: MarketDealTile(deal: Deal.fromJson({
            'title': 'A deal', 'url': 'https://x.com', 'expires': '2027-01-23',
          })))));
      expect(find.text('Expires Jan 23'), findsOneWidget);
    });

    testWidgets('say so when they cannot be loaded', (tester) async {
      await http.runWithClient(() async {
        await tester.pumpWidget(MaterialApp(
            theme: ThemeService.instance.activeTheme,
            home: const DealHistoryScreen()));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Couldn\'t load deals'), findsOneWidget);
      }, () => MockClient((_) async => throw http.ClientException('offline')));
    });

    testWidgets('reload on every visit to the tab', (tester) async {
      var loads = 0;
      await http.runWithClient(() async {
        for (final open in [true, false, true]) {
          await tester.pumpWidget(MaterialApp(
              theme: ThemeService.instance.activeTheme,
              home: TickerMode(enabled: open, child: const DealHistoryScreen())));
          await tester.pump(const Duration(seconds: 1));
        }
        expect(loads, 2);
      }, () => MockClient((_) async {
        loads++;
        return http.Response('{"deals":[]}', 200);
      }));
    });
  });

  testWidgets('filling images carries on after leaving Settings',
      (tester) async {
    late CollectionProvider c;
    c = await restart();
    await c.importJson([for (final n in ['1001', '1002', '1003'])
      _set(n, n).toJson()]);
    await tester.pumpWidget(_app(c, const SettingsScreen()));
    await tester.scrollUntilVisible(find.text('Fill images'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Fill images'));
    await tester.pump();
    await tester.tap(find.text('Fill images'));
    await tester.pumpWidget(_app(c, const SizedBox()));
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
  });

  test('typed prices are read the way they were meant', () {
    expect(parsePrice('1,250.00'), 1250);
    expect(parsePrice(r'$12.50'), 12.5);
    expect(parsePrice('12,50'), 12.5);
    expect(parsePrice('1,250'), 1250);
    expect(parsePrice('-5'), isNull);
    expect(parsePrice(''), isNull);
  });

  test('a price can be removed again', () {
    final s = _set('a', '1').copyWith(paid: 10, retail: 20);
    expect(s.copyWith(clearPaid: true).paid, isNull);
    expect(s.copyWith(clearPaid: true).retail, 20);
  });

  group('adding a set', () {
    Future<void> type(WidgetTester t, int field, String s) async {
      await t.enterText(find.byType(TextFormField).at(field), s);
      await t.pump();
    }
    String text(WidgetTester t, int field) => t.widget<TextFormField>(
        find.byType(TextFormField).at(field)).controller!.text;

    testWidgets('looks up the number you end on, and forgets the old one',
        (tester) async {
      final c = await restart();
      await tester.pumpWidget(_app(c, const AddSetScreen()));
      await type(tester, 0, '1028'); // slow answer
      await tester.pump(const Duration(milliseconds: 700));
      await type(tester, 0, '10283');
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(seconds: 6));
      await tester.pump();
      expect(text(tester, 1), 'Discovery');

      await type(tester, 0, '99999'); // not a set
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Found on Rebrickable'), findsNothing);
      expect(text(tester, 1), '');
    });

    testWidgets('keeps the price you typed', (tester) async {
      final c = await restart();
      await tester.pumpWidget(_app(c, const AddSetScreen()));
      await type(tester, 0, '10283');
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(seconds: 1));
      expect(text(tester, 1), 'Discovery');
      await type(tester, 2, '150');
      // Putting the cursor back in the number field changes nothing.
      tester.widget<TextFormField>(find.byType(TextFormField).at(0))
          .controller!.selection = const TextSelection.collapsed(offset: 1);
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(seconds: 1));
      expect(text(tester, 2), '150');
    });
  });
}

/// Rebrickable, as the add screen sees it.
http.Client catalog() => MockClient((req) async {
      final p = req.url.path;
      if (p.contains('/sets/1028-1/')) {
        await Future.delayed(const Duration(seconds: 3));
        return http.Response(jsonEncode({'set_num': '1028-1', 'name': 'Old'}), 200);
      }
      if (p.contains('/sets/10283-1/')) {
        return http.Response(
            jsonEncode({'set_num': '10283-1', 'name': 'Discovery'}), 200);
      }
      return http.Response('{}', 404);
    });
