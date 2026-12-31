// lib/screens/market_dashboard.dart — Concept 2 Dashboard (2026-12-17).
//
// Mockup: docs/redesign/concept2_dashboard.webp.
//
// Deliberate departures from the mockup, because the data doesn't exist yet
// (don't fake it):
//  * No "Level 14" / "Den Level 12" -- there is no level system. The header
//    pill shows Briks + streak only.
//  * Hero delta is gain vs. what you paid, not "last 30 days": there is no
//    portfolio-level history. The hero sparkline is rebuilt from each set's
//    own local eBay price points (phSealed/phOpen) plus addedAt, so it's
//    real, just coarse until more refreshes accumulate.
//  * Market Movers ranks by each set's own price trend (LegoSet.trendPct)
//    when there's history, falling back to ROI-vs-paid.
//  * No eBay freshness banner -- the app doesn't get the server cache's
//    age, only each set's own ebayFetchedAt.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/lego_set.dart';
import '../modules/avatar/avatar_module.dart';
import '../modules/avatar/data/backgrounds_art.dart' as bg_art;
import '../modules/avatar/services/daily_five_service.dart';
import '../modules/avatar/widgets/brick_den.dart';
import '../modules/avatar/widgets/daily_five_screen.dart';
import '../modules/avatar/widgets/deal_of_day_card.dart';
import '../modules/avatar/widgets/near_miss_card.dart';
import '../modules/avatar/widgets/hidden_themes_screen.dart';
import '../providers/collection.dart';
import '../services/first_steps_service.dart';
import '../theme/app_themes.dart';
import '../theme/tokens.dart';
import '../widgets/market.dart';
import '../widgets/news_feed.dart';
import '../widgets/set_image.dart';
import '../widgets/share/brand_mark.dart';
import '../widgets/whats_new_banner.dart';
import 'add_set.dart';
import 'login_event_screen.dart';
import 'market_shell.dart';
import 'parts_checker_screen.dart';
import 'pick_look_screen.dart';
import 'scanner.dart';
import 'set_detail.dart';
import 'set_lookup_screen.dart';
import 'settings.dart';
import '../utils/money.dart';

void _push(BuildContext context, Widget screen) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

void _openDen(BuildContext context) {
  if (!MarketShell.go(context, MarketTab.den)) {
    _push(context, const BrickDenScreen());
  }
}

/// SettingsScreen is a bare scroll view (it was a tab body), so it needs a
/// Scaffold of its own when pushed.
class _SettingsRoute extends StatelessWidget {
  const _SettingsRoute();

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: context.bt.surface, 
      // Keeps the list from scrolling up behind the clock.
      body: const SafeArea(bottom: false, child: SettingsScreen()));
}

class MarketDashboard extends StatelessWidget {
  const MarketDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Consumer<CollectionProvider>(builder: (_, col, __) {
      if (col.loading) {
        return Center(child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation(bt.primary)));
      }
      const gap = SizedBox(height: BrikSpace.md);
      return ColoredBox(
        color: bt.surface,
        child: RewardPopupHost(
          child: SafeArea(
            bottom: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  BrikSpace.lg, BrikSpace.sm, BrikSpace.lg, 96),
              children: [
                const MarketHeader('BrikStax'),
                const SizedBox(height: BrikSpace.lg),
                const LoginEventBanner(),
                const WhatsNewBanner(),
                ListenableBuilder(
                    listenable: FirstStepsService.instance,
                    builder: (_, __) {
                  final steps = FirstStepsService.instance.visible;
                  if (col.count == 0 && !steps) return const _EmptyState();
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                    _PortfolioCard(col: col),
                    gap,
                    if (steps) ...[FirstStepsCard(col: col), gap],
                    const _QuickActions(),
                    if (col.count > 0) ...[
                      const SizedBox(height: BrikSpace.xl),
                      _MarketMovers(col: col),
                    ],
                  ]);
                }),
                gap,
                // Claiming the daily brick is one of the five tasks.
                ListenableBuilder(listenable: LootService.instance,
                    // Not const: a const card would never redraw.
                    // ignore: prefer_const_constructors
                    builder: (_, __) => _DailyFiveCard()),
                gap,
                const _DenTeaser(),
                gap,
                const NearMissCard(),
                const SizedBox(height: BrikSpace.xl),
                const MarketSectionHeader('Discover'),
                const SizedBox(height: BrikSpace.sm),
                const DealOfDayCard(),
                MarketLinkCard(emoji: '🗝️', title: 'Hidden Themes',
                    subtitle: 'Complete themes to unlock secret rewards',
                    open: (_) => const HiddenThemesScreen()),
                gap,
                MarketLinkCard(emoji: '🧩', title: 'Parts Checker',
                    subtitle: 'Check a used set for missing pieces',
                    open: (_) => const PartsCheckerScreen()),
                const SizedBox(height: BrikSpace.xl),
                const NewsFeed(),
              ],
            ),
          ),
        ),
      );
    });
  }
}

// ── Header: wordmark + Briks/streak pill ──────────────────────────────────────
/// Shared by the Concept 2 tabs; [title] is the screen name.
class MarketHeader extends StatelessWidget {
  final String title;
  final bool settings; // show the gear (Tools has no tab of its own)
  const MarketHeader(this.title, {super.key, this.settings = true});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return ListenableBuilder(
      listenable: Listenable.merge(
          [LootService.instance, AchievementService.instance]),
      builder: (_, __) {
        final loot = LootService.instance;
        final streak = loot.streak;
        return Row(children: [
          BrikStaxMark(size: 27, color: bt.primary, accent: bt.positive),
          const SizedBox(width: BrikSpace.sm),
          Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: BrikType.ui(size: 22, color: bt.tx,
                  weight: FontWeight.w800))),
          Semantics(
            button: true,
            label: streak.canClaim ? 'Claim your daily brick' : 'Open the Den',
            child: Stack(clipBehavior: Clip.none, children: [
              HeaderPill(
                // Cropped to the face: the whole figure is unreadable at 20px.
                leading: ClipRect(child: OverflowBox(
                    maxWidth: 64, maxHeight: 64,
                    alignment: const Alignment(-.32, -.5),
                    child: SizedBox.square(dimension: 64, child: AvatarWidget(
                        state: AchievementService.instance.state,
                        size: 64, showBackground: false,
                        showGroundAccessory: false)))),
                parts: [
                  '${fmtCount(loot.briks)} Briks',
                  '${LootService.daysInARow(streak, DateTime.now())}🔥',
                ],
                onTap: () => streak.canClaim
                    ? _push(context, const MarketDailyReward())
                    : _openDen(context),
              ),
              // Unclaimed daily brick: a gold dot instead of a whole card.
              if (streak.canClaim)
                Positioned(right: -2, top: -2, child: Container(
                  width: 10, height: 10,
                  decoration: BoxDecoration(color: bt.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: bt.surface, width: 2)),
                )),
            ]),
          ),
          if (settings)
            IconButton(
              tooltip: 'Settings & tools',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 40, height: 48),
              alignment: Alignment.centerRight,
              icon: Icon(Icons.settings_outlined, color: bt.tx2, size: 24),
              onPressed: () => _push(context, const _SettingsRoute()),
            ),
        ]);
      },
    );
  }
}

// ── Hero portfolio card ───────────────────────────────────────────────────────
class _PortfolioCard extends StatelessWidget {
  final CollectionProvider col;
  const _PortfolioCard({required this.col});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final market = col.totalMarket;
    final gained = gainOf(col.sets);
    final gain = gained?.amount ?? 0, pct = gained?.percent;

    double valueOf(String status) => col.sets
        .where((s) => s.status == status)
        .fold(0.0, (a, s) => a + (s.ebayAvg ?? 0) * s.qty);
    final sealedV = valueOf('sealed'), openV = valueOf('open');
    final splitTotal = sealedV + openV;
    final sealedN = col.sealedCount, openN = col.count - col.sealedCount;
    final series = _portfolioSeries(col.sets);

    return Container(
      padding: const EdgeInsets.all(BrikSpace.lg),
      decoration: bt.card(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('PORTFOLIO MARKET VALUE', style: BrikType.overline(color: bt.tx2)),
        const SizedBox(height: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
            FittedBox(
              fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
              child: Text(fmtMoney(market, cents: true),
                  style: BrikType.num(size: 32, color: bt.tx,
                      weight: FontWeight.w700)),
            ),
            const SizedBox(height: 4),
            if (col.pricing)
              Text('Checking eBay prices…',
                  style: BrikType.ui(size: 13, color: bt.tx2))
            else if (pct != null)
              Text.rich(TextSpan(children: [
                TextSpan(
                  text: '${gain >= 0 ? '+' : ''}${pct.toStringAsFixed(1)}% '
                      '(${gain >= 0 ? '+' : '-'}${fmtMoney(gain.abs())})',
                  style: BrikType.num(size: 14, color: bt.delta(gain),
                      weight: FontWeight.w500),
                ),
                TextSpan(text: ' · vs. what you paid',
                    style: BrikType.ui(size: 13, color: bt.tx2)),
              ])),
          ])),
          if (series.length >= 2) ...[
            const SizedBox(width: BrikSpace.md),
            SizedBox(width: 112, height: 52,
                child: Sparkline(series)),
          ],
        ]),
        if (splitTotal > 0) ...[
          const SizedBox(height: BrikSpace.lg),
          Row(children: [
            Expanded(child: _SplitCell(label: 'Sealed', count: sealedN,
                value: sealedV, share: sealedV / splitTotal)),
            const SizedBox(width: BrikSpace.md),
            Expanded(child: _SplitCell(label: 'Opened', count: openN,
                value: openV, share: openV / splitTotal)),
          ]),
        ],
        if (col.totalInsider > 0) ...[
          const SizedBox(height: BrikSpace.md),
          Row(children: [
            Expanded(child: Text('LEGO Insiders points earned',
                style: BrikType.ui(size: 13, color: bt.tx2))),
            Text('worth ${fmtMoney(col.totalInsider, cents: true)}',
                style: BrikType.num(size: 13, color: bt.tx)),
          ]),
        ],
      ]),
    );
  }

  /// Weekly portfolio value over the last 12 weeks from each set's own
  /// local price points. A set counts from its addedAt; before its first
  /// price point it uses that first point (best available), and sets with
  /// no history use their current ebayAvg throughout.
  static List<double> _portfolioSeries(List<LegoSet> sets) {
    final hasHistory = sets.any((s) =>
        (s.status == 'sealed' ? s.phSealed : s.phOpen).length >= 2);
    if (!hasHistory) return const [];
    final now = DateTime.now();
    final out = <double>[];
    for (var w = 11; w >= 0; w--) {
      final at = now.subtract(Duration(days: w * 7));
      var total = 0.0;
      for (final s in sets) {
        if (s.addedAt.isAfter(at)) continue;
        final ph = s.status == 'sealed' ? s.phSealed : s.phOpen;
        double? v;
        for (final p in ph) {
          if (p.date.isAfter(at)) break;
          v = p.avg ?? v;
        }
        v ??= ph.isNotEmpty ? ph.first.avg : null;
        total += (v ?? s.ebayAvg ?? 0) * s.qty;
      }
      out.add(total);
    }
    return out;
  }
}

class _SplitCell extends StatelessWidget {
  final String label;
  final int count;
  final double value, share;
  const _SplitCell({required this.label, required this.count,
      required this.value, required this.share});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Container(
      padding: const EdgeInsets.all(BrikSpace.md),
      decoration: bt.inset(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Share sits on the label row: beside the amount it squeezed values
        // of $1,000+ into an ellipsis.
        Row(children: [
          Expanded(child: Text('$label:',
              style: BrikType.ui(size: 13, color: bt.tx2))),
          Text('${(share * 100).round()}%',
              style: BrikType.num(size: 12, color: bt.tx2,
                  weight: FontWeight.w500)),
        ]),
        const SizedBox(height: 2),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
            child: Text('$count ${count == 1 ? 'Set' : 'Sets'} · ${fmtMoney(value)}',
                maxLines: 1, style: BrikType.num(size: 14, color: bt.tx))),
        const SizedBox(height: BrikSpace.sm),
        RatioBar(share),
      ]),
    );
  }
}

// ── Quick actions ─────────────────────────────────────────────────────────────
class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: QuickActionTile(
            icon: Icons.qr_code_scanner_rounded, label: 'Scan Barcode',
            onTap: () => _push(context, const ScannerScreen()))),
        const SizedBox(width: BrikSpace.md),
        Expanded(child: QuickActionTile(
            icon: Icons.add_circle_outline_rounded, label: 'Add Set #',
            onTap: () => _push(context, const AddSetScreen()))),
        const SizedBox(width: BrikSpace.md),
        Expanded(child: QuickActionTile(
            icon: Icons.search_rounded, label: 'Quick Search',
            onTap: () => _push(context, const SetLookupScreen()))),
      ]);
}

// ── Market movers carousel ────────────────────────────────────────────────────
class _MarketMovers extends StatelessWidget {
  final CollectionProvider col;
  const _MarketMovers({required this.col});

  @override
  Widget build(BuildContext context) {
    final trending = col.sets.where((s) => s.trendPct != null).toList()
      ..sort((a, b) => b.trendPct!.abs().compareTo(a.trendPct!.abs()));
    final useTrend = trending.isNotEmpty;
    final movers = useTrend ? trending.take(8).toList() : col.topGainers;
    if (movers.isEmpty) return const SizedBox.shrink();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const MarketSectionHeader('Market Movers'),
      const SizedBox(height: BrikSpace.xs),
      SizedBox(
        // Grows with the phone's text size.
        height: 34 + 62 * MediaQuery.textScalerOf(context).scale(14) / 14,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          itemCount: movers.length,
          separatorBuilder: (_, __) => const SizedBox(width: BrikSpace.md),
          itemBuilder: (_, i) => _MoverCard(
              set: movers[i],
              pct: useTrend ? movers[i].trendPct! : movers[i].roi!),
        ),
      ),
    ]);
  }
}

class _MoverCard extends StatelessWidget {
  final LegoSet set;
  final double pct;
  const _MoverCard({required this.set, required this.pct});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final price = set.ebayAvg;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(BrikRadius.card),
        onTap: () => _push(context, SetDetailScreen(setId: set.id)),
        child: Ink(
          width: 300,
          padding: const EdgeInsets.all(BrikSpace.md),
          decoration: bt.card(),
          child: Row(children: [
            SetThumbWell(size: 68, child: SetImage(set.imageUrl)),
            const SizedBox(width: BrikSpace.md),
            Expanded(child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(set.num, style: BrikType.num(size: 14, color: bt.tx,
                    weight: FontWeight.w700)),
                Text(set.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: BrikType.ui(size: 14, color: bt.tx)),
                const SizedBox(height: 4),
                FittedBox(fit: BoxFit.scaleDown, child: Row(children: [
                  if (price != null) ...[
                    Text(fmtMoney(price, cents: true),
                        style: BrikType.num(size: 14, color: bt.tx,
                            weight: FontWeight.w700)),
                    const SizedBox(width: 6),
                  ],
                  DeltaPill(pct),
                ])),
              ],
            )),
          ]),
        ),
      ),
    );
  }
}

// ── Daily Five (compact) ──────────────────────────────────────────────────────
class _DailyFiveCard extends StatefulWidget {
  const _DailyFiveCard();
  @override State<_DailyFiveCard> createState() => _DailyFiveCardState();
}

class _DailyFiveCardState extends State<_DailyFiveCard> {
  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final svc = DailyFiveService.instance;
    final done = svc.completedCount, total = DailyTask.values.length;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(BrikRadius.card),
        // DailyFiveService isn't a Listenable: refresh on return.
        onTap: () async {
          await Navigator.push(context, MaterialPageRoute(
              builder: (_) => const DailyFiveScreen()));
          if (mounted) setState(() {});
        },
        child: Ink(
          padding: const EdgeInsets.all(BrikSpace.lg),
          decoration: bt.card(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            Row(children: [
              Icon(Icons.event_note_outlined, size: 20, color: bt.primary),
              const SizedBox(width: BrikSpace.sm),
              Expanded(child: Text('Daily Five Tasks',
                  style: BrikType.ui(size: 16, color: bt.tx,
                      weight: FontWeight.w700))),
              if (svc.bonusAvailable)
                Text('Bonus ready', style: BrikType.ui(size: 13,
                    color: bt.primary, weight: FontWeight.w600)),
            ]),
            const SizedBox(height: BrikSpace.md),
            RatioBar(done / total),
            const SizedBox(height: BrikSpace.sm),
            Text('$done of $total done',
                style: BrikType.num(size: 13, color: bt.tx2,
                    weight: FontWeight.w500)),
          ]),
        ),
      ),
    );
  }
}

// ── Den teaser ────────────────────────────────────────────────────────────────
class _DenTeaser extends StatelessWidget {
  const _DenTeaser();

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return ListenableBuilder(
      listenable: AchievementService.instance,
      builder: (_, __) {
        final state = AchievementService.instance.state;
        final denAsset = bg_art.denImageAsset(state.backgroundId);
        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(BrikRadius.card),
            onTap: () => _openDen(context),
            child: Ink(
              height: 112,
              decoration: bt.card(),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(BrikRadius.card - 1),
                child: Stack(children: [
                  // Right half: the real Den + avatar, faded in from the left.
                  Positioned(top: 0, bottom: 0, right: 0, width: 200,
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (r) => const LinearGradient(
                        colors: [Colors.transparent, Colors.black],
                        stops: [0, .45],
                      ).createShader(r),
                      child: Stack(fit: StackFit.expand, children: [
                        if (denAsset != null)
                          Image.asset(denAsset, fit: BoxFit.cover),
                        Align(
                          alignment: const Alignment(.35, 1),
                          child: AvatarWidget(state: state, size: 104,
                              showBackground: denAsset == null,
                              showGroundAccessory: false),
                        ),
                      ]),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(BrikSpace.lg),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('The Den', style: BrikType.ui(size: 18,
                            color: bt.tx, weight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text('Visit Room', style: BrikType.ui(size: 15,
                            color: bt.primary, weight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return Container(
      padding: const EdgeInsets.all(BrikSpace.xl),
      decoration: bt.card(),
      child: Column(children: [
        Icon(Icons.inventory_2_outlined, size: 40, color: bt.primary),
        const SizedBox(height: BrikSpace.md),
        Text('Start your collection', style: BrikType.ui(size: 20,
            color: bt.tx, weight: FontWeight.w700)),
        const SizedBox(height: BrikSpace.xs),
        Text('Scan a barcode or add a set number to see its market value.',
            textAlign: TextAlign.center,
            style: BrikType.ui(size: 14, color: bt.tx2)),
        const SizedBox(height: BrikSpace.lg),
        const _QuickActions(),
      ]),
    );
  }
}

// ── First steps (new players) ─────────────────────────────────────────────────
class FirstStepsCard extends StatelessWidget {
  final CollectionProvider col;
  const FirstStepsCard({super.key, required this.col});

  void _open(BuildContext context, FirstStep step) {
    if (step == FirstStep.seeWorth && col.count > 0) {
      final s = col.sets.first;
      col.fetchPrice(s.id); // again, if it failed when the set was added
      return _push(context, SetDetailScreen(setId: s.id));
    }
    _push(context, switch (step) {
      FirstStep.addSet || FirstStep.seeWorth => const AddSetScreen(),
      FirstStep.pickLook => const PickLookScreen(),
      FirstStep.claimReward => const MarketDailyReward(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final svc = FirstStepsService.instance;
    final next = svc.next;
    const total = FirstStep.values;
    return Container(
      padding: const EdgeInsets.fromLTRB(BrikSpace.lg, BrikSpace.sm,
          BrikSpace.lg, BrikSpace.lg),
      decoration: bt.card(),
      child: Material(type: MaterialType.transparency, child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text.rich(TextSpan(
            text: 'First steps ',
            style: BrikType.ui(size: 16, color: bt.tx,
                weight: FontWeight.w700),
            children: [TextSpan(text: '${svc.doneCount} of ${total.length}',
                style: BrikType.num(size: 13, color: bt.tx2))],
          ))),
          if (next == null)
            const SizedBox(height: 48)
          else
            TextButton(onPressed: svc.hide,
                style: TextButton.styleFrom(padding: EdgeInsets.zero,
                    alignment: Alignment.centerRight),
                child: Text('Hide',
                style: BrikType.ui(size: 13, color: bt.tx2))),
        ]),
        for (final step in total) ...[
          if (step != total.first) Divider(height: 1, color: bt.cardBorder),
          _row(context, bt, step, svc.isDone(step)),
        ],
        const SizedBox(height: BrikSpace.md),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: bt.primary, foregroundColor: bt.onPrimary,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(BrikRadius.control))),
          onPressed: next == null ? svc.hide : () => _open(context, next),
          child: Text(next?.label ?? 'Done', style: BrikType.ui(size: 15,
              color: bt.onPrimary, weight: FontWeight.w700)),
        ),
      ])),
    );
  }

  Widget _row(BuildContext context, BrikStaxColors bt, FirstStep step,
      bool done) => Semantics(
    checked: done,
    child: InkWell(
      onTap: done ? null : () => _open(context, step),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          Icon(done ? Icons.check_circle_rounded : Icons.circle_outlined,
              size: 24, color: done ? bt.positive : bt.tx3),
          const SizedBox(width: BrikSpace.md),
          Expanded(child: Text(step.label, style: BrikType.ui(size: 15,
              color: done ? bt.tx2 : bt.tx, weight: FontWeight.w600))),
          Text('+${FirstStepsService.briksPerStep}', style: BrikType.num(
              size: 14, color: done ? bt.tx3 : bt.primary,
              weight: FontWeight.w700)),
        ]),
      ),
    ),
  );
}
