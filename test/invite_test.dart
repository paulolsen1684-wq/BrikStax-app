import 'dart:convert';
import 'package:brikstax/models/lego_set.dart';
import 'package:brikstax/modules/avatar/data/background_cosmetics.dart';
import 'package:brikstax/modules/avatar/data/backgrounds_art.dart';
import 'package:brikstax/modules/avatar/data/pixel_cosmetics.dart';
import 'package:brikstax/modules/avatar/services/achievement_service.dart';
import 'package:brikstax/modules/avatar/services/loot_service.dart';
import 'package:brikstax/modules/avatar/widgets/base_avatar_figure.dart';
import 'package:brikstax/screens/invite_screen.dart';
import 'package:brikstax/services/device_identity.dart';
import 'package:brikstax/services/invite_service.dart';
import 'package:brikstax/theme/app_themes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

LegoSet _set(String num, {int daysAgo = 0}) => LegoSet(id: num, num: num,
    name: num, addedAt: DateTime.now().subtract(Duration(days: daysAgo)));

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  TestWidgetsFlutterBinding.ensureInitialized();
  final svc = InviteService.instance;
  var friends = 0, waiting = 0, status = 200;
  Object body = {'ok': true};
  final calls = <String>[];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    friends = waiting = 0; status = 200; body = {'ok': true};
    calls.clear();
    svc.client = MockClient((r) async {
      final action = r.url.pathSegments.last;
      calls.add(action);
      return http.Response(jsonEncode(action == 'code' && status == 200
          ? {'code': 'BRK7Q2', 'friends': friends, 'waiting': waiting}
          : body), status);
    });
    await DeviceIdentity.instance.init();
    await svc.init();
    await LootService.instance.init();
    await AchievementService.instance.init();
  });

  test('each reward is paid once, even after a restart', () async {
    final start = LootService.instance.briks;
    friends = 1;
    await Future.wait([svc.refresh(), svc.refresh()]);
    expect(LootService.instance.briks, start + 100);
    expect(svc.pending.map((r) => r.friends), [1]);
    friends = 5;
    await svc.init(); // restart
    await svc.refresh();
    expect(LootService.instance.briks, start + 100);
    expect(svc.pending.map((r) => r.friends), [3, 5]);
    expect(AchievementService.instance.state.unlockedIds,
        containsAll(inviteItemIds));
    expect(svc.next, isNull);
  });

  test('no reward and no code while the server is away', () async {
    status = 500;
    expect(await svc.refresh(), isFalse);
    expect(svc.code, isNull);
    expect(svc.pending, isEmpty);
  });

  test('entering a code: checks first, then reports three sets once', () async {
    expect(await svc.useCode('abc', []), contains('6 letters'));
    expect(await svc.useCode('BRK7Q2', [_set('1', daysAgo: 40)]),
        contains('new collectors'));
    expect(calls, isEmpty);
    status = 409; body = {'error': 'own_code'};
    expect(await svc.useCode('BRK7Q2', []), contains('your own code'));
    expect(svc.usedCode, isNull);
    status = 200; body = {'ok': true};
    expect(await svc.useCode(' brk-7q2 ', [_set('1')]), isNull);
    expect(svc.usedCode, 'BRK7Q2');
    await svc.checkIn([_set('1'), _set('2')]);
    expect(calls, ['use', 'use']);
    final three = [_set('1'), _set('2'), _set('3')];
    await Future.wait([svc.checkIn(three), svc.checkIn(three)]);
    await svc.init();
    await svc.checkIn(three);
    expect(calls, ['use', 'use', 'confirm']);
  });

  test('the prizes exist, have art, and stay out of the random pool', () {
    for (final id in inviteItemIds) {
      final px = pixelCosmeticsById[id], bg = backgroundCosmeticsById[id];
      expect(px?.isQuestExclusive ?? bg!.isQuestExclusive, isTrue, reason: id);
    }
    expect(denImageAsset('bg_clubhouse'), isNotNull);
    final [legs, torso, hat] = inviteRewards[1].items;
    expect(BaseAvatarFigure.of(headId: 'px_head_01', legsId: legs,
        torsoId: torso, hatId: hat), isNotNull);
  });

  for (final size in [const Size(320, 568), const Size(884, 1104)]) {
    testWidgets('the screens fit ${size.width.toInt()} wide', (t) async {
      t.view.physicalSize = size; t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      friends = 3; waiting = 1;
      Widget app(Widget w) => MaterialApp(theme: ThemeData(
          extensions: const [BrikColors.slate]), home: w);
      await t.pumpWidget(app(const InviteScreen()));
      await t.pump(const Duration(seconds: 1));
      expect(find.text('BRK7Q2'), findsOneWidget);
      expect(find.textContaining('3 friends have joined. 1 more entered'),
          findsOneWidget);
      for (final r in inviteRewards) {
        await t.pumpWidget(app(InviteRewardScreen(r)));
        await t.pump(const Duration(milliseconds: 50));
        expect(t.takeException(), isNull);
      }
    });
  }
}
