// lib/screens/login_event_screen.dart — log-in event banner and screen
// (2026-12-19, mockup: docs/redesign/event_mockups.png).
//
// Used on every theme: colors all come from context.bt. Rules and progress
// live in services/login_event_service.dart. Winning the item reuses the
// daily brick's reveal.
import 'package:flutter/material.dart';
import '../modules/avatar/data/background_cosmetics.dart';
import '../modules/avatar/data/backgrounds_art.dart' show denImageAsset;
import '../modules/avatar/widgets/market_rewards.dart';
import '../services/login_event_service.dart';
import '../theme/app_themes.dart';
import '../theme/tokens.dart';
import '../utils/haptics.dart';
import '../widgets/brik_icon.dart';

Color _accent(BrikStaxColors bt) =>
    bt.isDark ? const Color(0xFFA78BFA) : const Color(0xFF6D4AD8);

String _days(int n) => '$n ${n == 1 ? 'day' : 'days'}';
String _left(int n) => n <= 1 ? 'Last day' : '${_days(n)} left';

const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December'];

// ── Dashboard banner ──────────────────────────────────────────────────────────

/// Renders nothing (and takes no space) when no event is running.
class LoginEventBanner extends StatefulWidget {
  final EdgeInsets margin;
  const LoginEventBanner({super.key,
      this.margin = const EdgeInsets.only(bottom: BrikSpace.md)});
  @override State<LoginEventBanner> createState() => _LoginEventBannerState();
}

class _LoginEventBannerState extends State<LoginEventBanner>
    with WidgetsBindingObserver {
  final _svc = LoginEventService.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // The app is often left open overnight: a new day means a new gift.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    setState(() {});
    _svc.refresh();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _svc,
        builder: (context, _) {
          final e = _svc.active;
          return e == null ? const SizedBox.shrink() : _card(context, e);
        },
      );

  Widget _card(BuildContext context, LoginEvent e) {
    final bt = context.bt, accent = _accent(context.bt);
    final ready = _svc.giftReady(e), left = _svc.daysLeft(e);
    final room = backgroundCosmeticsById.containsKey(e.prizeId)
        ? denImageAsset(e.prizeId) : null;
    final more = e.daysNeeded - _svc.collected(e);
    return Padding(
      padding: widget.margin,
      child: Semantics(button: true, child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(BrikRadius.card),
          onTap: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => LoginEventScreen(event: e))),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(BrikRadius.card),
              border: Border.all(color: accent.withValues(alpha: .45)),
              gradient: RadialGradient(
                center: const Alignment(.65, 0), radius: 1.6,
                colors: [Color.lerp(bt.cardBg, accent, .34)!,
                    Color.lerp(bt.cardBg, accent, .1)!, bt.cardBg],
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(BrikRadius.card),
              child: Stack(children: [
                Positioned(right: 0, top: 0, bottom: 0, width: 132,
                  child: room != null
                      ? ShaderMask(
                          blendMode: BlendMode.dstIn,
                          shaderCallback: (r) => const LinearGradient(
                            colors: [Colors.transparent, Colors.black],
                            stops: [0, .6],
                          ).createShader(r),
                          child: Image.asset(room, fit: BoxFit.cover))
                      : OverflowBox(
                          minHeight: 0, maxHeight: 210,
                          alignment: Alignment.topCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: RewardFigure(e.prizeId, height: 206),
                          )),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(BrikSpace.lg, BrikSpace.lg,
                      136, BrikSpace.lg),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(_left(left), style: BrikType.num(size: 13,
                        color: accent, weight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(e.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: BrikType.ui(size: 19, color: bt.tx,
                            weight: FontWeight.w800, height: 1.2)),
                    const SizedBox(height: 4),
                    Text(
                        _svc.hasPrize(e) ? 'You earned the ${e.prizeName}.'
                            : _svc.slack(e) < 0 ? 'A gift every day.'
                            : 'Log in $more ${_svc.collected(e) > 0 ? 'more ' : ''}'
                                '${more == 1 ? 'day' : 'days'} to keep the ${e.prizeName}.',
                        style: BrikType.num(size: 14, color: bt.tx2,
                            weight: FontWeight.w500)),
                    const SizedBox(height: BrikSpace.md),
                    Text(ready ? 'Today\'s gift is ready'
                            : left > 1 ? 'Next gift tomorrow'
                            : 'That was the last gift',
                        style: BrikType.ui(size: 14,
                            color: !ready ? bt.tx2
                                : bt.isDark ? bt.primary : accent,
                            weight: FontWeight.w700)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      )),
    );
  }
}

// ── Event screen ──────────────────────────────────────────────────────────────

class LoginEventScreen extends StatefulWidget {
  final LoginEvent event;
  const LoginEventScreen({super.key, required this.event});
  @override State<LoginEventScreen> createState() => _LoginEventScreenState();
}

class _LoginEventScreenState extends State<LoginEventScreen> {
  final _svc = LoginEventService.instance;
  bool _busy = false;
  int? _got; // Briks from the gift just opened

  Future<void> _open() async {
    if (_busy) return;
    final e = widget.event;
    BrikHaptics.medium();
    setState(() => _busy = true);
    final gift = await _svc.claim(e);
    if (!mounted) return;
    setState(() { _busy = false; _got = gift?.briks; });
    if (gift == null || !gift.wonPrize) return;
    await MarketReveal.show(context, e.prizeId, reason: '${e.title} reward',
        tag: 'Event exclusive', wasDupe: gift.prizeWasOwned,
        briksEarned: gift.prizeBriks);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt, accent = _accent(context.bt), e = widget.event;
    return ListenableBuilder(listenable: _svc, builder: (context, _) {
      final left = _svc.daysLeft(e), over = left < 1;
      final ready = !over && _svc.giftReady(e);
      return Scaffold(
        backgroundColor: bt.surface,
        body: DecoratedBox(
          decoration: BoxDecoration(gradient: RadialGradient(
            center: const Alignment(0, -.45), radius: .95,
            colors: [Color.lerp(bt.surface, accent, .36)!,
                Color.lerp(bt.surface, accent, .13)!, bt.surface],
            stops: const [0, .5, 1],
          )),
          child: SafeArea(child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, BrikSpace.lg, 0),
              child: Row(children: [
                IconButton(tooltip: 'Back',
                    icon: Icon(Icons.arrow_back_rounded, color: bt.tx),
                    onPressed: () => Navigator.maybePop(context)),
                Expanded(child: Text(e.title, maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BrikType.ui(size: 20, color: bt.tx,
                        weight: FontWeight.w700))),
                const SizedBox(width: BrikSpace.sm),
                Text(over ? 'Ended' : _left(left), style: BrikType.num(
                    size: 14, color: accent)),
              ]),
            ),
            Expanded(child: LayoutBuilder(builder: (context, box) =>
                SingleChildScrollView(child: Center(child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(BrikSpace.lg, BrikSpace.sm,
                    BrikSpace.lg, BrikSpace.lg),
                child: Column(children: [
                  // Whatever the cards below don't need, within reason.
                  SizedBox(height: (box.maxHeight - 390).clamp(200.0, 360.0),
                      child: RewardStage(e.prizeId, color: accent)),
                  const SizedBox(height: BrikSpace.sm),
                  Text(e.prizeName, textAlign: TextAlign.center,
                      style: BrikType.ui(size: 25, color: bt.tx,
                          weight: FontWeight.w800, height: 1.15)
                          .copyWith(letterSpacing: -.4)),
                  const SizedBox(height: BrikSpace.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: bt.pill(accent),
                    child: Text('Event exclusive', style: BrikType.ui(size: 12,
                        color: accent, weight: FontWeight.w700)),
                  ),
                  const SizedBox(height: BrikSpace.lg),
                  _progress(bt, accent, over),
                  const SizedBox(height: BrikSpace.lg),
                  RewardButton(
                      ready || _busy ? 'Open today\'s gift'
                          : over ? 'This event has ended'
                          : left > 1 ? 'Come back tomorrow'
                          : 'That was the last gift',
                      ready && !_busy ? _open : null),
                  const SizedBox(height: BrikSpace.md),
                  if (_got case final n? when n > 0)
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const BrikIcon(size: 18, animated: false),
                      const SizedBox(width: 6),
                      Text('+$n ${n == 1 ? 'Brik' : 'Briks'}',
                          style: BrikType.num(size: 15, color: bt.tx,
                              weight: FontWeight.w700)),
                    ])
                  else if (!over)
                    Text('A new gift every day until '
                        '${_months[e.end.month - 1]} ${e.end.day}',
                        textAlign: TextAlign.center,
                        style: BrikType.num(size: 14, color: bt.tx2,
                            weight: FontWeight.w500)),
                ]),
              ),
            ))))),
          ])),
        ),
      );
    });
  }

  Widget _progress(BrikStaxColors bt, Color accent, bool over) {
    final e = widget.event, got = _svc.collected(e), slack = _svc.slack(e);
    final won = _svc.hasPrize(e);
    return Container(
      padding: const EdgeInsets.all(BrikSpace.lg),
      decoration: bt.card(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(won ? 'Prize earned'
                  : '$got of ${_days(e.daysNeeded)} collected',
              style: BrikType.num(size: 15, color: bt.tx,
                  weight: FontWeight.w700))),
          const SizedBox(width: BrikSpace.sm),
          if (!won && !over)
            Flexible(child: Align(alignment: Alignment.centerRight,
                child: FittedBox(fit: BoxFit.scaleDown, child: Text(
                    slack < 0 ? 'Not enough days left'
                        : slack == 0 ? 'Don\'t miss a day'
                        : 'You can miss $slack',
                    style: BrikType.num(size: 13, color: bt.tx2,
                        weight: FontWeight.w500))))),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
              value: (got / e.daysNeeded).clamp(0.0, 1.0), minHeight: 8,
              color: accent, backgroundColor: bt.surface3),
        ),
        for (var row = 0; row < e.length; row += 7) ...[
          const SizedBox(height: BrikSpace.lg),
          Row(children: [
            for (var i = row; i < row + 7; i++)
              Expanded(child: i < e.length
                  ? _dayCell(bt, i) : const SizedBox.shrink()),
          ]),
        ],
      ]),
    );
  }

  Widget _dayCell(BrikStaxColors bt, int i) {
    final e = widget.event;
    final day = e.start.add(Duration(days: i)); // UTC days, always 24 hours
    final done = _svc.claimedOn(e, day);
    final today = day == _svc.today;
    final missed = !done && day.isBefore(_svc.today);
    final line = bt.isDark ? bt.primary : _accent(bt);
    return Column(children: [
      AspectRatio(aspectRatio: 1, child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(BrikRadius.chip),
          color: done ? bt.tint(line)
              : bt.surface3.withValues(alpha: missed ? .4 : 1),
          border: Border.all(width: today ? 2 : 1,
              color: today ? line : done ? line.withValues(alpha: .4)
                  : bt.hairline.withValues(alpha: missed ? .4 : 1)),
        ),
        child: done ? Icon(Icons.check_rounded, size: 20, color: line)
            : missed ? Icon(Icons.remove_rounded, size: 16, color: bt.tx2)
            : Opacity(opacity: today ? 1 : .5,
                child: BrikIcon(size: today ? 24 : 18, animated: false)),
      )),
      const SizedBox(height: 6),
      FittedBox(fit: BoxFit.scaleDown, child: Text(
          today ? 'Today' : 'Day ${i + 1}', maxLines: 1,
          style: BrikType.num(size: 12, color: today ? bt.tx : bt.tx2,
              weight: today ? FontWeight.w600 : FontWeight.w500))),
    ]);
  }
}
