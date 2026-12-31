// lib/screens/deal_history_screen.dart
//
// Full list of every live (non-expired) deal posted via Discord's /deal,
// /amazondeal, /ebaydeal commands -- until this screen existed, DealsService
// was only ever consumed by DealOfDayCard, which shows exactly one deal, so
// everything posted beyond the single most-recent one was live on the
// server but invisible anywhere in the app. This is that missing list.
//
// Always force-refreshes on open rather than trusting DealsService's 6h
// in-memory cache -- a "history" screen someone deliberately opened should
// show current state, not up to 6h stale.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/deals_service.dart';
import '../services/wishlist_service.dart';
import '../theme/app_theme.dart';
import '../theme/app_themes.dart';
import '../theme/tokens.dart';
import '../widgets/market.dart';
import '../widgets/set_image.dart';
import 'market_dashboard.dart' show MarketHeader;

class DealHistoryScreen extends StatefulWidget {
  const DealHistoryScreen({super.key});
  @override State<DealHistoryScreen> createState() => _State();
}

class _State extends State<DealHistoryScreen> {
  List<Deal>? _deals;
  String? _error;

  bool _showing = false;

  // The tab stays mounted once opened, so load on every visit to it.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Off while another tab is open.
    final showing = TickerMode.valuesOf(context).enabled;
    if (showing && !_showing) _load();
    _showing = showing;
  }

  Future<void> _load() async {
    if (_error != null) setState(() => _error = null);
    try {
      final deals = await DealsService.instance.fetch(force: true);
      if (mounted) setState(() => _deals = deals);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Widget _retry(BrikStaxColors bt) => Column(mainAxisSize: MainAxisSize.min,
      children: [
        _message(bt, Icons.cloud_off_rounded, 'Couldn\'t load deals',
            'Check your connection and try again.'),
        TextButton(onPressed: _load, child: Text('Try again',
            style: BrikType.ui(size: 14, color: bt.primary,
                weight: FontWeight.w600))),
      ]);

  // Still scrollable, so pull-to-refresh works with nothing to show.
  Widget _none(BrikStaxColors bt) => RefreshIndicator(
      onRefresh: _load,
      child: LayoutBuilder(builder: (_, c) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: c.maxHeight),
              child: Center(child: _message(bt, Icons.sell_outlined,
                  'No live deals right now',
                  'Pull down to check again.'))))));

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    // The Deals tab, or pushed from elsewhere with its own app bar.
    final asTab = !(ModalRoute.of(context)?.canPop ?? false);
    return Scaffold(
      backgroundColor: bt.surface,
      appBar: asTab ? null : AppBar(
        title: Text('Deal History', style: BT.display(size: 20, color: bt.tx)),
        backgroundColor: bt.surface,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: bt.tx),
            onPressed: _load,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          if (asTab)
            const Padding(
              padding: EdgeInsets.fromLTRB(BrikSpace.lg, BrikSpace.sm,
                  BrikSpace.lg, BrikSpace.xs),
              child: MarketHeader('Deals', settings: false),
            ),
          Expanded(child: _deals == null
            ? Center(child: _error != null
                ? (_retry(bt))
                : CircularProgressIndicator(color: BT.c.primary))
            : _deals!.isEmpty
                ? (_none(bt))
                : RefreshIndicator(
                    onRefresh: _load,
                    color: BT.c.primary,
                    child: ListenableBuilder(
                      listenable: WishlistService.instance,
                      builder: (_, __) {
                        final deals = Deal.wishedFirst(_deals!);
                        return ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          itemCount: deals.length,
                          itemBuilder: (_, i) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: MarketDealTile(deal: deals[i]),
                          ),
                        );
                      },
                    ),
                  )),
        ]),
      ),
    );
  }
}

Widget _message(BrikStaxColors bt, IconData icon, String title, String sub) =>
    Padding(
      padding: const EdgeInsets.all(BrikSpace.xl),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 40, color: bt.tx2),
        const SizedBox(height: BrikSpace.md),
        Text(title, style: BrikType.ui(size: 18, color: bt.tx,
            weight: FontWeight.w700)),
        const SizedBox(height: BrikSpace.xs),
        Text(sub, textAlign: TextAlign.center,
            style: BrikType.ui(size: 14, color: bt.tx2)),
      ]),
    );

String _date(DateTime d) => '${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][d.month - 1]} ${d.day}';

/// Concept 2 deal card.
class MarketDealTile extends StatelessWidget {
  final Deal deal;
  const MarketDealTile({super.key, required this.deal});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final off = deal.percentOff;
    final meta = [
      if (deal.setNum != null) deal.setNum!,
      if (deal.retailer != null) deal.retailer!,
    ].join(' · ');
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(BrikRadius.card),
        onTap: () => _open(deal),
        child: Ink(
          padding: const EdgeInsets.all(BrikSpace.md),
          decoration: bt.card(),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SetThumbWell(size: 72, child: SetImage(deal.imageUrl)),
            const SizedBox(width: BrikSpace.md),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (deal.onWishlist)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Row(children: [
                      Icon(Icons.favorite_rounded, size: 14,
                          color: bt.primary),
                      const SizedBox(width: BrikSpace.xs),
                      Flexible(child: Text('On your wishlist',
                          style: BrikType.ui(size: 12, color: bt.primary,
                              weight: FontWeight.w600))),
                    ]),
                  ),
                if (meta.isNotEmpty || deal.featured)
                  Row(children: [
                    Expanded(child: Text(meta, maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BrikType.num(size: 12, color: bt.tx2,
                            weight: FontWeight.w500))),
                    if (deal.featured)
                      Icon(Icons.star_rounded, size: 16, color: bt.primary),
                  ]),
                const SizedBox(height: 2),
                Text(deal.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: BrikType.ui(size: 15, color: bt.tx,
                        weight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(spacing: BrikSpace.sm, runSpacing: BrikSpace.xs,
                    crossAxisAlignment: WrapCrossAlignment.center, children: [
                  if (deal.dealPrice != null)
                    Text('\$${deal.dealPrice!.toStringAsFixed(2)}',
                        style: BrikType.num(size: 16, color: bt.tx,
                            weight: FontWeight.w700)),
                  if (deal.retailPrice != null && deal.dealPrice != null)
                    Text('\$${deal.retailPrice!.toStringAsFixed(2)}',
                        style: BrikType.num(size: 13, color: bt.tx2,
                            weight: FontWeight.w500)
                            .copyWith(decoration: TextDecoration.lineThrough)),
                  if (off != null && off > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: bt.pill(bt.positive, outlined: false),
                      child: Text(
                          '\$${deal.saved!.toStringAsFixed(2)} off ($off%)',
                          style: BrikType.num(size: 12, color: bt.positive)),
                    )
                  else if (off != null && off < 0)
                    const WarningChip('Above retail'),
                ]),
                if (deal.expires != null) ...[
                  const SizedBox(height: 4),
                  Text('Expires ${_date(deal.expires!)}',
                      style: BrikType.ui(size: 12, color: bt.tx2)),
                ],
              ],
            )),
            const SizedBox(width: BrikSpace.xs),
            Icon(Icons.open_in_new_rounded, size: 16, color: bt.tx2),
          ]),
        ),
      ),
    );
  }
}

Future<void> _open(Deal deal) async {
  final uri = Uri.tryParse(deal.url);
  if (uri != null && await canLaunchUrl(uri)) {
    launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
