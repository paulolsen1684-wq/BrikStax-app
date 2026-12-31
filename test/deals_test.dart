// Deals: which set each is for, and wished sets first.
import 'package:brikstax/models/wishlist_item.dart';
import 'package:brikstax/screens/deal_history_screen.dart';
import 'package:brikstax/services/deals_service.dart';
import 'package:brikstax/services/theme_service.dart';
import 'package:brikstax/services/wishlist_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:sqflite_common/src/factory.dart' show SqfliteDatabaseFactory;

class _Db implements Database {
  final tables = <String, Map<Object?, Map<String, Object?>>>{};
  @override
  Future<int> insert(String table, Map<String, Object?> v,
      {String? nullColumnHack, ConflictAlgorithm? conflictAlgorithm}) async {
    (tables[table] ??= {})[v['id'] ?? v['key']] = v;
    return 1;
  }
  @override
  Future<List<Map<String, Object?>>> query(String table, {bool? distinct,
      List<String>? columns, String? where, List<Object?>? whereArgs,
      String? groupBy, String? having, String? orderBy, int? limit,
      int? offset}) async =>
      whereArgs == null ? [...?tables[table]?.values] : [];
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
Deal _deal(String title, [String? num]) =>
    Deal(id: title, title: title, url: 'https://x.com', setNum: num);

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    databaseFactoryOrNull = _Factory();
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    _db.tables.clear();
    await WishlistService.instance.init();
  });

  test('finds the set number in real titles', () {
    expect(_deal('LEGO Icons 10300-1', '10300-1').setNums, {'10300'});
    expect(_deal('LEGO 10300 Back to the Future Time Machine \$108.56')
        .setNums, {'10300'});
    expect(_deal('LEGO Minecraft The Creeper, 665 Pcs, 21276 \$32').setNums,
        {'21276'});
    expect(_deal('175-Pc LEGO Moana\'s Island Fun (43260) \$14').setNums,
        {'43260'});
    expect(_deal('1513-Piece LEGO Star Wars AT-ST Walker \$163.96').setNums,
        isEmpty);
    expect(_deal('LEGO big set 9090 pcs \$1299.99').setNums, isEmpty);
  });

  testWidgets('wished sets come first, and say so', (t) async {
    final deals = [_deal('A 11111'), _deal('B', '22222'), _deal('C 33333')];
    List<String> order() =>
        [for (final d in Deal.wishedFirst(deals)) d.title];
    expect(order(), ['A 11111', 'B', 'C 33333']);
    await WishlistService.instance.add(
        WishlistItem(id: 'w', num: '33333', addedAt: DateTime(2026)));
    expect(order(), ['C 33333', 'A 11111', 'B']);

    await t.pumpWidget(MaterialApp(
        theme: ThemeService.instance.activeTheme,
        home: Scaffold(body: ListView(children: [
          for (final d in Deal.wishedFirst(deals)) MarketDealTile(deal: d),
        ]))));
    expect(find.text('On your wishlist'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('show the original price and how much is off', (t) async {
    t.view
      ..physicalSize = const Size(320, 700)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Deal deal(double? retail, double price) => Deal.fromJson({
          'title': 'D', 'url': 'https://x.com',
          'retailPrice': retail, 'dealPrice': price});
    Future<void> show(Deal d) => t.pumpWidget(MaterialApp(
        theme: ThemeService.instance.activeTheme,
        home: Scaffold(body: MarketDealTile(deal: d))));

    await show(deal(199.99, 108.56));
    expect(find.text(r'$108.56'), findsOneWidget);
    expect(find.text(r'$199.99'), findsOneWidget);
    expect(find.text(r'$91.43 off (46%)'), findsOneWidget);
    await show(deal(null, 24));
    expect(find.textContaining(' off'), findsNothing);
    await show(deal(20, 24));
    expect(find.textContaining(' off'), findsNothing);
    expect(t.takeException(), isNull);
  });
}
