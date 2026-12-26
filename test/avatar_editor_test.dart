// Edit avatar: every item can say where it comes from, the counts agree with
// the real unlock rules, trying on never saves, and it fits small screens.
import 'dart:io';
import 'package:brikstax/modules/avatar/data/background_cosmetics.dart';
import 'package:brikstax/modules/avatar/data/backgrounds_art.dart';
import 'package:brikstax/modules/avatar/data/bundles.dart';
import 'package:brikstax/modules/avatar/data/achievements.dart';
import 'package:brikstax/modules/avatar/data/item_source.dart';
import 'package:brikstax/modules/avatar/data/pixel_cosmetics.dart';
import 'package:brikstax/modules/avatar/models/avatar_state.dart';
import 'package:brikstax/modules/avatar/services/achievement_service.dart';
import 'package:brikstax/modules/avatar/services/loot_service.dart';
import 'package:brikstax/modules/avatar/widgets/avatar_editor.dart';
import 'package:brikstax/modules/avatar/widgets/avatar_widget.dart';
import 'package:brikstax/modules/avatar/widgets/base_avatar_figure.dart';
import 'package:brikstax/modules/avatar/widgets/ground_accessory.dart';
import 'package:brikstax/providers/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

Future<CollectionProvider> collection(int n, String theme,
    {double price = 0, String status = 'sealed'}) async {
  final col = CollectionProvider();
  await col.importJson([
    for (var i = 0; i < n; i++)
      {
        'id': 's$i', 'num': '${70000 + i}', 'name': 'Set $i', 'qty': 1,
        'status': status, 'theme': theme, 'ebS': price,
        'ebO': price, 'addedAt': '2026-01-01T00:00:00.000',
      },
  ]);
  await pumpEventQueue();
  return col;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final svc = AchievementService.instance;

  test('every item has a description and a source', () {
    final col = CollectionProvider();
    for (final c in allPixelCosmetics) {
      expect(c.description, isNotEmpty, reason: c.id);
      final thumb = BaseAvatarFigure.thumbFor(c.id) ?? c.assetPath;
      expect(File(thumb).existsSync(), isTrue, reason: thumb);
    }
    for (final id in [...allPixelCosmetics.map((c) => c.id),
        ...allBackgroundCosmetics.map((c) => c.id)]) {
      expect(sourceOfMissing(id, col).text, isNotEmpty);
      expect(sourceOfMissing(id, col).text, isNot(contains('null')));
    }
    final cloud = sourceOfMissing('px_hat_storm', col);
    expect(cloud.progress, '0 of 250');
    expect(sourceOfMissing('px_item_secretshuttle', col).goal, isNull);
  });

  test('every room has a picture', () {
    for (final c in allBackgroundCosmetics) {
      final art = denImageAsset(c.id);
      expect(art, isNotNull, reason: c.id);
      expect(File(art!).existsSync(), isTrue, reason: art);
    }
  });

  test('counts match the real unlock rules', () async {
    final bundles = <String>{};
    Future<void> compare(CollectionProvider col, String why) async {
      for (final a in AllAchievements.all) {
        final p = progressFor(a.id, col);
        if (p != null) {
          expect(svc.state.earnedIds.contains(a.id), p.have >= p.goal,
              reason: '${a.id}, $why');
        }
      }
      for (final b in AllBundles.all) {
        final p = progressFor(b.id, col);
        if (p != null && p.have >= p.goal) bundles.add(b.id);
      }
      expect(LootService.instance.pendingBundles.map((b) => b.id).toSet(),
          bundles, reason: why);
    }

    for (final theme in ['Castle', 'Star Wars', 'Ultimate Collector Series',
        'Icons', 'Technic', 'Harry Potter', 'Botanical Collection',
        'Speed Champions', 'NINJAGO', 'Winter Village', 'Ideas']) {
      for (var n = 0; n <= 10; n++) {
        await svc.updateState(AvatarState.defaults);
        await compare(await collection(n, theme), '$n x $theme');
      }
    }
    for (final n in [24, 25, 49, 50, 99, 100, 249, 250]) {
      await svc.updateState(AvatarState.defaults);
      await compare(await collection(n, 'City'), '$n sets');
    }
    for (final v in [999.0, 1000.0, 4999.0, 5000.0, 9999.0, 10000.0,
        24999.0, 25000.0, 49999.0, 50000.0]) {
      await svc.updateState(AvatarState.defaults);
      await compare(await collection(1, 'City', price: v), '\$$v');
    }
  });

  Future<void> open(WidgetTester t, {Size size = const Size(400, 850),
      double text = 1}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    await t.pumpWidget(ChangeNotifierProvider(
        create: (_) => CollectionProvider(),
        child: const MaterialApp(home: AvatarEditorScreen())));
    await t.pump();
  }

  testWidgets('trying on is not saved; wearing and undo are', (t) async {
    await svc.updateState(AvatarState.defaults.copyWith(unlockedIds: {
      ...AvatarState.starterIds, 'px_hat_beanie', 'px_hat_redcap'}));
    await open(t);
    expect(find.text('No hat'), findsOneWidget);
    expect(find.text('2 of 24'), findsOneWidget);

    await t.tap(find.bySemanticsLabel('Beanie'));
    await t.pump();
    expect(svc.state.hatId, 'px_hat_beanie');

    final missing = find.bySemanticsLabel('Bucket Hat, not found yet');
    await t.ensureVisible(missing);
    await t.pump();
    await t.tap(missing);
    await t.pump();
    expect(find.text('Trying on'), findsOneWidget);
    expect(find.text('Bucket Hat'), findsOneWidget);
    expect(svc.state.hatId, 'px_hat_beanie');

    await t.tap(missing); // again: off
    await t.pump();
    expect(find.text('Trying on'), findsNothing);

    for (var i = 0; i < 3; i++) {
      await t.tap(find.byTooltip('Undo'));
      await t.pump();
    }
    expect(svc.state.hatId, isNull);
    expect(svc.state.unlockedIds, contains('px_hat_redcap'));
  });

  testWidgets('aura charms are drawn behind the avatar, other items in front',
      (t) async {
    for (final (id, behind) in [('px_item_quest_energy', true),
        ('px_item_quest_pokebolt', true), ('px_item_quest_pokball', false),
        ('px_item_quest_bags', false), ('px_item_toolbox', false)]) {
      final state = AvatarState.defaults.copyWith(itemId: id);
      // Den style: the floor item is drawn apart, but an aura stays with them.
      for (final inline in [true, if (behind) false]) {
        await t.pumpWidget(MaterialApp(home: Center(child: AvatarWidget(
            state: state, size: 200, showGroundAccessory: inline))));
        final drawn = [for (final w in t.widgetList<Image>(find.byType(Image)))
          (w.image as AssetImage).assetName];
        final item = drawn.indexOf(pixelCosmeticsById[id]!.assetPath);
        expect(item, behind ? 0 : drawn.length - 1, reason: id);
      }
      expect(groundAccessoryOf(state) == null, behind, reason: id);
    }
  });

  testWidgets('a secret stays secret', (t) async {
    await svc.updateState(AvatarState.defaults);
    await open(t);
    await t.tap(find.bySemanticsLabel('Item: none'));
    await t.pump();
    final secret = find.bySemanticsLabel('Secret item, not found yet')
        .hitTestable();
    for (var i = 0; i < 20 && secret.evaluate().isEmpty; i++) {
      await t.drag(find.byType(CustomScrollView), const Offset(0, -150));
      await t.pump();
    }
    await t.tap(secret.first);
    await t.pump();
    expect(find.text('???'), findsOneWidget);
    expect(find.text('Rocket'), findsNothing);
    expect(find.text('Trying on'), findsNothing);
  });

  for (final size in const [Size(320, 560), Size(400, 850), Size(750, 832),
      Size(850, 400)]) {
    for (final text in [1.0, 1.5]) {
      testWidgets('fits $size, text x$text', (t) async {
        await svc.updateState(AvatarState.defaults);
        await open(t, size: size, text: text);
        for (final s in ['Top', 'Legs', 'Head', 'Item', 'Room']) {
          final tile = find.bySemanticsLabel(RegExp('^$s: '));
          await t.ensureVisible(tile);
          await t.pump();
          await t.tap(tile);
          await t.pump();
          expect(t.takeException(), isNull, reason: s);
        }
      });
    }
  }
}
