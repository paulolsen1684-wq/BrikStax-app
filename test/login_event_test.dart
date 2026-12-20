// Log-in events: one gift a day, the prize exactly once, sensible day counts,
// and screens that fit small phones on light and dark themes.
import 'dart:convert';
import 'package:brikstax/modules/avatar/models/avatar_state.dart';
import 'package:brikstax/modules/avatar/services/achievement_service.dart';
import 'package:brikstax/modules/avatar/services/loot_service.dart';
import 'package:brikstax/screens/login_event_screen.dart';
import 'package:brikstax/services/login_event_service.dart';
import 'package:brikstax/theme/app_themes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, Object> event({String id = 'winter', String prize =
        'px_torso_quest_cloak', String start = '2026-12-25',
        String end = '2026-12-31', int need = 5}) =>
    {'id': id, 'title': 'Winter Journey', 'prizeId': prize, 'startsAt': start,
     'endsAt': end, 'daysNeeded': need, 'dailyBriks': 2};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  final svc = LoginEventService.instance;

  Future<void> load(List<Map<String, Object>> events) async {
    SharedPreferences.setMockInitialValues(
        {'login_events_cache': jsonEncode({'events': events})});
    await AchievementService.instance.updateState(AvatarState.defaults);
    await svc.init(); // the test's own http client refuses, so the cache stays
  }
  void on(int day, [int hour = 9]) =>
      svc.clock = () => DateTime(2026, 12, day, hour);

  test('only running events with a usable prize count', () async {
    await load([
      event(id: 'unknown', prize: 'px_hat_from_the_future'),
      event(id: 'hidden', prize: 'px_hat_storm'), // dev mode is off
      event(id: 'bad', need: 9),
      event(id: 'long', end: '2027-01-05'),
      event(),
    ]);
    on(24, 23);
    expect(svc.active, isNull);
    on(25, 0);
    expect(svc.active?.id, 'winter', reason: 'ends first');
    on(31, 23);
    expect(svc.active?.id, 'winter');
    svc.clock = () => DateTime(2027, 1, 1);
    expect(svc.active?.id, 'long');
  });

  test('five days of seven earn the prize once', () async {
    await load([event()]);
    on(25);
    final e = svc.active!;
    expect((e.length, svc.daysLeft(e), svc.slack(e)), (7, 7, 2));
    final briks = LootService.instance.briks;

    final both = await Future.wait([svc.claim(e), svc.claim(e)]); // double tap
    expect(both.nonNulls, hasLength(1));
    expect(svc.giftReady(e), isFalse);
    expect(svc.slack(e), 2);
    on(27); // missed the 26th
    expect(svc.slack(e), 1);
    for (final d in [27, 28, 29]) {
      on(d);
      expect((await svc.claim(e))!.wonPrize, isFalse);
    }
    expect(svc.slack(e), 1);
    on(30);
    final gift = (await svc.claim(e))!;
    expect((gift.wonPrize, gift.prizeWasOwned), (true, false));
    expect(AchievementService.instance.state.unlockedIds,
        contains('px_torso_quest_cloak'));
    on(31);
    expect((await svc.claim(e))!.wonPrize, isFalse);
    expect(LootService.instance.briks, briks + 12);
    svc.clock = () => DateTime(2027, 1, 1);
    expect(await svc.claim(e), isNull, reason: 'event is over');

    await svc.init(); // a restart keeps it all
    expect((svc.collected(e), svc.hasPrize(e)), (6, true));
  });

  test('missing too many days is reported', () async {
    await load([event(id: 'late')]);
    on(28);
    expect(svc.slack(svc.active!), -1);
  });

  for (final (name, colors) in [('slate', BrikColors.slate),
      ('classic', BrikColors.classic)]) {
    for (final size in const [Size(320, 568), Size(412, 915), Size(800, 720)]) {
      testWidgets('fits $size on $name', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.runAsync(() => load([event(id: '$name$size', prize:
            'px_item_quest_pot', end: '2027-01-07', need: 10)]));
        on(28);
        await t.pumpWidget(MaterialApp(
            theme: ThemeData(extensions: [colors]),
            home: Scaffold(body: ListView(children: const [
                LoginEventBanner()]))));
        expect(find.text('Today\'s gift is ready'), findsOneWidget);
        await t.pumpWidget(MaterialApp(key: UniqueKey(),
            theme: ThemeData(extensions: [colors]),
            home: LoginEventScreen(event: svc.active!)));
        expect(find.text('0 of 10 days collected'), findsOneWidget);
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
