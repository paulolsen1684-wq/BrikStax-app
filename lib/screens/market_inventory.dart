// lib/screens/market_inventory.dart — Concept 2 Inventory (2026-12-18).
//
// Shown instead of the classic Sets tab whenever the active theme is `flat`
// -- see the early return in InventoryScreen.build. Mockup: docs/redesign/
// concept2_inventory.webp.
//
// Deliberate departures from the mockup:
//  * The % pill is labelled with what it really measures: the span of the
//    set's own saved price checks ("12d"), or "vs paid" when there are fewer
//    than two. There is no true 30-day figure yet.
//  * "3 refreshes left" isn't on each card: that quota is app-wide.
//  * Share and Minifigs sit beside the search box, and theme filters live in
//    the sort sheet -- the mockup has no home for them, but this tab is the
//    only way to reach them.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/lego_set.dart';
import '../providers/collection.dart';
import '../services/wishlist_service.dart';
import '../theme/app_themes.dart';
import '../theme/tokens.dart';
import '../widgets/market.dart';
import '../widgets/set_image.dart';
import 'add_set.dart';
import 'collection_share_screen.dart';
import 'market_dashboard.dart' show MarketHeader;
import 'minifig_collection_screen.dart';
import 'scanner.dart';
import 'set_detail.dart';
import 'wishlist_screen.dart';
import '../utils/money.dart';

enum _Sort {
  value('Market Value ↓'),
  gain('Gain vs Paid ↓'),
  added('Recently Added'),
  year('Newest Release'),
  pieces('Piece Count ↓'),
  name('Name A–Z');

  final String label;
  const _Sort(this.label);
}

void _push(BuildContext context, Widget screen) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

String? _themeOf(LegoSet s) {
  final t = s.theme?.split(' > ').first;
  return t == null || t.isEmpty ? null : t;
}

class MarketInventory extends StatefulWidget {
  final bool wishlist; // show the Wishlist tab
  const MarketInventory({super.key, this.wishlist = true});
  @override State<MarketInventory> createState() => _MarketInventoryState();
}

class _MarketInventoryState extends State<MarketInventory> {
  final _search = TextEditingController();
  String _q = '';
  String _cond = 'all'; // 'all' | 'sealed' | 'open'
  String? _theme;
  _Sort _sort = _Sort.value;
  bool _showWishlist = false;

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  // Sorting alone doesn't narrow the set, so it doesn't count for sharing.
  bool get _isFiltered => _q.isNotEmpty || _cond != 'all' || _theme != null;

  String get _shareLabel {
    final parts = [
      if (_theme != null) _theme!,
      if (_cond != 'all') _cond == 'sealed' ? 'Sealed' : 'Open',
    ];
    if (parts.isNotEmpty) return 'My ${parts.join(' · ')}';
    return _q.isNotEmpty ? '"$_q"' : 'My Collection';
  }

  List<LegoSet> _visible(List<LegoSet> all) {
    final q = _q.trim().toLowerCase();
    final sets = all.where((s) =>
        (_cond == 'all' || s.status == _cond) &&
        (_theme == null || _themeOf(s) == _theme) &&
        (q.isEmpty ||
            s.name.toLowerCase().contains(q) ||
            s.num.contains(q) ||
            (s.theme?.toLowerCase().contains(q) ?? false))).toList();
    int desc(num? a, num? b) => (b ?? -1e9).compareTo(a ?? -1e9);
    sets.sort((a, b) => switch (_sort) {
      _Sort.value  => desc(a.ebayAvg, b.ebayAvg),
      _Sort.gain   => desc(a.roi, b.roi),
      _Sort.added  => b.addedAt.compareTo(a.addedAt),
      _Sort.year   => desc(a.year, b.year),
      _Sort.pieces => desc(a.pieces, b.pieces),
      _Sort.name   => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    });
    return sets;
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Consumer<CollectionProvider>(builder: (context, col, __) {
      if (col.loading) {
        return Center(child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation(bt.primary)));
      }
      final sets = _visible(col.sets);
      final total = sets.fold(0.0, (a, s) => a + (s.ebayAvg ?? 0) * s.qty);
      const gap = SizedBox(height: BrikSpace.md);
      final top = Column(children: [
        const MarketHeader('Inventory'),
        if (widget.wishlist)
          _ViewTabs(
            labels: [
              'Owned (${col.count})',
              'Wishlist (${context.watch<WishlistService>().count})',
            ],
            selected: _showWishlist ? 1 : 0,
            onChanged: (i) => setState(() => _showWishlist = i == 1),
          ),
        const SizedBox(height: BrikSpace.lg),
      ]);

      if (_showWishlist) {
        return ColoredBox(
          color: bt.surface,
          child: SafeArea(bottom: false, child: Column(children: [
            Padding(padding: const EdgeInsets.fromLTRB(
                BrikSpace.lg, BrikSpace.sm, BrikSpace.lg, 0), child: top),
            const Expanded(child: WishlistScreen(embedded: true)),
          ])),
        );
      }

      return ColoredBox(
        color: bt.surface,
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                    BrikSpace.lg, BrikSpace.sm, BrikSpace.lg, 0),
                sliver: SliverToBoxAdapter(child: Column(children: [
                  top,
                  Row(children: [
                    Expanded(child: _searchField(bt)),
                    const SizedBox(width: BrikSpace.sm),
                    _IconTile(icon: Icons.emoji_people_rounded,
                        label: 'Minifigs',
                        onTap: () => _push(context,
                            const MinifigCollectionScreen())),
                    const SizedBox(width: BrikSpace.sm),
                    _IconTile(icon: Icons.ios_share_rounded,
                        label: 'Share collection',
                        onTap: () => _push(context, CollectionShareScreen(
                            scopedSets: _isFiltered ? sets : null,
                            scopedLabel: _isFiltered ? _shareLabel : null))),
                  ]),
                  gap,
                  Row(children: [
                    Expanded(child: QuickActionTile(vertical: false,
                        icon: Icons.qr_code_scanner_rounded,
                        label: 'Scan Barcode',
                        onTap: () => _push(context, const ScannerScreen()))),
                    const SizedBox(width: BrikSpace.md),
                    Expanded(child: QuickActionTile(vertical: false,
                        icon: Icons.add_circle_outline_rounded,
                        label: 'Add Set',
                        onTap: () => _push(context, const AddSetScreen()))),
                  ]),
                  gap,
                  SegmentedPills<String>(
                    values: const ['all', 'sealed', 'open'],
                    selected: _cond,
                    label: (v) => switch (v) {
                      'sealed' => 'Sealed (${col.sealedCount})',
                      'open'   => 'Opened (${col.count - col.sealedCount})',
                      _        => 'All (${col.count})',
                    },
                    onChanged: (v) => setState(() => _cond = v),
                  ),
                  _metaRow(bt, col, sets.length, total),
                ])),
              ),
              if (sets.isEmpty)
                SliverFillRemaining(hasScrollBody: false,
                    child: _Empty(collectionEmpty: col.count == 0))
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                      BrikSpace.lg, 0, BrikSpace.lg, BrikSpace.xl),
                  sliver: SliverList.separated(
                    itemCount: sets.length,
                    separatorBuilder: (_, __) => gap,
                    itemBuilder: (_, i) => _dismissible(col, sets[i]),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }

  Widget _searchField(BrikStaxColors bt) => TextField(
        controller: _search,
        onChanged: (v) => setState(() => _q = v),
        textInputAction: TextInputAction.search,
        style: BrikType.ui(size: 15, color: bt.tx),
        decoration: InputDecoration(
          hintText: 'Search name or number…',
          hintStyle: BrikType.ui(size: 15, color: bt.tx2),
          hintMaxLines: 1,
          filled: true,
          fillColor: bt.cardBg,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          prefixIcon: Icon(Icons.search_rounded, color: bt.tx2, size: 22),
          suffixIcon: _q.isEmpty ? null : IconButton(
            tooltip: 'Clear search',
            icon: Icon(Icons.close_rounded, color: bt.tx2, size: 18),
            onPressed: () => setState(() { _q = ''; _search.clear(); }),
          ),
        ),
      );

  Widget _metaRow(BrikStaxColors bt, CollectionProvider col, int n,
      double total) => Row(children: [
        Expanded(child: FittedBox(
          fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
          child: Text('$n ${n == 1 ? 'Set' : 'Sets'} · '
              'Total ${fmtMoney(total, cents: true)}',
              style: BrikType.num(size: 13, color: bt.tx2,
                  weight: FontWeight.w500)),
        )),
        const SizedBox(width: BrikSpace.sm),
        if (_theme != null)
          Flexible(child: TextButton.icon(
            onPressed: () => setState(() => _theme = null),
            style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6)),
            icon: Icon(Icons.close_rounded, size: 14, color: bt.tx2),
            label: Text(_theme!, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: BrikType.ui(size: 13, color: bt.tx)),
          )),
        TextButton(
          onPressed: () => _openSortSheet(col),
          style: TextButton.styleFrom(
              padding: const EdgeInsets.only(left: 6),
              minimumSize: const Size(0, 48)),
          child: Text.rich(TextSpan(children: [
            TextSpan(text: 'Sort: ',
                style: BrikType.ui(size: 13, color: bt.tx2)),
            TextSpan(text: _sort.label, style: BrikType.ui(size: 13,
                color: bt.primary, weight: FontWeight.w600)),
          ])),
        ),
      ]);

  void _openSortSheet(CollectionProvider col) {
    final themes = col.sets.map(_themeOf).nonNulls.toSet().toList()..sort();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final bt = ctx.bt;
        Widget option(String label, bool on, VoidCallback pick) => ListTile(
              dense: true,
              title: Text(label, style: BrikType.ui(size: 15,
                  color: on ? bt.primary : bt.tx,
                  weight: on ? FontWeight.w600 : FontWeight.w500)),
              trailing: on ? Icon(Icons.check_rounded,
                  color: bt.primary, size: 20) : null,
              onTap: () { setState(pick); Navigator.pop(ctx); },
            );
        Widget heading(String t) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
              child: Text(t, style: BrikType.overline(color: bt.tx2)),
            );
        return SafeArea(child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * .75),
          child: ListView(shrinkWrap: true, children: [
            heading('SORT BY'),
            for (final s in _Sort.values)
              option(s.label, s == _sort, () => _sort = s),
            if (themes.isNotEmpty) ...[
              heading('THEME'),
              option('All themes', _theme == null, () => _theme = null),
              for (final t in themes)
                option(t, t == _theme, () => _theme = t),
            ],
          ]),
        ));
      },
    );
  }

  Widget _dismissible(CollectionProvider col, LegoSet s) {
    final bt = context.bt;
    return Dismissible(
      key: ValueKey(s.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: bt.tint(bt.negative),
            borderRadius: BorderRadius.circular(BrikRadius.card)),
        child: Icon(Icons.delete_outline_rounded, color: bt.negative),
      ),
      confirmDismiss: (_) => showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: bt.surfaceElevated,
          title: Text('Remove ${s.name.isEmpty ? s.num : s.name}?',
              style: BrikType.ui(size: 18, color: bt.tx,
                  weight: FontWeight.w700)),
          content: Text('This cannot be undone.',
              style: BrikType.ui(size: 14, color: bt.tx2)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel',
                    style: BrikType.ui(size: 14, color: bt.tx2))),
            TextButton(onPressed: () => Navigator.pop(ctx, true),
                child: Text('Remove', style: BrikType.ui(size: 14,
                    color: bt.negative, weight: FontWeight.w700))),
          ],
        ),
      ),
      onDismissed: (_) => col.remove(s.id),
      child: _SetCard(set: s, pricing: col.isPricing(s.id)),
    );
  }
}

// ── Set card ──────────────────────────────────────────────────────────────────
class _SetCard extends StatelessWidget {
  final LegoSet set;
  final bool pricing;
  const _SetCard({required this.set, this.pricing = false});

  List<PricePoint> get _history =>
      set.status == 'sealed' ? set.phSealed : set.phOpen;

  /// Price trend over the saved checks, else gain vs what was paid.
  (double, String)? get _delta {
    final trend = set.trendPct;
    if (trend != null) {
      final days = _history.last.date.difference(_history.first.date).inDays;
      return (trend, days < 1 ? 'today' : '${days}d');
    }
    final roi = set.roi;
    return roi == null ? null : (roi, 'vs paid');
  }

  String get _footer {
    final gwp = set.purchaseSource == PurchaseSource.gwp;
    String price;
    if (set.ebayAvg == null) {
      price = pricing ? 'Checking eBay prices…'
          : set.relevantConditionHasZeroResults
          ? 'No recent eBay sales' : 'No eBay price yet';
    } else if (set.ebayAvgIsFallback) {
      price = 'Estimated from '
          '${set.status == 'sealed' ? 'opened' : 'sealed'} data';
    } else {
      final at = set.ebayFetchedAt;
      final days = at == null ? null : DateTime.now().difference(at).inDays;
      price = ['eBay Sold',
        if (days != null) days < 1 ? 'today' : '${days}d ago'].join(' · ');
    }
    return [
      if (gwp) 'Free gift',
      if (set.status == 'open' && set.openExtras.hasAnything)
        set.openExtras.label,
      price,
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final price = set.ebayAvg;
    final delta = _delta;
    final spark = _history.map((p) => p.avg).nonNulls.toList();
    final meta = [
      set.num,
      _themeOf(set) ?? (set.year != null ? '${set.year}' : null),
      if (set.qty > 1) '×${set.qty}',
    ].nonNulls.join(' · ');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(BrikRadius.card),
        onTap: () => _push(context, SetDetailScreen(setId: set.id)),
        child: Ink(
          padding: const EdgeInsets.all(BrikSpace.md),
          decoration: bt.card(),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SetThumbWell(size: 72, child: SetImage(set.imageUrl)),
            const SizedBox(width: BrikSpace.md),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(child: Text(meta, maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: BrikType.num(size: 12, color: bt.tx2,
                          weight: FontWeight.w500))),
                  const SizedBox(width: BrikSpace.sm),
                  ConditionTag(set.status),
                ]),
                const SizedBox(height: 2),
                Text(set.name.isEmpty ? set.num : set.name, maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BrikType.ui(size: 16, color: bt.tx,
                        weight: FontWeight.w600)),
                if (set.ebayAvgIsFallback) ...[
                  const SizedBox(height: 6),
                  WarningChip('Price borrowed from '
                      '${set.status == 'sealed' ? 'Opened' : 'Sealed'}'),
                ],
                const SizedBox(height: 6),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
                        child: Row(children: [
                          Text(price != null
                                  ? fmtMoney(price, cents: true)
                                  : set.paid != null
                                      ? 'Paid ${fmtMoney(set.paid!, cents: true)}'
                                      : '—',
                              style: BrikType.num(size: 16,
                                  color: price != null ? bt.tx : bt.tx2,
                                  weight: FontWeight.w700)),
                          if (delta != null) ...[
                            const SizedBox(width: BrikSpace.sm),
                            DeltaPill(delta.$1, period: delta.$2),
                          ],
                        ]),
                      ),
                      const SizedBox(height: 4),
                      Text(_footer, maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BrikType.ui(size: 12, color: bt.tx2)),
                    ],
                  )),
                  if (spark.length >= 2) ...[
                    const SizedBox(width: BrikSpace.sm),
                    SizedBox(width: 56, height: 28, child: Sparkline(spark)),
                  ],
                ]),
              ],
            )),
          ]),
        ),
      ),
    );
  }
}

/// Underlined text tabs: lighter than SegmentedPills, which sits right below.
class _ViewTabs extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  const _ViewTabs({required this.labels, required this.selected,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Container(
      margin: const EdgeInsets.only(top: BrikSpace.sm),
      decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: bt.hairline))),
      child: Row(children: [
        for (var i = 0; i < labels.length; i++)
          Expanded(child: Semantics(
            button: true, selected: i == selected,
            child: InkWell(
              onTap: () => onChanged(i),
              child: Container(
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(border: Border(bottom: BorderSide(
                    width: 2, color: i == selected
                        ? bt.primary : Colors.transparent))),
                child: Text(labels[i], style: BrikType.num(size: 15,
                    color: i == selected ? bt.tx : bt.tx2,
                    weight: i == selected
                        ? FontWeight.w700 : FontWeight.w500)),
              ),
            ),
          )),
      ]),
    );
  }
}

class _IconTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _IconTile({required this.icon, required this.label,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Tooltip(
      message: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(BrikRadius.control),
          child: Ink(
            width: 50, height: 50,
            decoration: bt.card(radius: BrikRadius.control),
            child: Icon(icon, size: 20, color: bt.tx),
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  final bool collectionEmpty;
  const _Empty({required this.collectionEmpty});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Padding(
      padding: const EdgeInsets.all(BrikSpace.xl),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(collectionEmpty ? Icons.inventory_2_outlined
            : Icons.search_off_rounded, size: 40, color: bt.tx2),
        const SizedBox(height: BrikSpace.md),
        Text(collectionEmpty ? 'No sets yet' : 'No sets match',
            style: BrikType.ui(size: 18, color: bt.tx,
                weight: FontWeight.w700)),
        const SizedBox(height: BrikSpace.xs),
        Text(collectionEmpty
                ? 'Scan a barcode or add a set number to start.'
                : 'Try a different search or filter.',
            textAlign: TextAlign.center,
            style: BrikType.ui(size: 14, color: bt.tx2)),
      ]),
    );
  }
}
