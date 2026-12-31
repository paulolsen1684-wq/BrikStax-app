// Prices in another currency: the rates, typed prices, and the picker.
import 'dart:convert';
import 'package:brikstax/models/lego_set.dart';
import 'package:brikstax/models/wishlist_item.dart';
import 'package:brikstax/providers/collection.dart';
import 'package:brikstax/screens/currency_sheet.dart';
import 'package:brikstax/services/currency_service.dart';
import 'package:brikstax/services/theme_service.dart';
import 'package:brikstax/services/wishlist_service.dart';
import 'package:brikstax/utils/money.dart';
import 'package:brikstax/utils/price_input.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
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
String _rates({double gbp = .8}) => jsonEncode({'date': '2027-01-11',
  'rates': {'CAD': 1.4, 'AUD': 1.5, 'GBP': gbp, 'EUR': .9}});

LegoSet _set({double? paid, Currency paidIn = Currency.usd}) => LegoSet(
    id: '1', num: '10497', retail: 100, paid: paid, paidIn: paidIn,
    ebaySealed: 125, addedAt: DateTime(2026));

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  final svc = CurrencyService.instance;
  var calls = 0;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    databaseFactoryOrNull = _Factory();
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    _db.tables.clear();
    calls = 0;
    svc.fetch = () async { calls++; return _rates(); };
    await svc.init();
    await WishlistService.instance.init();
  });

  test('dollars look as they always did, and ask for no rates', () async {
    await svc.start(isNew: false, country: 'GB');
    expect(svc.current, Currency.usd);
    expect(fmtMoney(14820.5, cents: true), '\$14,820.50');
    expect(fmtMoney(-12), '-\$12');
    expect(calls, 0);
  });

  test('a new player starts in their phone\'s currency', () async {
    await svc.start(isNew: true, country: 'DE');
    expect(svc.current, Currency.eur);
    await svc.use(Currency.usd);
    await svc.start(isNew: true, country: 'DE'); // only the first time
    expect(svc.current, Currency.usd);
    for (final c in ['US', 'JP', null]) {
      expect(Currency.forCountry(c), Currency.usd);
    }
  });

  test('prices convert, at a rate fetched once a day and kept', () async {
    await svc.use(Currency.gbp);
    expect(fmtMoney(125, cents: true), '£100.00');
    expect(fmtUsd(1000), '\$1,000');
    await svc.refresh();
    expect(calls, 1);
    svc.fetch = () async => throw Exception('offline');
    await svc.init(); // the next launch, offline
    expect(svc.current, Currency.gbp);
    expect(svc.rate(Currency.gbp), .8);
    expect(svc.ratesDate, DateTime(2027, 1, 11));
  });

  test('a bad answer changes nothing, and is asked again', () async {
    for (final bad in ['', '{}', _rates(gbp: 0),
        '{"date":"2027-01-11","rates":{"GBP":1}}']) {
      svc.fetch = () async => bad;
      await svc.use(Currency.gbp);
      expect(svc.rate(Currency.gbp), .78747);
    }
    svc.fetch = () async => _rates();
    await svc.refresh();
    expect(svc.rate(Currency.gbp), .8);
  });

  test('a typed price keeps its number when the rate moves', () async {
    await svc.use(Currency.gbp);
    final s = LegoSet.fromJson(jsonDecode(jsonEncode(
        _set(paid: 70, paidIn: Currency.gbp).toJson())));
    expect(fmtMoney(s.paid!, cents: true), '£70.00');
    expect(moneyInput(s.paid), '70');
    expect(s.paid, closeTo(87.5, 1e-9));
    expect(s.roi, closeTo((100 - 70) / 70 * 100, 1e-6)); // £100 now, £70 paid
    SharedPreferences.setMockInitialValues({'currency': 'gbp',
        'currency_rates': _rates(gbp: .5)});
    await svc.init();
    expect(fmtMoney(s.paid!, cents: true), '£70.00');
    expect(fmtMoney(s.retail!, cents: true), '£50.00');
    // Other changes leave it alone; a new price brings its own currency.
    expect(s.copyWith(qty: 2, ebaySealed: 9).paidIn, Currency.gbp);
    expect(s.copyWith(paid: 10).paidIn, Currency.usd);
  });

  test('sets and wishes saved by older versions are in dollars', () {
    final old = _set(paid: 85).toJson()..remove('paidIn')..remove('retailIn');
    expect(LegoSet.fromJson(old).paid, 85);
    expect(LegoSet.fromJson(old).retail, 100);
    expect(WishlistItem.fromJson({'id': 'a', 'num': '1', 'target': 60})
        .targetPrice, 60);
  });

  test('typed prices may carry any of the symbols', () {
    for (final (text, value) in [('£70', 70.0), ('€ 12,50', 12.5),
        ('C\$1,250.00', 1250.0), ('A\$5', 5.0), ('1.250,00', 1250.0),
        ('\$12.50', 12.5), ('1.250', 1.25)]) {
      expect(parsePrice(text), value, reason: text);
    }
    expect(parsePrice('CA'), null);
  });

  Future<CollectionProvider> open(WidgetTester t, {Size? size}) async {
    if (size != null) {
      t.view..physicalSize = size..devicePixelRatio = 1;
      addTearDown(t.view.reset);
    }
    final json = _set(paid: 70).toJson();
    _db.tables['sets'] = {'1': {'id': '1', 'data': jsonEncode(json),
        'json': jsonEncode(json)}};
    final col = CollectionProvider();
    addTearDown(col.dispose);
    await t.runAsync(col.init);
    await t.runAsync(() => WishlistService.instance.add(WishlistItem(id: 'w',
        num: '1', targetPrice: 40, addedAt: DateTime(2026))));
    await t.pumpWidget(ChangeNotifierProvider.value(value: col,
        child: MaterialApp(theme: ThemeService.instance.activeTheme,
            home: Scaffold(body: Builder(builder: (c) => TextButton(
                onPressed: () => CurrencySheet.show(c),
                child: const Text('open')))))));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    return col;
  }

  Future<void> tap(WidgetTester t, String text) async {
    await t.ensureVisible(find.text(text));
    await t.tap(find.text(text));
    await t.pumpAndSettle();
  }

  testWidgets('older prices can turn out to be pounds', (t) async {
    final col = await open(t);
    await tap(t, 'British pound');
    await tap(t, 'Use pounds');
    expect(find.text('Prices you already typed'), findsOneWidget);
    expect(svc.current, Currency.usd); // nothing changes until it's answered
    await tap(t, 'Continue');
    expect(svc.current, Currency.gbp);
    expect(fmtMoney(col.sets.single.paid!), '£70');
    expect(fmtMoney(WishlistService.instance.items.single.targetPrice!), '£40');
    expect(svc.asked, true);
  });

  testWidgets('or really be dollars', (t) async {
    final col = await open(t);
    await tap(t, 'British pound');
    await tap(t, 'Use pounds');
    await tap(t, 'US dollar');
    await tap(t, 'Continue');
    expect(col.sets.single.paid, 70);
    expect(fmtMoney(col.sets.single.paid!), '£56');
    await tap(t, 'open'); // asked only once
    await tap(t, 'Euro');
    await tap(t, 'Use euros');
    expect(svc.current, Currency.eur);
  });

  for (final size in const [Size(320, 480), Size(393, 851), Size(900, 700)]) {
    testWidgets('the sheets fit $size', (t) async {
      await open(t, size: size);
      await tap(t, 'Canadian dollar');
      await tap(t, 'Use Canadian dollars');
      expect(find.text('Prices you already typed'), findsOneWidget);
      expect(t.takeException(), null);
    });
  }
}
