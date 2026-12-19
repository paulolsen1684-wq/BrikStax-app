// Rewards must arrive however sets got into the collection, and each bundle
// must hand over its pieces exactly once. No database here: the services
// keep working in memory when storage is unavailable.
import 'package:brikstax/modules/avatar/data/bundles.dart';
import 'package:brikstax/modules/avatar/services/achievement_service.dart';
import 'package:brikstax/modules/avatar/services/loot_service.dart';
import 'package:brikstax/providers/collection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('restoring a backup earns achievements and hands over bundles once',
      () async {
    final col = CollectionProvider();
    final avatar = AchievementService.instance, loot = LootService.instance;
    expect(loot.pendingBundles, isEmpty);

    await col.importJson([
      for (var i = 0; i < 12; i++)
        {
          'id': 'set$i', 'num': '${75000 + i}', 'name': 'Set $i',
          'status': 'sealed', 'theme': 'Star Wars', 'qty': 1,
          'addedAt': '2026-01-01T00:00:00.000',
        },
    ]);
    await pumpEventQueue();

    expect(col.count, 12);
    expect(avatar.state.earnedIds,
        containsAll(['first_set', 'sets_10', 'sealed_5', 'theme_starwars']));

    final ids = loot.pendingBundles.map((b) => b.id).toList();
    expect(ids, containsAll(['bundle_xwing', 'bundle_city']));

    final bundle = AllBundles.byId['bundle_xwing']!;
    await Future.wait([
      loot.unlockBundle(bundle.id),
      loot.unlockBundle(bundle.id), // a double tap
    ]);
    expect(avatar.state.unlockedIds, containsAll(bundle.cosmeticIds));
    expect(loot.pendingBundles.map((b) => b.id), isNot(contains(bundle.id)));

    final briks = loot.briks;
    await loot.equipBundle(bundle.id);
    expect(loot.briks, briks, reason: 'already granted, must not pay again');

    await loot.resetBundleGrants(); // dev mode turned off
    expect(loot.pendingBundles.map((b) => b.id), contains(bundle.id));
  });
}
