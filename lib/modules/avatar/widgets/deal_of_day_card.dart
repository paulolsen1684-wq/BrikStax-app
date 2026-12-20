// lib/modules/avatar/widgets/deal_of_day_card.dart
//
// Dashboard card for the newest live deal, from the Worker. Renders nothing
// while loading or when there is none. The affiliate note must stay visible.
import 'package:flutter/material.dart';
import '../../../screens/deal_history_screen.dart' show MarketDealTile;
import '../../../services/deals_service.dart';
import '../../../theme/app_themes.dart';
import '../../../theme/tokens.dart';

class DealOfDayCard extends StatefulWidget {
  const DealOfDayCard({super.key});
  @override State<DealOfDayCard> createState() => _DealOfDayCardState();
}

class _DealOfDayCardState extends State<DealOfDayCard> {
  Deal? _deal;

  @override
  void initState() {
    super.initState();
    DealsService.instance.latest().then((d) {
      if (mounted) setState(() => _deal = d);
    });
  }

  @override
  Widget build(BuildContext context) {
    final deal = _deal;
    if (deal == null) return const SizedBox.shrink();
    final bt = context.bt;
    return Padding(
      padding: const EdgeInsets.only(bottom: BrikSpace.md),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Deal of the day', style: BrikType.ui(size: 15, color: bt.tx,
            weight: FontWeight.w700)),
        const SizedBox(height: BrikSpace.sm),
        MarketDealTile(deal: deal),
        const SizedBox(height: 6),
        Text('BrikStax may earn a commission from this link.',
            style: BrikType.ui(size: 12, color: bt.tx2)),
      ]),
    );
  }
}
