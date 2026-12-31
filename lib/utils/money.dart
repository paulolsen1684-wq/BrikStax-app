// lib/utils/money.dart — every price on screen goes through here.
import '../services/currency_service.dart';
import 'price_input.dart';

String _grouped(String digits) => digits.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

/// 1840 → "1,840".
String fmtCount(int v) => _grouped(v.toString());

String _money(double v, String symbol, bool cents) {
  final parts = v.abs().toStringAsFixed(cents ? 2 : 0).split('.');
  return '${v < 0 ? '-' : ''}$symbol${_grouped(parts[0])}'
      '${parts.length > 1 ? '.${parts[1]}' : ''}';
}

/// Takes US dollars, shows the chosen currency: 14820.5 → "$14,821" or, with
/// cents, "$14,820.50".
String fmtMoney(double usd, {bool cents = false}) {
  final c = CurrencyService.instance;
  return _money(c.toLocal(usd), c.current.symbol, cents);
}

/// Stays in dollars whatever the currency: the achievements' goals.
String fmtUsd(double v) => _money(v, '\$', false);

/// "£" in front of a price box.
String get moneySymbol => CurrencyService.instance.current.symbol;

/// What a price box starts with, in the chosen currency: "49.99", "50".
String moneyInput(double? usd) => usd == null ? '' : priceText(
    (CurrencyService.instance.toLocal(usd) * 100).roundToDouble() / 100);
