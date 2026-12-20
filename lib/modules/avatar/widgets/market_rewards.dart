// lib/modules/avatar/widgets/market_rewards.dart — Concept 2 reward screens
// (2026-12-19, mockup: docs/redesign/reward_mockups.png).
//
// Daily Reward, the reveal and the Brik Shop, used instead of the classic
// ones whenever the theme is `flat`: DailyClaimScreen, LootRollWidget.show and
// BrikShop.show each hand over here. Rules and prices are unchanged.
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../screens/market_dashboard.dart' show fmtCount;
import '../../../services/local_notification_service.dart';
import '../../../theme/app_themes.dart';
import '../../../theme/tokens.dart';
import '../../../utils/haptics.dart';
import '../../../widgets/brick_burst.dart';
import '../../../widgets/brik_icon.dart';
import '../../../widgets/spotlight.dart';
import '../data/background_cosmetics.dart';
import '../data/backgrounds_art.dart' show denImageAsset;
import '../data/pixel_cosmetics.dart';
import '../models/loot_roll.dart';
import '../services/achievement_service.dart';
import '../services/loot_service.dart';
import 'base_avatar_figure.dart';
import 'pixel_avatar_widget.dart';

/// Rarity colors tuned for the slate background.
Color rarityColor(BuildContext context, CosmeticRarity r) =>
    !context.bt.isDark ? r.color : switch (r) {
      CosmeticRarity.common    => context.bt.tx2,
      CosmeticRarity.uncommon  => context.bt.positive,
      CosmeticRarity.rare      => const Color(0xFF5B9BD5),
      CosmeticRarity.epic      => const Color(0xFFA78BFA),
      CosmeticRarity.legendary => context.bt.primary,
    };

String _briksText(int n) => '${fmtCount(n)} ${n == 1 ? 'Brik' : 'Briks'}';

const _onGold = Color(0xFF17120A);

class RewardButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const RewardButton(this.label, this.onPressed, {super.key});

  /// Readable on every theme's main color, not just gold.
  static Color onColor(Color c) =>
      ThemeData.estimateBrightnessForColor(c) == Brightness.dark
          ? Colors.white : _onGold;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: context.bt.primary,
          foregroundColor: onColor(context.bt.primary),
          disabledBackgroundColor: context.bt.surfaceElevated,
          disabledForegroundColor: context.bt.tx2,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(BrikRadius.control)),
        ),
        child: Text(label, style: BrikType.ui(size: 17,
            color: onPressed == null ? context.bt.tx2
                : onColor(context.bt.primary),
            weight: FontWeight.w700)),
      );
}

class _Balance extends StatelessWidget {
  final VoidCallback? onTap;
  const _Balance({this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
        button: onTap != null,
        label: onTap == null ? null : 'Open the Brik Shop',
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(BrikRadius.chip),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: context.bt.inset(radius: BrikRadius.chip),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const BrikIcon(size: 17, animated: false),
              const SizedBox(width: 6),
              ListenableBuilder(
                listenable: LootService.instance, // updates after a purchase
                builder: (context, _) => Text(
                    _briksText(LootService.instance.briks),
                    style: BrikType.num(size: 14, color: context.bt.tx)),
              ),
            ]),
          ),
        ),
      );
}

// ── 1. Daily Reward ───────────────────────────────────────────────────────────

class MarketDailyReward extends StatefulWidget {
  const MarketDailyReward({super.key});
  @override State<MarketDailyReward> createState() => _MarketDailyRewardState();
}

class _MarketDailyRewardState extends State<MarketDailyReward> {
  bool _claiming = false;

  Future<void> _claim() async {
    if (_claiming) return;
    BrikHaptics.medium();
    setState(() => _claiming = true);
    final result = await LootService.instance.claimDaily();
    if (!mounted) return;
    if (result != null) {
      // Check-in isn't set through markDone, so the reminder needs its own
      // nudge here (see the classic screen).
      await LocalNotificationService.instance.syncDailyFiveReminder();
      if (!mounted) return;
      await MarketReveal.show(context, result.roll.cosmeticId,
          briksEarned: result.briksEarned, wasDupe: result.wasDupe);
    }
    if (mounted) setState(() => _claiming = false);
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return ListenableBuilder(
      listenable: LootService.instance,
      builder: (context, _) {
        final streak = LootService.instance.streak;
        // The day being claimed, or the one just claimed. While a reveal is
        // opening, the claim is already saved but the button must stay put.
        final ready = streak.canClaim;
        final day = ready
            ? LootService.claimDay(streak, DateTime.now()) : streak.streak;
        final tier = DailyStreak.tierForStreak(day - 1);
        final ring = switch (tier) {
          BrickTier.common => bt.primary,
          BrickTier.rare   => rarityColor(context, CosmeticRarity.rare),
          BrickTier.epic   => rarityColor(context, CosmeticRarity.epic),
        };
        return Scaffold(
          backgroundColor: bt.surface,
          body: SafeArea(child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, BrikSpace.lg, 0),
              child: Row(children: [
                IconButton(tooltip: 'Back',
                    icon: Icon(Icons.arrow_back_rounded, color: bt.tx),
                    onPressed: () => Navigator.maybePop(context)),
                Expanded(child: Text('Daily reward', style: BrikType.ui(
                    size: 20, color: bt.tx, weight: FontWeight.w700))),
                _Balance(onTap: () => MarketBrikShop.show(context)),
              ]),
            ),
            Expanded(child: LayoutBuilder(builder: (context, box) =>
                SingleChildScrollView(child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Center(child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(children: [
                  _hero(ring),
                  Text(switch (tier) {
                    BrickTier.common => 'Common Brick',
                    BrickTier.rare   => 'Rare Brick',
                    BrickTier.epic   => 'Epic Brick',
                  }, style: BrikType.ui(size: 25, color: bt.tx,
                      weight: FontWeight.w800).copyWith(letterSpacing: -.4)),
                  Padding(
                    padding: const EdgeInsets.all(BrikSpace.lg),
                    child: Column(children: [
                      _Odds(LootService.oddsForDay(day)),
                      const SizedBox(height: BrikSpace.md),
                      _StreakCard(day: day, claimed: !ready,
                          previous: streak.streak),
                      const SizedBox(height: BrikSpace.lg),
                      RewardButton(
                          ready || _claiming ? 'Crack the brick'
                              : 'Claimed. Come back tomorrow',
                          ready && !_claiming ? _claim : null),
                      const SizedBox(height: BrikSpace.xs),
                      Row(children: [
                        Expanded(child: Text(streak.longest == 0 ? ''
                            : 'Best streak: ${streak.longest} '
                                '${streak.longest == 1 ? 'day' : 'days'}',
                            style: BrikType.num(size: 14, color: bt.tx2,
                                weight: FontWeight.w500))),
                        TextButton(
                          onPressed: () => MarketBrikShop.show(context),
                          style: TextButton.styleFrom(
                              foregroundColor: bt.primary,
                              minimumSize: const Size(48, 48)),
                          child: Text('Brik Shop', style: BrikType.ui(size: 15,
                              color: bt.primary, weight: FontWeight.w600)),
                        ),
                      ]),
                    ]),
                  ),
                ]),
              )),
            )))),
          ])),
        );
      },
    );
  }

  Widget _hero(Color ring) => SizedBox(
        height: 236, width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(gradient: RadialGradient(
            center: const Alignment(0, .1), radius: .56,
            colors: [const Color(0xFF3B4B60), const Color(0xFF1B2430),
                context.bt.surface],
            stops: const [0, .5, .9],
          )),
          child: CustomPaint(
            painter: SpotlightPainter(168, standWidth: 210, ring: ring),
            child: const Align(alignment: Alignment(0, .34),
                child: BrikIcon(size: 128)),
          ),
        ),
      );
}

class _Odds extends StatelessWidget {
  final List<double> odds; // percent, common to legendary
  const _Odds(this.odds);

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final shown = [
      for (final r in CosmeticRarity.values) if (odds[r.index] > 0) r,
    ];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(BrikSpace.lg),
      decoration: bt.card(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('What could be inside', style: BrikType.ui(size: 14,
            color: bt.tx, weight: FontWeight.w600)),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: Row(children: [
            for (final (i, r) in shown.indexed) ...[
              if (i > 0) const SizedBox(width: 3),
              Expanded(flex: math.max(odds[r.index].round(), 2),
                  child: Container(height: 10, color: rarityColor(context, r))),
            ],
          ]),
        ),
        const SizedBox(height: BrikSpace.md),
        Wrap(spacing: 14, runSpacing: 7, children: [
          for (final r in shown)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(
                  color: rarityColor(context, r), shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text('${r.label} ${odds[r.index].round()}%',
                  style: BrikType.num(size: 13, color: bt.tx,
                      weight: FontWeight.w500)),
            ]),
        ]),
      ]),
    );
  }
}

class _StreakCard extends StatelessWidget {
  final int day;       // today's day number
  final bool claimed;  // today's brick is already taken
  final int previous;  // streak as last saved
  const _StreakCard({required this.day, required this.claimed,
      required this.previous});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final days = claimed ? day : day - 1; // days in a row so far
    final (goal, name, rarity) = day < 7
        ? (7, 'Rare Brick', CosmeticRarity.rare)
        : day < 30 ? (30, 'Epic Brick', CosmeticRarity.epic)
        : (100, 'a Legendary', CosmeticRarity.legendary);
    final left = goal - day;
    final hint = left > 0
        ? '$left ${left == 1 ? 'day' : 'days'} to $name'
        : left == 0 ? 'Legendary today' : 'Epic Brick every day';
    final broken = !claimed && days == 0 && previous > 0;
    final first = day <= 7 ? 1 : day - 3;

    return Container(
      padding: const EdgeInsets.all(BrikSpace.lg),
      decoration: bt.card(),
      child: Column(children: [
        Row(children: [
          Expanded(child: Text(
              broken ? 'New streak starts today'
                  : days == 0 ? 'Start your streak' : '$days day streak 🔥',
              style: BrikType.num(size: 15, color: bt.tx,
                  weight: FontWeight.w700))),
          const SizedBox(width: BrikSpace.sm),
          Flexible(child: Align(alignment: Alignment.centerRight,
              child: FittedBox(fit: BoxFit.scaleDown,
                  child: Text(hint, style: BrikType.num(size: 13,
                      color: rarityColor(context, rarity)))))),
        ]),
        const SizedBox(height: BrikSpace.md),
        Row(children: [
          for (var d = first; d < first + 7; d++)
            Expanded(child: _dayCell(context, d)),
        ]),
      ]),
    );
  }

  Widget _dayCell(BuildContext context, int d) {
    final bt = context.bt;
    final done = d < day || (d == day && claimed);
    final today = d == day;
    final special = switch (d) {
      7   => CosmeticRarity.rare,
      30  => CosmeticRarity.epic,
      100 => CosmeticRarity.legendary,
      _   => null,
    };
    final accent = special == null ? null : rarityColor(context, special);
    return Column(children: [
      AspectRatio(aspectRatio: 1, child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(BrikRadius.chip),
          color: done ? bt.tint(bt.primary)
              : accent != null ? bt.tint(accent) : bt.surfaceElevated,
          border: Border.all(
            width: today ? 2 : 1,
            color: today ? bt.primary
                : done ? bt.primary.withValues(alpha: .4)
                : accent ?? bt.hairline,
          ),
        ),
        child: done
            ? Icon(Icons.check_rounded, size: 20, color: bt.primary)
            : Opacity(opacity: today || special != null ? 1 : .45,
                child: BrikIcon(size: today || special != null ? 24 : 18,
                    animated: false)),
      )),
      const SizedBox(height: 6),
      FittedBox(fit: BoxFit.scaleDown, child: Text(
        today ? 'Today' : special?.label ?? 'Day $d',
        maxLines: 1,
        style: BrikType.num(size: 12,
            color: today ? bt.tx : accent ?? bt.tx2,
            weight: today || special != null
                ? FontWeight.w600 : FontWeight.w500),
      )),
    ]);
  }
}

// ── 2. The reveal ─────────────────────────────────────────────────────────────

class MarketReveal extends StatefulWidget {
  final String id;
  final int briksEarned;
  final bool wasDupe;
  final String? reason; // replaces "You got"
  final String? tag;    // replaces the rarity
  const MarketReveal({super.key, required this.id, this.briksEarned = 0,
      this.wasDupe = false, this.reason, this.tag});

  static Future<void> show(BuildContext context, String id,
          {int briksEarned = 0, bool wasDupe = false, String? reason,
          String? tag}) =>
      Navigator.of(context, rootNavigator: true).push(PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, __, ___) => MarketReveal(id: id,
            briksEarned: briksEarned, wasDupe: wasDupe, reason: reason,
            tag: tag),
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
      ));

  @override State<MarketReveal> createState() => _MarketRevealState();
}

class _MarketRevealState extends State<MarketReveal>
    with TickerProviderStateMixin {
  late final _shake = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 1100));
  late final _pop = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 550));
  bool _open = false;
  bool _started = false;

  late final _background = backgroundCosmeticsById[widget.id];
  late final _piece = pixelCosmeticsById[widget.id];
  late final _rarity =
      LootService.instance.rarityOf(widget.id) ?? CosmeticRarity.common;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _open = true;
      _pop.value = 1;
      return;
    }
    _shake.forward().whenComplete(() {
      if (!mounted) return;
      BrikHaptics.heavy();
      setState(() => _open = true);
      _pop.forward();
    });
  }

  @override
  void dispose() {
    _shake.dispose();
    _pop.dispose();
    super.dispose();
  }

  Future<void> _use() async {
    final svc = AchievementService.instance;
    if (_background != null) {
      await svc.equipBackground(_background!);
    } else if (_piece != null) {
      await svc.equipPixel(_piece!);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final color = rarityColor(context, _rarity);
    return PopScope(
      canPop: _open, // the reward is already saved, only the show would be cut
      child: Scaffold(
        backgroundColor: bt.surface,
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          decoration: BoxDecoration(gradient: RadialGradient(
            center: const Alignment(0, -.1), radius: .95,
            colors: [
              Color.lerp(bt.surface, color, _open ? .34 : .1)!,
              Color.lerp(bt.surface, color, _open ? .13 : .04)!,
              bt.surface,
            ],
            stops: const [0, .5, 1],
          )),
          child: CustomPaint(
            painter: _open ? _RaysPainter(color) : null,
            child: SafeArea(child: _open ? _revealed(bt, color) : _brick(color)),
          ),
        ),
      ),
    );
  }

  Widget _brick(Color color) => Center(child: AnimatedBuilder(
        animation: _shake,
        builder: (_, child) {
          final t = _shake.value;
          return Transform.rotate(
            angle: math.sin(t * math.pi * 14) * .16 * t,
            child: Transform.scale(scale: 1 + t * .25, child: child),
          );
        },
        child: const BrikIcon(size: 150),
      ));

  Widget _revealed(BrikStaxColors bt, Color color) {
    final name = BaseAvatarFigure.nameFor(widget.id) ??
        _background?.name ?? _piece?.name ?? 'New item';
    final n = widget.briksEarned;
    return Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(BrikSpace.lg, BrikSpace.xl,
            BrikSpace.lg, BrikSpace.lg),
        child: Column(children: [
          Text(widget.wasDupe ? 'You already own' : widget.reason ?? 'You got',
              style: BrikType.ui(size: 16, color: bt.tx2,
                  weight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(name, textAlign: TextAlign.center, maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: BrikType.ui(size: 28, color: bt.tx,
                  weight: FontWeight.w800, height: 1.15)
                  .copyWith(letterSpacing: -.5)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: bt.pill(color),
            child: Text(widget.tag ?? _rarity.label, style: BrikType.ui(size: 12,
                color: color, weight: FontWeight.w700)),
          ),
          const SizedBox(height: BrikSpace.md),
          Expanded(child: ScaleTransition(
            scale: CurvedAnimation(parent: _pop, curve: Curves.easeOutBack),
            child: RewardStage(widget.id, color: color, burst: _rarity),
          )),
          if (n > 0) ...[
            const SizedBox(height: BrikSpace.md),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const BrikIcon(size: 20, animated: false),
              const SizedBox(width: 8),
              Flexible(child: Text(
                  widget.wasDupe ? '+${_briksText(n)} instead'
                      : '+${_briksText(n)} for today\'s claim',
                  style: BrikType.num(size: 16, color: bt.tx))),
            ]),
          ],
          const SizedBox(height: BrikSpace.lg),
          if (widget.wasDupe)
            RewardButton('Collect', () => Navigator.pop(context))
          else ...[
            RewardButton(_background != null ? 'Use in my Den'
                : _piece?.slot == PixelSlot.item ? 'Show it off' : 'Wear it',
                _use),
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(foregroundColor: bt.tx,
                  minimumSize: const Size.fromHeight(48)),
              child: Text('Keep for later', style: BrikType.ui(size: 15,
                  color: bt.tx, weight: FontWeight.w600)),
            ),
          ],
        ]),
      ),
    ));
  }

}

/// A reward shown off: worn by the player's avatar on a lit stand, or a room
/// with the avatar standing in it. [burst] throws bricks once.
class RewardStage extends StatelessWidget {
  final String id;
  final Color color;
  final CosmeticRarity? burst;
  const RewardStage(this.id, {super.key, required this.color, this.burst});

  @override
  Widget build(BuildContext context) {
    final art = backgroundCosmeticsById.containsKey(id)
        ? denImageAsset(id) : null;
    return Stack(alignment: Alignment.center, children: [
      if (burst case final r?)
        Positioned.fill(child: BrickBurstOverlay(color: color,
            intensity: r.index / 4,
            duration: Duration(milliseconds: 700 + r.index * 125))),
      if (art != null)
        AspectRatio(aspectRatio: 1.35, child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(BrikRadius.card),
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(BrikRadius.card),
            border: Border.all(color: color, width: 2),
          ),
          child: Stack(fit: StackFit.expand, children: [
            Image.asset(art, fit: BoxFit.cover),
            Align(alignment: const Alignment(0, .85),
                child: RewardFigure(id, height: 170)),
          ]),
        ))
      else
        LayoutBuilder(builder: (_, box) {
          final h = math.min(box.maxHeight, 420.0);
          final standY = h - 66;
          return SizedBox(height: h, width: double.infinity, child: CustomPaint(
            painter: SpotlightPainter(standY, beam: false, standWidth: 240,
                ring: color),
            child: Align(alignment: Alignment.topCenter, child: SizedBox(
              height: standY + 24,
              child: Align(alignment: Alignment.bottomCenter,
                  child: RewardFigure(id, height: standY)),
            )),
          ));
        }),
    ]);
  }
}

/// The player's own look with [id] on. No floor item unless that is the
/// reward, so the figure stays centered.
class RewardFigure extends StatelessWidget {
  final String id;
  final double height;
  const RewardFigure(this.id, {super.key, required this.height});

  @override
  Widget build(BuildContext context) {
    final s = AchievementService.instance.state;
    final slot = pixelCosmeticsById[id]?.slot;
    String? pick(PixelSlot want, String? current) =>
        slot == want ? id : current;
    return FittedBox(fit: BoxFit.scaleDown, child: PixelAvatarWidget(
      size: height * .86,
      animated: true,
      state: PixelAvatarState(
        headId: pick(PixelSlot.head, s.headId),
        hatId: pick(PixelSlot.hat, s.hatId),
        torsoId: pick(PixelSlot.torso, s.torsoId),
        legsId: pick(PixelSlot.legs, s.legsId),
        itemId: pick(PixelSlot.item, null),
      ),
    ));
  }
}

class _RaysPainter extends CustomPainter {
  final Color color;
  const _RaysPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * .48);
    final r = size.longestSide * .62;
    final paint = Paint()..shader = RadialGradient(
      colors: [color.withValues(alpha: .13), color.withValues(alpha: 0)],
    ).createShader(Rect.fromCircle(center: c, radius: r));
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final a = i * math.pi / 8;
      path
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + r * math.cos(a - .075), c.dy + r * math.sin(a - .075))
        ..lineTo(c.dx + r * math.cos(a + .075), c.dy + r * math.sin(a + .075))
        ..close();
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_RaysPainter o) => o.color != color;
}

// ── 3. Brik Shop ──────────────────────────────────────────────────────────────

class MarketBrikShop extends StatefulWidget {
  const MarketBrikShop({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: context.bt.surface,
        builder: (_) => const MarketBrikShop(),
      );

  @override State<MarketBrikShop> createState() => _MarketBrikShopState();
}

class _MarketBrikShopState extends State<MarketBrikShop> {
  bool _buying = false;

  Future<void> _buy(CosmeticRarity rarity) async {
    if (_buying) return;
    setState(() => _buying = true);
    final result = await LootService.instance.buyGuaranteedRoll(rarity);
    if (result != null && mounted) {
      await MarketReveal.show(context, result.roll.cosmeticId);
    }
    if (mounted) setState(() => _buying = false);
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    return SafeArea(child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(BrikSpace.lg, BrikSpace.md,
          BrikSpace.lg, BrikSpace.lg),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 40, height: 4,
            decoration: BoxDecoration(color: bt.hairline,
                borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: BrikSpace.lg),
        Row(children: [
          Expanded(child: Text('Brik Shop', style: BrikType.ui(size: 20,
              color: bt.tx, weight: FontWeight.w700))),
          const _Balance(),
        ]),
        const SizedBox(height: BrikSpace.xs),
        Text('Every roll is something you don\'t own yet.',
            style: BrikType.ui(size: 14, color: bt.tx2)),
        const SizedBox(height: BrikSpace.lg),
        for (final r in CosmeticRarity.values.skip(1)) ...[
          _offer(bt, r),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: BrikSpace.xs),
        Center(child: Text(
            'Earn Briks by claiming daily and from duplicate rewards.',
            textAlign: TextAlign.center,
            style: BrikType.ui(size: 13, color: bt.tx2))),
      ]),
    ));
  }

  Widget _offer(BrikStaxColors bt, CosmeticRarity r) {
    final svc = LootService.instance;
    final cost = LootService.brikCost(r);
    final left = svc.remainingOfRarity(r);
    final short = cost - svc.briks;
    final can = left > 0 && short <= 0;
    final color = rarityColor(context, r);
    return Opacity(
      opacity: can ? 1 : .72,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: can && !_buying ? () => _buy(r) : null,
          borderRadius: BorderRadius.circular(BrikRadius.card),
          child: Ink(
            padding: const EdgeInsets.all(BrikSpace.md),
            decoration: bt.card(),
            child: Row(children: [
              Container(
                width: 46, height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bt.tint(color),
                  borderRadius: BorderRadius.circular(BrikRadius.control),
                  border: Border.all(color: color.withValues(alpha: .55)),
                ),
                child: const BrikIcon(size: 28, animated: false),
              ),
              const SizedBox(width: BrikSpace.md),
              Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${r.label} roll', style: BrikType.ui(size: 16,
                    color: bt.tx, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(left == 0 ? 'All collected'
                        : short > 0 ? '$short more '
                            '${short == 1 ? 'Brik' : 'Briks'} needed'
                        : '$left left to collect',
                    style: BrikType.num(size: 13, color: bt.tx2,
                        weight: FontWeight.w500)),
              ])),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: can ? bt.primary : bt.surfaceElevated,
                  borderRadius: BorderRadius.circular(BrikRadius.chip),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const BrikIcon(size: 15, animated: false),
                  const SizedBox(width: 6),
                  Text('$cost', style: BrikType.num(size: 14,
                      color: can ? _onGold : bt.tx2,
                      weight: FontWeight.w700)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
