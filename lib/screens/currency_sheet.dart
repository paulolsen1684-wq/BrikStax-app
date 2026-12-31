// lib/screens/currency_sheet.dart
//
// Settings > Currency: pick what prices are shown in. The first time someone
// with prices leaves dollars, it asks which currency those were typed in.
// Mockup: docs/redesign/currency/currency.png.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/collection.dart';
import '../services/currency_service.dart';
import '../services/wishlist_service.dart';
import '../theme/app_themes.dart';
import '../theme/tokens.dart';
import '../utils/money.dart';
import '../widgets/atoms.dart';

const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July',
  'August', 'September', 'October', 'November', 'December'];
String rateDay(DateTime d) => '${_months[d.month - 1]} ${d.day}';

/// Under converted prices: whose prices these are. Nothing in dollars.
class ConvertedNote extends StatelessWidget {
  const ConvertedNote({super.key});

  @override
  Widget build(BuildContext context) {
    final c = CurrencyService.instance;
    if (!c.converts) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: BrikSpace.sm),
      child: Text('US prices, converted to ${c.current.plural} at the '
          '${rateDay(c.ratesDate)} rate. Local prices can differ.',
          style: BrikType.ui(size: 13, color: context.bt.tx2, height: 1.4)),
    );
  }
}

class CurrencySheet extends StatefulWidget {
  const CurrencySheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context, isScrollControlled: true, useSafeArea: true,
    backgroundColor: context.bt.surface,
    builder: (_) => const CurrencySheet(),
  );

  @override State<CurrencySheet> createState() => _CurrencySheetState();
}

class _CurrencySheetState extends State<CurrencySheet> {
  final _svc = CurrencyService.instance;
  late Currency _pick = _svc.current;
  bool _asking = false, _keepNumbers = true, _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_svc.refresh(always: true));
  }

  Future<void> _next(int sets, int targets) async {
    if (_busy) return;
    if (!_asking && _pick != Currency.usd && !_svc.asked &&
        sets + targets > 0) {
      setState(() => _asking = true);
      return;
    }
    setState(() => _busy = true);
    if (_asking) {
      if (_keepNumbers) {
        await context.read<CollectionProvider>().readPaidAs(_pick);
        await WishlistService.instance.readTargetsAs(_pick);
      }
      await _svc.setAsked();
    }
    unawaited(_svc.use(_pick));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final sets = context.watch<CollectionProvider>().paidInDollars;
    final targets = WishlistService.instance.targetsInDollars;
    return ListenableBuilder(listenable: _svc, builder: (_, __) =>
        SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(BrikSpace.xl, BrikSpace.md, BrikSpace.xl,
          BrikSpace.xl + MediaQuery.paddingOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Center(child: SheetHandle()),
        const SizedBox(height: BrikSpace.lg),
        ..._asking ? _question(bt, sets, targets) : _list(bt),
        const SizedBox(height: BrikSpace.lg),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: bt.primary, foregroundColor: bt.onPrimary,
              minimumSize: const Size.fromHeight(52),
              textStyle: BrikType.ui(size: 16, weight: FontWeight.w700),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(BrikRadius.control))),
          onPressed: _busy ? null : () => _next(sets, targets),
          child: Text(_asking ? 'Continue' : 'Use ${_pick.plural}'),
        ),
      ]),
    ));
  }

  List<Widget> _heading(BrikStaxColors bt, String title, String text) => [
    Text(title, style: BrikType.ui(size: 22, color: bt.tx,
        weight: FontWeight.w700)),
    const SizedBox(height: BrikSpace.sm),
    Text(text, style: BrikType.ui(size: 15, color: bt.tx2, height: 1.4)),
    const SizedBox(height: BrikSpace.lg),
  ];

  List<Widget> _list(BrikStaxColors bt) => [
    ..._heading(bt, 'Currency', 'eBay prices are from US sales. We convert '
        'them with the latest daily rate.'),
    for (final c in Currency.values)
      _choice(bt, c.symbol, c.label, on: c == _pick,
          onTap: () => setState(() => _pick = c)),
    const SizedBox(height: BrikSpace.xs),
    Text(_pick == Currency.usd ? 'No conversion needed'
        : '\$1 = ${_pick.symbol}${_svc.rate(_pick).toStringAsFixed(2)}'
          ' · ${rateDay(_svc.ratesDate)} rate',
        style: BrikType.ui(size: 13, color: bt.tx2)),
  ];

  List<Widget> _question(BrikStaxColors bt, int sets, int targets) {
    final c = _pick, was = 70 * _svc.rate(c);
    return [
      ..._heading(bt, 'Prices you already typed', '${sets > 0
          ? 'You entered what you paid for $sets ${sets == 1 ? 'set' : 'sets'}.'
          : 'You set $targets target ${targets == 1 ? 'price' : 'prices'}.'}'
          ' Which currency ${sets + targets == 1 ? 'was that' : 'were those'}'
          ' in?'),
      _choice(bt, c.symbol, c.label, on: _keepNumbers,
          note: '${c.symbol}70 stays ${c.symbol}70',
          onTap: () => setState(() => _keepNumbers = true)),
      _choice(bt, '\$', Currency.usd.label, on: !_keepNumbers,
          note: '\$70 becomes ${c.symbol}${fmtCount(was.round())}',
          onTap: () => setState(() => _keepNumbers = false)),
    ];
  }

  Widget _choice(BrikStaxColors bt, String symbol, String label,
      {required bool on, required VoidCallback onTap, String? note}) => Padding(
    padding: const EdgeInsets.only(bottom: BrikSpace.sm),
    child: Semantics(selected: on, button: true, child: Material(
      color: on ? bt.primary.withValues(alpha: .1) : bt.cardBg,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BrikRadius.control),
          side: BorderSide(color: on ? bt.primary : bt.cardBorder,
              width: on ? 2 : 1)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 50),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: BrikSpace.md,
              vertical: BrikSpace.sm),
          child: Row(children: [
            SizedBox(width: 40, child: Text(symbol, textAlign: TextAlign.center,
                style: BrikType.num(size: 16, color: bt.primary,
                    weight: FontWeight.w700))),
            const SizedBox(width: BrikSpace.sm),
            Expanded(child: Text(label, style: BrikType.ui(size: 15,
                color: bt.tx, weight: FontWeight.w600))),
            if (note != null)
              Expanded(child: Text(note, textAlign: TextAlign.right,
                  style: BrikType.ui(size: 13, color: bt.tx2)))
            else if (on)
              Icon(Icons.check_rounded, size: 22, color: bt.primary),
          ]),
        ),
      )),
    )),
  );
}
