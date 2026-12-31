// lib/services/currency_service.dart
//
// Which currency prices are shown in. Every price is kept and compared in US
// dollars (eBay and BrickSet give us those); only what's shown is converted.
// A price someone typed keeps the currency it was typed in, so it doesn't
// move with the exchange rate.
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Saved by name, with every typed price: don't rename.
enum Currency {
  usd('\$', 'US dollar', 'US dollars'),
  cad('C\$', 'Canadian dollar', 'Canadian dollars'),
  aud('A\$', 'Australian dollar', 'Australian dollars'),
  gbp('£', 'British pound', 'pounds'),
  eur('€', 'Euro', 'euros');

  final String symbol, label, plural;
  const Currency(this.symbol, this.label, this.plural);

  static Currency parse(Object? name) =>
      values.where((c) => c.name == name).firstOrNull ?? usd;

  static Currency forCountry(String? code) => switch (code) {
    'CA' => cad,
    'AU' => aud,
    'GB' => gbp,
    'AT' || 'BE' || 'BG' || 'HR' || 'CY' || 'EE' || 'FI' || 'FR' || 'DE' ||
    'GR' || 'IE' || 'IT' || 'LV' || 'LT' || 'LU' || 'MT' || 'NL' || 'PT' ||
    'SK' || 'SI' || 'ES' => eur,
    _ => usd,
  };
}

class CurrencyService extends ChangeNotifier {
  CurrencyService._();
  static final instance = CurrencyService._();

  static const _kCurrency = 'currency', _kRates = 'currency_rates',
      _kChecked = 'currency_rates_checked',
      _kAsked = 'currency_prices_asked';

  /// Rates of December 30, 2026, for a phone that has never been online.
  static const _builtIn = {
    Currency.cad: 1.4441, Currency.aud: 1.5448,
    Currency.gbp: 0.78747, Currency.eur: 0.94366,
  };

  SharedPreferences? _prefs;
  Currency _current = Currency.usd;
  Map<Currency, double> _rates = _builtIn;
  DateTime _date = DateTime(2026, 12, 30);

  Currency get current => _current;
  bool get converts => _current != Currency.usd;

  /// The day the rates are from.
  DateTime get ratesDate => _date;

  /// How much of [c] one US dollar buys.
  double rate(Currency c) => c == Currency.usd ? 1 : _rates[c]!;

  double toUsd(double v, Currency from) => v / rate(from);

  /// US dollars → the currency on show.
  double toLocal(double usd) => usd * rate(_current);

  /// Whether we've asked which currency the older prices were typed in.
  bool get asked => _prefs?.getBool(_kAsked) ?? false;
  Future<void> setAsked() async => _prefs?.setBool(_kAsked, true);

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _current = Currency.parse(_prefs!.getString(_kCurrency));
    _rates = _builtIn;
    _date = DateTime(2026, 12, 30);
    _read(_prefs!.getString(_kRates));
  }

  /// First launch: a new player starts in their phone's currency. Someone
  /// who already has prices in dollars keeps dollars.
  Future<void> start({required bool isNew, String? country}) async {
    final prefs = _prefs;
    if (prefs == null) return;
    if (prefs.getString(_kCurrency) == null) {
      await use(isNew ? Currency.forCountry(country) : Currency.usd);
    } else {
      await refresh();
    }
  }

  Future<void> use(Currency c) async {
    _current = c;
    notifyListeners();
    await _prefs?.setString(_kCurrency, c.name);
    await refresh();
  }

  @visibleForTesting
  Future<String> Function() fetch = _fetch;

  static Future<String> _fetch() async {
    final r = await http.get(Uri.parse('https://api.frankfurter.dev/v1/latest'
        '?base=USD&symbols=CAD,AUD,GBP,EUR'))
        .timeout(const Duration(seconds: 10));
    if (r.statusCode != 200) throw Exception('rates: ${r.statusCode}');
    return r.body;
  }

  /// Gets today's rates, once a day, and only when something is converted
  /// ([always] is for the currency list). Keeps the last ones on any failure.
  Future<void> refresh({bool always = false}) async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (!converts && !always || _prefs?.getString(_kChecked) == today) return;
    try {
      final body = await fetch();
      if (!_read(body)) return;
      await _prefs?.setString(_kRates, body);
      await _prefs?.setString(_kChecked, today);
      notifyListeners();
    } catch (_) {}
  }

  /// False, changing nothing, unless every rate is there.
  bool _read(String? body) {
    if (body == null) return false;
    try {
      final d = jsonDecode(body) as Map<String, dynamic>;
      final raw = d['rates'] as Map<String, dynamic>;
      final rates = {
        for (final c in _builtIn.keys)
          c: (raw[c.name.toUpperCase()] as num).toDouble(),
      };
      final date = DateTime.parse(d['date'] as String);
      if (rates.values.any((r) => !r.isFinite || r <= 0)) return false;
      _rates = rates;
      _date = date;
      return true;
    } catch (_) {
      return false;
    }
  }
}
