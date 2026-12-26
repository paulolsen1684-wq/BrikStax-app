// The Den page: trophy numbers agree with the real unlock rules, everything
// tappable leads somewhere, and it fits every screen size.
import 'dart:io';
import 'package:brikstax/modules/avatar/data/den_trophies.dart';
import 'package:brikstax/modules/avatar/data/pixel_cosmetics.dart';
import 'package:brikstax/modules/avatar/models/avatar_state.dart';
import 'package:brikstax/modules/avatar/services/achievement_service.dart';
import 'package:brikstax/modules/avatar/widgets/avatar_editor.dart';
import 'package:brikstax/modules/avatar/widgets/avatar_widget.dart';
import 'package:brikstax/modules/avatar/widgets/brick_den.dart';
import 'package:brikstax/modules/avatar/widgets/den_scene.dart';
import 'package:brikstax/modules/avatar/widgets/den_tiles.dart';
import 'package:brikstax/modules/avatar/widgets/trophy_art.dart';
import 'package:brikstax/providers/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

Future<CollectionProvider> collection(int n,
    {double price = 0, double? paid, String status = 'sealed'}) async {
  final col = CollectionProvider();
  await col.importJson([
    for (var i = 0; i < n; i++)
      {
        'id': 's$i', 'num': '${70000 + i}', 'qty': 1, 'status': status,
        'name': 'Imperial Star Destroyer Ultimate Collector Edition $i',
        'theme': 'City', 'ebS': price, 'ebO': price,
        'paid': paid, 'addedAt': '2026-01-01T00:00:00.000',
      },
  ]);
  await pumpEventQueue();
  return col;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final svc = AchievementService.instance;
  setUp(() => svc.updateState(AvatarState.defaults));

  test('levels match the real unlock rules', () async {
    void compare(CollectionProvider col, String why) {
      final earned = svc.state.earnedIds;
      for (final t in DenTrophy.values) {
        for (var i = 0; i < 3; i++) {
          expect(earned.contains(t.ids[i]), t.have(col) >= t.goals[i],
              reason: '${t.ids[i]}, $why');
        }
      }
    }
    for (final n in [4, 5, 9, 10, 24, 25, 49, 50, 249, 250]) {
      await svc.updateState(AvatarState.defaults);
      compare(await collection(n), '$n sets');
    }
    for (final v in [999.0, 1000.0, 9999.0, 10000.0, 49999.0, 50000.0]) {
      await svc.updateState(AvatarState.defaults);
      compare(await collection(1, price: v), '\$$v');
    }
    for (final v in [149.0, 150.0, 299.0, 300.0, 599.0, 600.0]) {
      await svc.updateState(AvatarState.defaults);
      final col = await collection(1, price: v, paid: 100);
      expect(DenTrophy.roi.have(col), closeTo(v - 100, .01),
          reason: 'the sample sets need a real ROI');
      compare(col, 'ROI at $v');
    }
  });

  test('words and rewards', () async {
    final col = await collection(22);
    final earned = svc.state.earnedIds;
    expect(DenTrophy.vault.tier(earned), TrophyTier.silver);
    expect(DenTrophy.vault.progress(col, earned), '22 of 25 sealed sets');
    expect(DenTrophy.vault.toGo(col, 2), '3 sets to go');
    expect(DenTrophy.collection.tier(earned), TrophyTier.bronze);
    expect(DenTrophy.next(col, earned), DenTrophy.vault);
    expect(DenTrophy.vault.rewards(2).first.name, 'Neon Visor');
    expect(DenTrophy.vault.rewards(2).first.kind, 'Animated hat');
    for (final t in DenTrophy.values) {
      for (var i = 0; i < 3; i++) {
        expect(t.rewards(i), isNotEmpty, reason: '${t.label} $i');
        for (final r in t.rewards(i)) {
          expect(File(r.asset!).existsSync(), isTrue, reason: r.asset);
        }
      }
    }
    expect(DenTrophy.next(col, {for (final t in DenTrophy.values) ...t.ids}),
        isNull);
  });

  Future<void> open(WidgetTester t, CollectionProvider col,
      {Size size = const Size(400, 850), double text = 1}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    await t.pumpWidget(ChangeNotifierProvider.value(value: col,
        child: const MaterialApp(home: BrickDenScreen())));
    await t.pump();
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 8; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('things in the room can be tapped', (t) async {
    final col = (await t.runAsync(() => collection(22)))!;
    await open(t, col);
    await t.tap(find.bySemanticsLabel('Best sets').first);
    await settle(t);
    final y = t.getTopLeft(find.text('Theme badges')).dy;
    expect(y, lessThan(850));
    for (final (label, slot) in [('Edit avatar', EditorSlot.hat),
        ('Room', EditorSlot.room)]) {
      await open(t, col);
      await t.dragFrom(const Offset(200, 600), const Offset(0, 900));
      await settle(t);
      await t.tap(find.bySemanticsLabel(label));
      await settle(t);
      expect(t.widget<AvatarEditorScreen>(
          find.byType(AvatarEditorScreen)).initial, slot);
      t.state<NavigatorState>(find.byType(Navigator)).pop();
      await settle(t);
    }
  });

  testWidgets('a trophy opens its levels', (t) async {
    final col = (await t.runAsync(() => collection(22)))!;
    await open(t, col);
    final chest = find.bySemanticsLabel(RegExp('^Sealed Vault, Silver'));
    await t.ensureVisible(chest);
    await t.pump();
    await t.tap(chest);
    await settle(t);
    final sheet = find.byType(TrophySheet);
    for (final s in ['22 of 25 sealed sets', 'Neon Runners', 'Neon Jacket',
        'Neon Visor', '3 sets to go']) {
      expect(find.descendant(of: sheet, matching: find.text(s)),
          findsOneWidget, reason: s);
    }
    expect(find.descendant(of: sheet, matching: find.text('Earned')),
        findsNWidgets(2));
  });

  testWidgets('the home-screen widget gets a new picture per look', (t) async {
    final dir = Directory.systemTemp.createTempSync('den_test');
    var updates = 0;
    void mock(String name, Object? Function() answer) {
      final c = MethodChannel(name);
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          c, (_) async => answer());
      addTearDown(() => t.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(c, null));
    }
    mock('plugins.flutter.io/path_provider', () => dir.path);
    mock('home_widget', () { updates++; return true; });
    addTearDown(() => dir.deleteSync(recursive: true));

    final col = (await t.runAsync(() => collection(3)))!;
    Future<void> wait([int ms = 1600]) async {
      await t.pump(Duration(milliseconds: ms));
      for (var i = 0; i < 10; i++) {
        await t.runAsync(() =>
            Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump();
      }
    }
    Future<void> wear(AvatarState s) => t.runAsync(() => svc.updateState(s));

    await open(t, col);
    updates = 0; // adding sets updates the other widgets
    await wait();
    expect(updates, 1, reason: 'first visit');
    await wait();
    expect(updates, 1, reason: 'nothing changed');

    // Changed on another screen: taken once the Den is back in view.
    final nav = t.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await settle(t);
    await wear(svc.state.copyWith(backgroundId: 'bg_garage'));
    await wait();
    expect(updates, 1, reason: 'Den is covered');
    nav.pop();
    await settle(t);
    await wait();
    expect(updates, 2, reason: 'new room');

    // Left too early: the next visit makes up for it.
    await wear(svc.state.copyWith(itemId: 'px_item_toolbox'));
    await t.pump(const Duration(milliseconds: 300));
    nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
    await settle(t);
    await wait();
    expect(updates, 2, reason: 'left early');
    nav.pop();
    await settle(t);
    await wait();
    expect(updates, 3, reason: 'back again');
  });

  for (final size in const [Size(320, 560), Size(400, 850), Size(750, 832),
      Size(850, 400), Size(1200, 900)]) {
    // The test font is twice as wide as Inter, too wide for the shared header
    // on the smallest screen.
    for (final text in [1.0, if (size.width > 320) 1.5]) {
      testWidgets('fits $size, text x$text', (t) async {
        for (final n in [0, 2, 22]) {
          await t.runAsync(() => svc.updateState(AvatarState.defaults));
          final col = (await t.runAsync(() => collection(n)))!;
          for (final item in ['px_item_rocket', 'px_item_quest_energy',
              'px_item_toolbox']) {
            if (!pixelCosmeticsById.containsKey(item)) continue;
            await t.runAsync(() => svc.updateState(
                svc.state.copyWith(itemId: item)));
            await open(t, col, size: size, text: text);
            expect(t.takeException(), isNull, reason: '$n sets, $item');
            final room = t.getRect(find.byType(DenRoom));
            final figure = t.getCenter(find.descendant(
                of: find.byType(DenRoom), matching: find.byType(AvatarWidget))
                .last);
            expect(figure.dx - room.left, greaterThan(room.height * .11));
            expect(room.right - figure.dx, greaterThan(room.height * .11));
            for (final e in find.byType(RoomButton).evaluate()) {
              final r = t.getRect(find.byWidget(e.widget));
              expect(r.left >= room.left && r.right <= room.right, isTrue,
                  reason: '${(e.widget as RoomButton).label} $r in $room');
            }
          }
          for (final trophy in DenTrophy.values) {
            TrophySheet.show(t.element(find.byType(DenTiles)), trophy);
            await settle(t);
            expect(t.takeException(), isNull, reason: trophy.label);
            t.state<NavigatorState>(find.byType(Navigator)).pop();
            await settle(t);
          }
        }
      });
    }
  }
}
