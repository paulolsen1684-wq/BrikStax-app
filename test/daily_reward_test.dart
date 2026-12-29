// The Daily Reward screen shows the same odds and day the claim really uses.
import 'package:brikstax/modules/avatar/models/loot_roll.dart';
import 'package:brikstax/modules/avatar/services/loot_service.dart';
import 'package:brikstax/modules/avatar/widgets/market_rewards.dart';
import 'package:brikstax/theme/app_themes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  test('odds add up to 100 and respect milestones', () {
    for (var day = 1; day <= 120; day++) {
      expect(LootService.oddsForDay(day).reduce((a, b) => a + b), 100);
    }
    expect(LootService.oddsForDay(1), [50, 30, 14, 5, 1]);
    expect(LootService.oddsForDay(7), [0, 0, 50, 38, 12]);
    expect(LootService.oddsForDay(8), [0, 10, 40, 38, 12]);
    expect(LootService.oddsForDay(30), [0, 0, 0, 25, 75]);
    expect(LootService.oddsForDay(100), [0, 0, 0, 0, 100]);
  });

  test('a claim continues, or restarts, the streak', () {
    DailyStreak s(DateTime? last) => DailyStreak(streak: 4, longest: 9,
        lastClaim: last, canClaim: true, nextTier: BrickTier.common);
    final now = DateTime(2026, 12, 19, 8);
    expect(LootService.claimDay(s(null), now), 1);
    expect(LootService.claimDay(s(DateTime(2026, 12, 18, 23, 59)), now), 5);
    expect(LootService.claimDay(s(DateTime(2026, 12, 17)), now), 1);
    // The days after US clocks change, in a zone that has them.
    expect(LootService.claimDay(s(DateTime(2026, 3, 8, 9)),
        DateTime(2026, 3, 9, 9)), 5);
    expect(LootService.claimDay(s(DateTime(2026, 11, 1, 9)),
        DateTime(2026, 11, 2, 9)), 5);
  });

  test('a missed day shows as no streak, before the next claim', () {
    DailyStreak s(DateTime last, {bool canClaim = true}) => DailyStreak(
        streak: 4, longest: 9, lastClaim: last, canClaim: canClaim,
        nextTier: BrickTier.common);
    final now = DateTime(2026, 12, 19, 8);
    expect(LootService.daysInARow(s(DateTime(2026, 12, 17)), now), 0);
    expect(LootService.daysInARow(s(DateTime(2026, 12, 18)), now), 4);
    expect(LootService.daysInARow(s(now, canClaim: false), now), 4);
  });

  for (final size in const [Size(320, 568), Size(412, 915), Size(800, 720)]) {
    testWidgets('reward screens fit $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      Future<void> show(Widget w) => t.pumpWidget(MaterialApp(
          key: UniqueKey(),
          theme: ThemeData(extensions: const [BrikColors.slate]),
          home: w));
      await show(const MarketDailyReward());
      await show(const Scaffold(body: MarketBrikShop()));
      for (final id in ['px_hat_skyfargoggle', 'px_item_legendarychrome',
          'bg_observatory']) {
        await show(MarketReveal(id: id, briksEarned: 2));
        await t.pump(const Duration(milliseconds: 1200));
        await t.pump(const Duration(milliseconds: 1500));
        expect(find.text('Keep for later'), findsOneWidget);
      }
      await t.pumpWidget(const SizedBox());
    });
  }
}
