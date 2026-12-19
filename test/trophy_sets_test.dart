// The trophy sets: art exists, pieces come only from their trophies, and
// trophies earned before the sets existed still pay out, once.
import 'dart:io';
import 'package:brikstax/modules/avatar/data/achievements.dart';
import 'package:brikstax/modules/avatar/data/pixel_cosmetics.dart';
import 'package:brikstax/modules/avatar/data/trophy_sets.dart';
import 'package:brikstax/modules/avatar/models/avatar_state.dart';
import 'package:brikstax/modules/avatar/services/achievement_service.dart';
import 'package:brikstax/modules/avatar/services/dev_mode.dart';
import 'package:brikstax/modules/avatar/widgets/base_avatar_figure.dart';
import 'package:brikstax/modules/avatar/widgets/pixel_avatar_widget.dart';
import 'package:brikstax/providers/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every piece has art, a catalog entry and a real trophy', () {
    expect(trophyPieceById, hasLength(8));
    for (final MapEntry(key: trophy, value: piece) in trophyPieces.entries) {
      expect(AllAchievements.byId, contains(trophy));
      final c = pixelCosmeticsById[piece.id]!;
      expect(c.isQuestExclusive, isTrue, reason: 'must not drop at random');
      expect(File(c.assetPath).existsSync(), isTrue, reason: c.assetPath);
      final name = c.assetPath.split('thumb_').last.split('.').first;
      for (var i = 0; i < 32; i++) {
        final f = 'assets/avatar_base/${name}_f${'$i'.padLeft(2, '0')}.png';
        expect(File(f).existsSync(), isTrue, reason: f);
      }
    }
  });

  testWidgets('hidden outside dev mode, then granted for old trophies once',
      (t) async {
    final svc = AchievementService.instance, col = CollectionProvider();
    expect(DevMode.instance.isOn, isFalse);
    final wearing = AvatarState.defaults.copyWith(
        torsoId: 'px_torso_storm', hatId: 'px_hat_storm',
        earnedIds: {'sealed_5', 'sealed_10', 'sets_10'});
    await svc.updateState(wearing);
    await svc.check(col);
    expect(svc.pendingPieces, isEmpty);

    Future<void> show() => t.pumpWidget(MaterialApp(home: PixelAvatarWidget(
        size: 200, state: PixelAvatarState(headId: wearing.headId,
            hatId: wearing.hatId, torsoId: wearing.torsoId,
            legsId: wearing.legsId))));
    await show();
    expect(find.byType(BaseAvatarFigure), findsNothing);
    final drawn = t.widgetList<Image>(find.byType(Image))
        .map((i) => (i.image as AssetImage).assetName);
    expect(drawn, isNotEmpty);
    expect(drawn.where((a) => a.contains('storm')), isEmpty);

    await DevMode.instance.toggle(); // unlocks everything...
    await svc.updateState(wearing);  // ...so go back to just the trophies
    await svc.check(col);
    expect(svc.pendingPieces,
        unorderedEquals(['px_legs_neon', 'px_torso_neon', 'px_legs_storm']));
    expect(svc.state.unlockedIds, isNot(contains('px_hat_neon')));
    for (final id in svc.pendingPieces) {
      svc.dismissPiece(id);
    }
    await svc.check(col);
    expect(svc.pendingPieces, isEmpty);

    await show();
    expect(find.byType(BaseAvatarFigure), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
