// lib/screens/set_detail.dart — BrikStax Brick UI
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import '../models/lego_set.dart';
import '../models/brickset_extras.dart';
import '../models/minifig.dart';
import '../providers/collection.dart';
import '../services/api.dart';
import '../services/minifig_service.dart';
import '../services/rebrickable_link.dart';
import '../theme/app_theme.dart';
import '../theme/app_themes.dart';
import '../theme/tokens.dart';
import '../widgets/atoms.dart';
import '../widgets/sheets.dart';
import 'parts_checker_screen.dart';
import 'market_set_share.dart';
import '../widgets/market.dart';
import '../widgets/set_image.dart';
import '../utils/price_input.dart';
import '../utils/money.dart';
import '../services/currency_service.dart';
import 'currency_sheet.dart';

class SetDetailScreen extends StatefulWidget {
  final String setId;
  const SetDetailScreen({super.key, required this.setId});
  @override State<SetDetailScreen> createState() => _State();
}

class _State extends State<SetDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  // BrickSet-sourced extras (instructions, rating, extra images) --
  // fetched once per screen instance, lazily once we know the set's
  // number, not tied to Provider/CollectionProvider since none of this
  // is local collection data.
  BrickSetExtras? _extras;
  bool _extrasRequested = false;

  @override void initState() { super.initState(); _tabs = TabController(length: 3, vsync: this); }
  @override void dispose()   { _tabs.dispose(); super.dispose(); }

  void _loadExtras(String num) {
    if (_extrasRequested) return;
    _extrasRequested = true;
    Api.instance.fetchSetExtras(num).then((extras) {
      if (mounted) setState(() => _extras = extras);
    });
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;

    return Consumer<CollectionProvider>(
      builder: (_, col, __) {
        final matches = col.sets.where((x) => x.id == widget.setId);
        if (matches.isEmpty) {
          return Scaffold(
            backgroundColor: bt.surface,
            appBar: AppBar(
                title: Text('Set not found', style: BT.display(size: 20, color: bt.tx))),
            body: Center(child: Text('This set could not be found.',
                style: BT.mono(size: 13))),
          );
        }
        final s  = matches.first;
        _loadExtras(s.num);

        return Scaffold(
          backgroundColor: bt.surface,
          body: Column(children: [

            // ── Hero ────────────────────────────────────────────────────────
            // Deliberately NOT a SliverAppBar/FlexibleSpaceBar background
            // anymore -- a horizontally-swiped PageView nested inside
            // flexibleSpace competes with CustomScrollView's own vertical
            // drag recognizer for the same gesture arena and reliably
            // loses (confirmed: images displayed and paged via dots, but
            // swipe-to-change-photo silently did nothing). Pulling the
            // hero out to a fixed-height sibling of the CustomScrollView
            // (not a descendant of its Scrollable at all) removes any
            // possible arena competition entirely -- trades away the old
            // collapse-into-toolbar animation for a fixed-height header,
            // which is also just a simpler, very common detail-screen
            // pattern (Airbnb-listing-style: swipeable photo header, page
            // content scrolls independently below it).
            SizedBox(
              height: 270,
              width: double.infinity,
              child: Stack(children: [
                _HeroBg(s: s, extras: _extras),
                Positioned(
                  top: MediaQuery.of(context).padding.top + 10,
                  left: 12,
                  child: _HeroBackButton(),
                ),
                Positioned(
                  top: MediaQuery.of(context).padding.top + 10,
                  right: 12,
                  child: _HeroShareButton(set: s),
                ),
              ]),
            ),

            Expanded(
              child: CustomScrollView(slivers: [

                // ── Price grid ────────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Container(
                    decoration: BoxDecoration(
                      color: bt.cardBg,
                      border: Border(
                          bottom: BorderSide(color: bt.cardBorder, width: BT.bw)),
                    ),
                    child: Row(children: [
                      _PTile('Retail', s.retail),
                      _PTile('Paid',   s.paid),
                      _PTile('eBay',   s.ebayAvg, color: BT.c.positive,
                          isFallback: s.ebayAvgIsFallback),
                      _RoiTile(s.roi),
                    ]),
                  ),
                ),

                // ── Retirement window banner ─────────────────────────────
                if (s.inRetirementWindow)
                  SliverToBoxAdapter(
                    child: Container(
                      margin: const EdgeInsets.all(12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: BT.c.tint(BT.c.positive),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: BT.c.positive, width: BT.bw),
                      ),
                      child: Row(children: [
                        const Text('🔥', style: TextStyle(fontSize: 20)),
                        const SizedBox(width: 10),
                        Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(
                            'In its price-climb window',
                            style: BT.body(size: 13, color: BT.c.positive,
                                weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${s.monthsSinceRetirement} months since retirement — this is '
                            'the ~18-24 month stretch where secondary-market prices '
                            'often climb as retail supply dries up.',
                            style: BT.mono(size: 10, color: bt.tx3),
                          ),
                        ])),
                      ]),
                    ),
                  ),

                // ── Tab bar ───────────────────────────────────────────────
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _TabDelegate(
                    bt,
                    TabBar(
                      controller: _tabs,
                      tabs: const [
                        Tab(text: 'Prices'),
                        Tab(text: 'Chart'),
                        Tab(text: 'Details'),
                      ],
                      indicatorColor: BT.c.primary,
                      indicatorWeight: 3,
                      labelStyle: BT.mono(size: 11, weight: FontWeight.w500),
                      unselectedLabelStyle: BT.mono(size: 11),
                      labelColor: bt.tx,
                      unselectedLabelColor: bt.txMuted,
                      dividerColor: bt.cardBorder,
                    ),
                  ),
                ),

                SliverFillRemaining(
                  child: TabBarView(
                    controller: _tabs,
                    children: [
                      _PricesTab(s: s),
                      _ChartTab(s: s),
                      _DetailsTab(s: s, extras: _extras),
                    ],
                  ),
                ),
              ]),
            ),
          ]),

          floatingActionButton: GestureDetector(
            onTap: () => _fetchEbay(context, col),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              decoration: BoxDecoration(
                color: BT.c.primary,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: BT.c.hairline, width: BT.bw),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.refresh, color: BT.c.onPrimary, size: 18),
                const SizedBox(width: 6),
                Text('Refresh eBay', style: BT.body(size: 14, color: bt.onPrimary)),
              ]),
            ),
          ),
        );
      },
    );
  }

  void _fetchEbay(BuildContext ctx, CollectionProvider col) {
    col.refreshEbay(
        onError: (e) {
          if (!ctx.mounted) return;
          ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e)));
        });
  }
}

// ── Hero background ───────────────────────────────────────────────────────────
// Swipeable when BrickSet's additional-images call returned more than just
// the primary product shot (see Api.fetchSetExtras) -- falls back to a
// single static image (the old behavior) when there's nothing extra to
// swipe to, so this never depends on the BrickSet fetch having completed.
class _HeroBg extends StatefulWidget {
  final LegoSet s;
  final BrickSetExtras? extras;
  const _HeroBg({required this.s, this.extras});

  @override
  State<_HeroBg> createState() => _HeroBgState();
}

class _HeroBgState extends State<_HeroBg> {
  final _pageCtrl = PageController();
  int _page = 0;

  List<String> get _images {
    final list = <String>[];
    if (widget.s.imageUrl != null) list.add(widget.s.imageUrl!);
    for (final u in widget.extras?.additionalImages ?? const <String>[]) {
      if (!list.contains(u)) list.add(u);
    }
    return list;
  }

  @override
  void dispose() { _pageCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final bt = context.bt;
    final extras = widget.extras;
    final images = _images;

    return Stack(fit: StackFit.expand, children: [
        ColoredBox(color: bt.surfaceElevated),
        // Clear of the buttons above and the name below.
        if (images.isNotEmpty)
          Positioned.fill(top: MediaQuery.paddingOf(context).top + 4,
              bottom: 96,
              child: PageView.builder(
                controller: _pageCtrl,
                itemCount: images.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => SetArtView(images[i],
                    key: ValueKey(images[i])),
              )),
        // Swipes must still reach the pictures underneath.
        IgnorePointer(child: DecoratedBox(
          decoration: BoxDecoration(gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            stops: const [.45, .8],
            colors: [bt.surface.withValues(alpha: 0), bt.surface],
          )),
        )),
        Positioned(
          bottom: 14, left: 16, right: 16,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (images.length > 1) ...[
              // Real overflow bug, found via on-device testing: a set with
              // a big BrickSet gallery (e.g. the Falcon's 61 additional
              // images) generates one dot per image in a plain Row with no
              // wrap/scroll protection -- more than a handful of dots
              // easily exceeds the hero's width and hard-overflows past
              // the Positioned's right edge. Wrapped in a horizontal
              // scroll strip instead: every dot stays reachable (nothing
              // hidden/capped), it just scrolls rather than overflowing
              // when there are more than fit on screen at once.
              SizedBox(
                height: 5,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const ClampingScrollPhysics(),
                  child: Row(children: List.generate(images.length, (i) =>
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(right: 4),
                      width: i == _page ? 14 : 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: i == _page ? bt.primary : bt.surface3,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  )),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Wrap(spacing: 6, children: [
              ConditionTag(s.status),
              if (s.theme != null)
                ThemeBadge(theme: s.theme!.split(' > ').first),
              if (s.retired)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(.2),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: Colors.orange, width: 1.5),
                  ),
                  child: Text('Retired',
                      style: BT.mono(size: 8,
                          color: Colors.orange,
                          weight: FontWeight.w500)),
                ),
              if (s.inRetirementWindow)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: BT.c.positive.withOpacity(.2),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: BT.c.positive, width: 1.5),
                  ),
                  child: Text('🔥 Price climb window',
                      style: BT.mono(size: 8,
                          color: BT.c.positive,
                          weight: FontWeight.w500)),
                ),
            ]),
            const SizedBox(height: 6),
            Text(s.name,
                style: BT.display(size: 22, color: bt.tx),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Row(children: [
              Expanded(child: Text(
                '${s.num}  ·  ${s.year ?? '?'}  ·  '
                '${s.pieces != null ? '${s.pieces} pcs' : ''}',
                style: BT.mono(size: 11, color: bt.tx2),
                overflow: TextOverflow.ellipsis,
              )),
              // BrickSet's average star rating, right next to the set's
              // own name/piece-count line -- per feedback, this belongs up
              // here where it's immediately visible, not buried down in
              // the Details tab (still shown there too, tappable through
              // to the BrickSet page -- this hero copy is display-only).
              if (extras != null && extras.hasRating) ...[
                const SizedBox(width: 8),
                _StarRating(
                  rating: extras.rating!,
                  count: extras.ratingCount,
                  iconSize: 12,
                ),
              ],
            ]),
          ]),
        ),
      ]);
  }
}

// ── Hero back button ──────────────────────────────────────────────────────────
// A plain floating circular button, standing in for the automatic back
// button SliverAppBar used to provide -- needed now that the hero is a
// fixed Stack sibling rather than a SliverAppBar (see _State.build's hero
// section for why).
class _HeroBackButton extends StatelessWidget {
  const _HeroBackButton();

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => Navigator.of(context).maybePop(),
    child: Container(
      width: 36, height: 36,
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(.35),
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
    ),
  );
}

class _HeroShareButton extends StatelessWidget {
  final LegoSet set;
  const _HeroShareButton({required this.set});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => Navigator.push(context,
        MaterialPageRoute(builder: (_) => MarketSetShare(set: set))),
    child: Container(
      width: 36, height: 36,
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(.35),
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.ios_share, color: Colors.white, size: 18),
    ),
  );
}

// ── Price grid tiles ──────────────────────────────────────────────────────────
class _PTile extends StatelessWidget {
  final String  label;
  final double? value;
  final Color?  color;
  final bool    isFallback;
  const _PTile(this.label, this.value, {this.color, this.isFallback = false});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        decoration: BoxDecoration(
          border: Border(
              right: BorderSide(color: bt.cardBorder, width: BT.bw)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(label, style: BT.mono(size: 8, color: bt.tx3)),
            if (isFallback) ...[
              const SizedBox(width: 4),
              Icon(Icons.warning_amber_rounded,
                  size: 11, color: BT.c.warning),
            ],
          ]),
          const SizedBox(height: 4),
          Text(
            value != null ? fmtMoney(value!) : '—',
            style: BT.display(size: 22, color: color ?? bt.tx),
          ),
        ]),
      ),
    );
  }
}

class _RoiTile extends StatelessWidget {
  final double? roi;
  const _RoiTile(this.roi);

  @override
  Widget build(BuildContext context) {
    final bt    = context.bt;
    final color = roi == null ? bt.tx3 : roi! >= 0 ? BT.c.positive : BT.c.negative;
    final bg    = roi == null ? bt.surface2
        : roi! >= 0 ? BT.c.tint(BT.c.positive) : BT.c.tint(BT.c.negative);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        decoration: BoxDecoration(color: bg),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('ROI', style: BT.mono(size: 8, color: bt.tx3)),
          const SizedBox(height: 4),
          Text(
            roi != null
                ? '${roi! >= 0 ? '+' : ''}${roi!.toStringAsFixed(1)}%'
                : '—',
            style: BT.display(size: 22, color: color),
          ),
        ]),
      ),
    );
  }
}

// ── Tab delegate ──────────────────────────────────────────────────────────────
class _TabDelegate extends SliverPersistentHeaderDelegate {
  final TabBar          tabBar;
  final BrikStaxColors  bt;
  const _TabDelegate(this.bt, this.tabBar);

  @override
  Widget build(_, __, ___) => Container(
    decoration: BoxDecoration(
      color: bt.cardBg,
      border: Border(bottom: BorderSide(color: bt.cardBorder, width: BT.bw)),
    ),
    child: tabBar,
  );
  @override double get maxExtent => 46;
  @override double get minExtent => 46;
  @override bool shouldRebuild(_) => false;
}

// ── Prices tab ────────────────────────────────────────────────────────────────
class _PricesTab extends StatelessWidget {
  final LegoSet s;
  const _PricesTab({required this.s});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final pricing = context.select<CollectionProvider, bool>(
        (c) => c.isPricing(s.id));
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 100),
      children: [
        if (s.ebayAvgIsFallback) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: bt.tint(bt.warning),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: BT.c.warning, width: BT.bw),
            ),
            child: Row(children: [
              Icon(Icons.warning_amber_rounded,
                  color: BT.c.warning, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(
                s.status == 'sealed'
                    ? 'No sealed listings found — showing open-box price '
                      'instead. ROI above may look worse than reality.'
                    : 'No open-box listings found — showing sealed price '
                      'instead. ROI above may look better than reality.',
                style: BT.mono(size: 10, color: bt.tx),
              )),
            ]),
          ),
          const SizedBox(height: 12),
        ],
        if (s.ebaySealed != null) ...[
          _sectionLabel(bt, '📦 Sealed', bt.sealed),
          _priceRow(bt, 'Avg sold', s.ebaySealed),
          const SizedBox(height: 12),
        ],
        if (s.ebayOpen != null) ...[
          _sectionLabel(bt, '🔓 Opened', bt.opened),
          _priceRow(bt, 'Avg sold', s.ebayOpen),
          const SizedBox(height: 12),
        ],
        if (s.ebaySealed != null && s.ebayOpen != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: bt.surface2,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: bt.cardBorder, width: BT.bw),
            ),
            child: Row(children: [
              Expanded(child: Text('Sealed premium',
                  style: BT.mono(size: 11, color: bt.tx2))),
              Text(
                '+${fmtMoney(s.ebaySealed! - s.ebayOpen!)}',
                style: BT.display(size: 20, color: bt.tx),
              ),
            ]),
          ),
          const SizedBox(height: 12),
        ],
        if (s.effectivePaid != null &&
            s.ebayAvg != null &&
            s.roi != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: s.roi! >= 0 ? BT.c.tint(BT.c.positive) : BT.c.tint(BT.c.negative),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: s.roi! >= 0 ? BT.c.positive : BT.c.negative, width: BT.bw),
            ),
            child: Column(children: [
              InfoRow(
                label: 'vs paid',
                value: '${s.ebayAvg! >= s.effectivePaid! ? "+" : ""}'
                    '${fmtMoney(s.ebayAvg! - s.effectivePaid!, cents: true)}',
                valueColor:
                    s.ebayAvg! >= s.effectivePaid! ? BT.c.positive : BT.c.negative,
              ),
              InfoRow(
                label: 'ROI',
                value: '${s.roi! >= 0 ? "+" : ""}'
                    '${s.roi!.toStringAsFixed(1)}%',
                valueColor: s.roi! >= 0 ? BT.c.positive : BT.c.negative,
              ),
            ]),
          ),
          const SizedBox(height: 12),
        ],
        if ((s.insiderPoints ?? 0) > 0)
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: BT.c.tint(BT.c.primary),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: BT.c.primary, width: BT.bw),
              boxShadow: [
                BoxShadow(color: BT.c.primary, offset: Offset(2, 2))
              ],
            ),
            child: InfoRow(
              label: '🟡 LEGO Insider points',
              value: fmtMoney(s.insiderPoints!, cents: true),
              valueColor: BT.c.primary,
            ),
          ),
        const ConvertedNote(),
        if (s.ebayFetchedAt != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Center(child: Text(
              'Updated ${s.ebayFetchedAt!.month}/'
              '${s.ebayFetchedAt!.day}/${s.ebayFetchedAt!.year}',
              style: BT.mono(size: 9, color: bt.txMuted),
            )),
          ),
        if (s.ebaySealed == null && s.ebayOpen == null)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: bt.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: bt.cardBorder, width: BT.bw),
            ),
            child: Column(children: [
              Icon(
                  s.sealedZeroResults && s.openZeroResults
                      ? Icons.search_off
                      : Icons.bar_chart,
                  size: 48, color: bt.txMuted),
              const SizedBox(height: 12),
              Text(
                  s.sealedZeroResults && s.openZeroResults
                      ? 'No recent eBay sales found'
                      : pricing ? 'Checking eBay prices…'
                      : 'No price data yet',
                  style: BT.body(size: 14, color: bt.txMuted)),
              const SizedBox(height: 4),
              Text(
                  s.sealedZeroResults && s.openZeroResults
                      ? 'This set hasn\'t sold on eBay recently in either '
                        'condition. Try again later.'
                      : pricing ? 'This takes a few seconds.'
                      : 'Tap Refresh eBay to fetch current prices',
                  style: BT.mono(size: 11, color: bt.tx2),
                  textAlign: TextAlign.center),
            ]),
          ),
      ],
    );
  }

  Widget _sectionLabel(BrikStaxColors bt, String t, [Color? color]) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(t,
        style: BT.mono(size: 9,
            color: color ?? bt.tx2, weight: FontWeight.w500)),
  );

  Widget _priceRow(BrikStaxColors bt, String label, double? value) =>
      Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bt.cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: bt.cardBorder, width: BT.bw),
        ),
        child: Row(children: [
          Text(label, style: BT.mono(size: 11, color: bt.tx3)),
          const Spacer(),
          Text(
            value != null ? fmtMoney(value, cents: true) : '—',
            style: BT.mono(size: 14,
                color: bt.tx, weight: FontWeight.w500),
          ),
        ]),
      );
}

// ── Chart tab ─────────────────────────────────────────────────────────────────
/// What the set cost against what it sells for, and its own price over time
/// once there are two or more refreshes to draw.
class _ChartTab extends StatelessWidget {
  final LegoSet s;
  const _ChartTab({required this.s});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    if (s.ebaySealed == null && s.ebayOpen == null) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.show_chart_rounded, size: 44, color: bt.tx2),
        const SizedBox(height: BrikSpace.md),
        Text('No prices yet', style: BrikType.ui(size: 17, color: bt.tx,
            weight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('Tap Refresh eBay to load them.',
            style: BrikType.ui(size: 14, color: bt.tx2)),
      ]));
    }
    final prices = [
      if (s.paid != null) ('You paid', s.paid!, bt.tx),
      if (s.retail != null) ('Retail', s.retail!, bt.tx2),
      if (s.ebaySealed != null) ('Sealed on eBay', s.ebaySealed!, bt.sealed),
      if (s.ebayOpen != null) ('Opened on eBay', s.ebayOpen!, bt.opened),
    ];
    final top = prices.fold(0.0, (a, p) => p.$2 > a ? p.$2 : a);
    final history = [
      for (final p in s.status == 'sealed' ? s.phSealed : s.phOpen)
        if (p.avg != null) p,
    ];
    final title = BrikType.ui(size: 16, color: bt.tx, weight: FontWeight.w700);
    final small = BrikType.ui(size: 13, color: bt.tx2);
    String day(DateTime d) => '${d.month}/${d.day}/${d.year % 100}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(BrikSpace.lg, BrikSpace.lg,
          BrikSpace.lg, 100),
      children: [
        Text('Price comparison', style: title),
        const SizedBox(height: BrikSpace.sm),
        Container(
          padding: const EdgeInsets.fromLTRB(BrikSpace.lg, BrikSpace.lg,
              BrikSpace.lg, 2),
          decoration: bt.card(),
          child: Column(children: [
            for (final (label, value, color) in prices) ...[
              Row(children: [
                Expanded(child: Text(label, style: small)),
                Text(fmtMoney(value, cents: true),
                    style: BrikType.num(size: 15, color: bt.tx)),
              ]),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                    value: top == 0 ? 0 : value / top, minHeight: 8,
                    color: color, backgroundColor: bt.surface3),
              ),
              const SizedBox(height: 14),
            ],
          ]),
        ),
        const ConvertedNote(),
        const SizedBox(height: BrikSpace.xl),
        Text('${s.status == 'sealed' ? 'Sealed' : 'Opened'} price over time',
            style: title),
        const SizedBox(height: BrikSpace.sm),
        Container(
          padding: const EdgeInsets.all(BrikSpace.lg),
          decoration: bt.card(),
          child: history.length < 2
              ? Text('Each price refresh adds a point. '
                  'The line starts at two.', style: small)
              : Column(children: [
                  SizedBox(height: 120, width: double.infinity,
                      child: Sparkline([for (final p in history) p.avg!])),
                  const SizedBox(height: BrikSpace.sm),
                  Row(children: [
                    Expanded(child: Text(day(history.first.date),
                        style: small)),
                    Text(day(history.last.date), style: small),
                  ]),
                ]),
        ),
      ],
    );
  }
}

// ── Details tab ───────────────────────────────────────────────────────────────
class _DetailsTab extends StatefulWidget {
  final LegoSet s;
  final BrickSetExtras? extras;
  const _DetailsTab({required this.s, this.extras});
  @override State<_DetailsTab> createState() => _DetailsTabState();
}

class _DetailsTabState extends State<_DetailsTab> {
  late final TextEditingController _notes;
  // User's explicit language pick for the Instructions card, if they've
  // opened the picker -- null means "not chosen yet, default to the first
  // group". Kept separate from a derived/computed value since extras
  // (and therefore the available language groups) can arrive AFTER first
  // build, once the BrickSet fetch resolves -- see SetDetailScreen's
  // _loadExtras.
  String? _selectedLanguage;

  // Minifigs that come in this set, via Rebrickable's free per-set endpoint
  // (fetchSetMinifigs) -- same lazy-fetch-once-per-screen pattern
  // SetDetailScreen's own _loadExtras uses, just scoped to this widget
  // instead of threaded up through the parent, since nothing else on this
  // screen needs it.
  List<Map<String, dynamic>>? _setMinifigs;
  bool _minifigsRequested = false;
  static const _uuid = Uuid();

  void _loadMinifigs(String num) {
    if (_minifigsRequested) return;
    _minifigsRequested = true;
    Api.instance.fetchSetMinifigs(num).then((list) {
      if (mounted) setState(() => _setMinifigs = list);
    });
  }

  @override void initState() {
    super.initState();
    _notes = TextEditingController(text: widget.s.notes);
  }
  @override void dispose() { _notes.dispose(); super.dispose(); }

  /// Applied to the set as it is when saving, not as it was when the sheet
  /// opened: prices may have come in since.
  void _save(LegoSet Function(LegoSet) change) {
    if (mounted) context.read<CollectionProvider>().edit(widget.s.id, change);
  }

  // ── Edit: Condition (sealed/open) — tapping toggles + prompts extras ───────
  Future<void> _editCondition(LegoSet s) async {
    final newStatus = s.status == 'sealed' ? 'open' : 'sealed';
    if (newStatus == 'open') {
      final extras = await OpenExtrasSheet.show(context, s.openExtras);
      if (extras != null && mounted) {
        _save((s) => s.copyWith(status: 'open', openExtras: extras));
      }
    } else {
      _save((s) => s.copyWith(status: 'sealed', openExtras: const OpenExtras()));
    }
  }

  // ── Edit: Extras (box/manual) — only shown when open ───────────────────────
  Future<void> _editExtras(LegoSet s) async {
    final extras = await OpenExtrasSheet.show(context, s.openExtras);
    if (extras != null && mounted) {
      _save((s) => s.copyWith(openExtras: extras));
    }
  }

  // ── Edit: Qty owned ─────────────────────────────────────────────────────
  Future<void> _editQty(LegoSet s) async {
    final ctrl = TextEditingController(text: s.qty.toString());
    final bt = context.bt;
    final result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: bt.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: bt.cardBorder, width: BT.bw),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            left: 20, right: 20, top: 20,
          ),
          child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SheetHandle(),
            const SizedBox(height: 14),
            Text('Quantity owned', style: BT.display(size: 22, color: bt.tx)),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: bt.cardBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: bt.cardBorder, width: BT.bw),
              ),
              child: TextField(
                controller: ctrl,
                keyboardType: TextInputType.number,
                autofocus: true,
                style: BT.mono(size: 16, color: bt.tx),
                decoration: const InputDecoration(
                  border: kFieldBorder,
                  enabledBorder: kFieldBorder,
                  focusedBorder: kFieldBorder,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () {
                final n = int.tryParse(ctrl.text.trim());
                Navigator.pop(ctx, (n != null && n > 0) ? n : null);
              },
              child: const Text('Save'),
            ),
          ])),
        ),
      ),
    );
    if (result != null) _save((s) => s.copyWith(qty: result));
  }

  // ── Edit: Retail / Paid — shared price-field sheet ─────────────────────────
  Future<void> _editPrice(LegoSet s, {required bool isRetail}) async {
    final current = isRetail ? s.retail : s.paid;
    final ctrl = TextEditingController(
        text: moneyInput(current));
    final bt = context.bt;
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: bt.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: bt.cardBorder, width: BT.bw),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            left: 20, right: 20, top: 20,
          ),
          child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SheetHandle(),
            const SizedBox(height: 14),
            Text(isRetail ? 'MSRP / Retail price' : 'Price paid',
                style: BT.display(size: 22, color: bt.tx)),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: bt.cardBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: bt.cardBorder, width: BT.bw),
              ),
              child: TextField(
                controller: ctrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                style: BT.mono(size: 16, color: bt.tx),
                decoration: InputDecoration(
                  prefixText: moneySymbol,
                  prefixStyle: BT.mono(size: 16, color: bt.txMuted),
                  border: kFieldBorder,
                  enabledBorder: kFieldBorder,
                  focusedBorder: kFieldBorder,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx, ctrl.text.trim());
              },
              child: const Text('Save'),
            ),
          ])),
        ),
      ),
    );
    if (result == null) return; // closed without saving
    if (result.isEmpty) {
      _save((s) => s.copyWith(clearRetail: isRetail, clearPaid: !isRetail));
      return;
    }
    final v = parsePrice(result);
    if (v != null && result != moneyInput(current)) {
      final cur = CurrencyService.instance.current;
      _save((s) => isRetail ? s.copyWith(retail: v, retailIn: cur)
          : s.copyWith(paid: v, paidIn: cur));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bt     = context.bt;
    final s      = widget.s;
    final extras = widget.extras;
    _loadMinifigs(s.num);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 100),
      children: [
        _card(bt, [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(children: [
          InfoRow(label: 'Set number', value: s.num),
          InfoRow(label: 'Year',       value: s.year?.toString() ?? '—'),
          InfoRow(label: 'Pieces',     value: s.pieces?.toString() ?? '—'),
          InfoRow(label: 'Theme',
              value: s.theme?.split(' > ').first ?? '—'),
          InfoRow(label: 'Subtheme',   value: s.subtheme ?? '—'),
          ])),
        ]),
        const SizedBox(height: 12),

        // ── Rebrickable link -- always available, no fetch needed (the
        //    set number IS the identifier, see rebrickable_link.dart).
        _rebrickableCard(bt, s.num),
        const SizedBox(height: 12),

        // ── BrickSet community rating ────────────────────────────────────
        if (extras != null && extras.hasRating) ...[
          _ratingCard(bt, extras),
          const SizedBox(height: 12),
        ],

        // ── Editable rows ────────────────────────────────────────────────
        Text('TAP TO EDIT', style: BT.mono(size: 9, color: bt.tx3)),
        const SizedBox(height: 6),
        _editableCard(bt, [
          _editRow(bt,
            label: 'Condition',
            value: s.status == 'sealed' ? '📦 Sealed' : '🔓 Open',
            onTap: () => _editCondition(s),
          ),
          if (s.status == 'open')
            _editRow(bt,
              label: 'Extras',
              value: s.openExtras.label,
              onTap: () => _editExtras(s),
            ),
          _editRow(bt,
            label: 'Qty owned',
            value: s.qty.toString(),
            onTap: () => _editQty(s),
          ),
          _editRow(bt,
            label: 'MSRP / Retail',
            value: s.retail != null
                ? fmtMoney(s.retail!, cents: true) : 'Not set',
            onTap: () => _editPrice(s, isRetail: true),
          ),
          _editRow(bt,
            label: 'Price paid',
            value: s.paid != null
                ? fmtMoney(s.paid!, cents: true) : 'Not set',
            onTap: () => _editPrice(s, isRetail: false),
            isLast: true,
          ),
        ]),
        const SizedBox(height: 12),

        // Check Parts -- only meaningful for a set you've actually opened;
        // a sealed set has no "missing pieces" question to ask yet.
        if (s.status == 'open') ...[
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => PartsCheckerScreen(
                    initialNum: s.num, ownedSetName: s.name))),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: bt.cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: bt.cardBorder, width: BT.bw),
              ),
              child: Row(children: [
                const Text('🧩', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 12),
                Expanded(child: Text('Check for missing pieces',
                    style: BT.body(size: 14, color: bt.tx))),
                Icon(Icons.chevron_right, color: bt.txMuted, size: 18),
              ]),
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Purchase source
        GestureDetector(
          onTap: () async {
            final r =
                await PurchaseSourceSheet.show(context, s.purchaseSource);
            if (r != null) _save((s) => s.copyWith(purchaseSource: r));
          },
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: s.purchaseSource.earnsInsiderPoints
                  ? BT.c.tint(BT.c.primary) : bt.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: s.purchaseSource.earnsInsiderPoints
                    ? BT.c.primary : bt.cardBorder,
                width: BT.bw,
              ),
            ),
            child: Row(children: [
              Text(s.purchaseSource.emoji,
                  style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.purchaseSource.label, style: BT.body(size: 14, color: bt.tx)),
                if (s.purchaseSource.earnsInsiderPoints &&
                    (s.insiderPoints ?? 0) > 0)
                  Text(
                      '${fmtMoney(s.insiderPoints!, cents: true)} Insider points',
                      style: BT.mono(size: 9, color: BT.c.primary)),
              ])),
              Icon(Icons.chevron_right, color: bt.txMuted, size: 18),
            ]),
          ),
        ),
        const SizedBox(height: 12),

        // ── Instructions (BrickSet) ─────────────────────────────────────
        if (extras != null && extras.hasInstructions) ...[
          Text('Instructions', style: BT.mono(size: 9, color: bt.tx3)),
          const SizedBox(height: 6),
          _instructionsCard(bt, extras),
          const SizedBox(height: 12),
        ],

        // ── Minifigs in this set (Rebrickable) ───────────────────────────
        if (_setMinifigs != null && _setMinifigs!.isNotEmpty) ...[
          Text('Minifigs in this set', style: BT.mono(size: 9, color: bt.tx3)),
          const SizedBox(height: 6),
          _minifigsCard(bt, _setMinifigs!, s.num),
          const SizedBox(height: 12),
        ],



        // Notes
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Notes', style: BT.mono(size: 9, color: bt.tx3)),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: bt.cardBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: bt.cardBorder, width: BT.bw),
            ),
            child: TextField(
              controller: _notes,
              maxLines: 3,
              style: BT.mono(size: 13, color: bt.tx),
              decoration: InputDecoration(
                hintText: 'Add notes…',
                hintStyle: BT.mono(size: 13, color: bt.txMuted),
                border: kFieldBorder,
                enabledBorder: kFieldBorder,
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide:
                      BorderSide(color: BT.c.primary, width: BT.bw),
                ),
                fillColor: Colors.transparent,
                contentPadding: const EdgeInsets.all(12),
              ),
              onChanged: (v) => _save((s) => s.copyWith(notes: v)),
            ),
          ),
        ]),
      ],
    );
  }

  Widget _card(BrikStaxColors bt, List<Widget> rows) => Container(
    decoration: BoxDecoration(
      color: bt.cardBg,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: bt.cardBorder, width: BT.bw),
    ),
    child: Column(children: rows),
  );

  // Each row's quick-add icon calls MinifigService directly, no navigation
  // required for the common case -- the whole point of surfacing this here
  // rather than only reachable via the standalone MinifigLookupScreen (which
  // needs the exact Rebrickable fig-num typed in, not practical to expect a
  // user to know offhand). Rebrickable's per-set response nests the actual
  // minifig object under a "set" key (mirrors fetchSet's own set_num/
  // set_img_url/name field names, since it's the same minifig-as-a-"set"
  // representation Rebrickable uses everywhere in this API).
  Widget _minifigsCard(BrikStaxColors bt, List<Map<String, dynamic>> minifigs, String setNum) => _card(bt, [
    for (final entry in minifigs)
      Builder(builder: (context) {
        final fig    = entry['set_num'] as String? ?? '';
        final name   = entry['set_name'] as String? ?? fig;
        final image  = entry['set_img_url'] as String?;
        final qty    = entry['quantity'] as int? ?? 1;
        final parts  = entry['num_parts'] as int?;
        final svc    = context.watch<MinifigService>();
        final owned  = svc.contains(fig);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: bt.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: bt.cardBorder, width: BT.bw),
              ),
              clipBehavior: Clip.antiAlias,
              child: image != null
                  ? CachedNetworkImage(imageUrl: image, fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Icon(Icons.emoji_people, color: bt.txMuted, size: 16))
                  : Icon(Icons.emoji_people, color: bt.txMuted, size: 16),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: BT.body(size: 13, weight: FontWeight.w600, color: bt.tx),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(qty > 1 ? 'x$qty' : fig, style: BT.mono(size: 9, color: bt.tx3)),
            ])),
            if (owned)
              Icon(Icons.check_circle, color: BT.c.positive, size: 20)
            else
              GestureDetector(
                onTap: () => MinifigService.instance.add(Minifig(
                  id: _uuid.v4(),
                  figNum: fig,
                  name: name,
                  imageUrl: image,
                  numParts: parts,
                  fromSetNums: [setNum],
                  addedAt: DateTime.now(),
                )),
                child: Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    color: BT.c.primary,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: BT.c.hairline, width: BT.bw),
                  ),
                  child: Icon(Icons.add, color: BT.c.onPrimary, size: 16),
                ),
              ),
          ]),
        );
      }),
  ]);

  Widget _editableCard(BrikStaxColors bt, List<Widget> rows) => Container(
    decoration: BoxDecoration(
      color: bt.cardBg,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: bt.cardBorder, width: BT.bw),
    ),
    child: Column(children: rows),
  );

  Widget _editRow(
    BrikStaxColors bt, {
    required String label,
    required String value,
    required VoidCallback onTap,
    bool isLast = false,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            border: isLast
                ? null
                : Border(bottom: BorderSide(
                    color: bt.surface2, width: 1)),
          ),
          child: Row(children: [
            Text(label, style: BT.mono(size: 11, color: bt.tx3)),
            const Spacer(),
            Text(value, style: BT.body(size: 14, color: bt.tx)),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right, color: bt.txMuted, size: 16),
          ]),
        ),
      );

  // ── Rebrickable link card ─────────────────────────────────────────────────
  Widget _rebrickableCard(BrikStaxColors bt, String num) => GestureDetector(
    onTap: () => launchUrl(Uri.parse(rebrickableUrl(num)),
        mode: LaunchMode.externalApplication),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bt.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: bt.cardBorder, width: BT.bw),
      ),
      child: Row(children: [
        Text('View on Rebrickable', style: BT.mono(size: 11, color: bt.tx3)),
        const Spacer(),
        Icon(Icons.open_in_new, color: bt.txMuted, size: 14),
      ]),
    ),
  );

  // ── BrickSet rating card ────────────────────────────────────────────────
  Widget _ratingCard(BrikStaxColors bt, BrickSetExtras extras) => GestureDetector(
    onTap: extras.bricksetUrl != null
        ? () => launchUrl(Uri.parse(extras.bricksetUrl!),
            mode: LaunchMode.externalApplication)
        : null,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bt.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: bt.cardBorder, width: BT.bw),
      ),
      child: Row(children: [
        Text('BrickSet rating', style: BT.mono(size: 11, color: bt.tx3)),
        const Spacer(),
        _StarRating(rating: extras.rating!, count: extras.ratingCount),
        if (extras.bricksetUrl != null) ...[
          const SizedBox(width: 6),
          Icon(Icons.open_in_new, color: bt.txMuted, size: 14),
        ],
      ]),
    ),
  );

  // ── Instructions card ────────────────────────────────────────────────────
  // Grouped by language (best-effort, parsed from BrickSet's free-text
  // `description` field -- there's no dedicated language field in the API,
  // see _instructionLanguage) with a dropdown-style picker when a set has
  // more than one language available, which is the common case. A set
  // with only one language skips the picker entirely -- nothing to choose.
  Widget _instructionsCard(BrikStaxColors bt, BrickSetExtras extras) {
    final grouped = <String, List<BrickSetInstruction>>{};
    for (int i = 0; i < extras.instructions.length; i++) {
      final lang = _instructionLanguage(extras.instructions[i].description, i);
      grouped.putIfAbsent(lang, () => []).add(extras.instructions[i]);
    }
    // English first when present -- grouped.keys otherwise preserves
    // whatever arbitrary order BrickSet's API returned the entries in,
    // which also silently decided the default `selected` language below.
    final languages = grouped.keys.toList();
    if (languages.remove('English')) languages.insert(0, 'English');
    final selected = (_selectedLanguage != null && grouped.containsKey(_selectedLanguage))
        ? _selectedLanguage!
        : languages.first;
    final items = grouped[selected]!;

    return Container(
      decoration: BoxDecoration(
        color: bt.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: bt.cardBorder, width: BT.bw),
      ),
      child: Column(children: [
        if (languages.length > 1) ...[
          _languageDropdown(bt, languages, selected),
          Divider(height: 1, thickness: 1, color: bt.surface2),
        ],
        for (int i = 0; i < items.length; i++)
          _instructionRow(bt, items[i], isLast: i == items.length - 1),
      ]),
    );
  }

  Widget _languageDropdown(
      BrikStaxColors bt, List<String> languages, String selected) =>
      GestureDetector(
        onTap: () async {
          final picked = await _pickLanguage(languages, selected);
          if (picked != null && mounted) {
            setState(() => _selectedLanguage = picked);
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(children: [
            Icon(Icons.language, size: 16, color: BT.c.opened),
            const SizedBox(width: 10),
            Text('Language', style: BT.mono(size: 11, color: bt.tx3)),
            const SizedBox(width: 10),
            Expanded(child: Text(selected, textAlign: TextAlign.end,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: BT.body(size: 13, color: bt.tx))),
            const SizedBox(width: 6),
            Icon(Icons.unfold_more, color: bt.txMuted, size: 16),
          ]),
        ),
      );

  Future<String?> _pickLanguage(List<String> languages, String current) {
    final bt = context.bt;
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: bt.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: bt.cardBorder, width: BT.bw),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SheetHandle(),
            const SizedBox(height: 14),
            Text('Instructions language',
                style: BT.display(size: 22, color: bt.tx)),
            const SizedBox(height: 14),
            for (final lang in languages)
              GestureDetector(
                onTap: () => Navigator.pop(ctx, lang),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: lang == current ? BT.c.tint(BT.c.primary) : bt.cardBg,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: lang == current ? BT.c.primary : bt.cardBorder,
                      width: BT.bw,
                    ),
                  ),
                  child: Row(children: [
                    Expanded(child: Text(lang,
                        style: BT.body(size: 14, color: bt.tx))),
                    if (lang == current)
                      Icon(Icons.check, color: BT.c.onPrimary, size: 16),
                  ]),
                ),
              ),
          ])),
        ),
      ),
    );
  }

  Widget _instructionRow(BrikStaxColors bt, BrickSetInstruction instr,
          {required bool isLast}) =>
      GestureDetector(
        onTap: () =>
            launchUrl(Uri.parse(instr.url), mode: LaunchMode.externalApplication),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            border: isLast
                ? null
                : Border(bottom: BorderSide(color: bt.surface2, width: 1)),
          ),
          child: Row(children: [
            Icon(Icons.menu_book_outlined, size: 16, color: BT.c.opened),
            const SizedBox(width: 10),
            Expanded(child: Text(
                instr.description.isNotEmpty
                    ? instr.description
                    : 'Building instructions',
                style: BT.body(size: 13, color: bt.tx))),
            const SizedBox(width: 6),
            Icon(Icons.open_in_new, color: bt.txMuted, size: 15),
          ]),
        ),
      );
}

// ── Language detection for BrickSet instruction entries ────────────────────
// BrickSet's getInstructions2 response has no dedicated language field --
// language (when present at all) is folded into the free-text `description`
// (e.g. "English", "Building Instructions - Deutsch"). Best-effort substring
// match against known language names, falling back to the raw description
// (or a generic numbered label if that's empty too) so grouping never
// crashes or silently drops an entry just because its description doesn't
// look like any of these.
const _kInstructionLanguages = [
  'English', 'French', 'German', 'Dutch', 'Danish', 'Italian', 'Spanish',
  'Portuguese', 'Polish', 'Czech', 'Swedish', 'Norwegian', 'Finnish',
  'Japanese', 'Korean', 'Chinese', 'Russian', 'Hungarian', 'Greek',
  'Turkish', 'Arabic',
  // Native spellings BrickSet sometimes uses instead of the English name
  'Deutsch', 'Français', 'Español', 'Português', 'Italiano', 'Nederlands',
  'Polski', 'Svenska', 'Norsk', 'Suomi', 'Dansk',
];

String _instructionLanguage(String description, int index) {
  final lower = description.toLowerCase();
  for (final lang in _kInstructionLanguages) {
    if (lower.contains(lang.toLowerCase())) return lang;
  }
  final trimmed = description.trim();
  return trimmed.isNotEmpty ? trimmed : 'Instructions ${index + 1}';
}

// ── Star rating (BrickSet average, 0-5) ─────────────────────────────────────
class _StarRating extends StatelessWidget {
  final double rating;
  final int count;
  final double iconSize;
  const _StarRating({
    required this.rating,
    required this.count,
    this.iconSize = 15,
  });

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (int i = 0; i < 5; i++)
        Icon(
          rating - i >= 1
              ? Icons.star
              : rating - i >= 0.5
                  ? Icons.star_half
                  : Icons.star_border,
          size: iconSize,
          color: BT.c.primary,
        ),
      const SizedBox(width: 6),
      Text('${rating.toStringAsFixed(1)} ($count)',
          style: BT.mono(size: 10, color: bt.tx2)),
    ]);
  }
}
