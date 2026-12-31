// What Settings > Backup saves and Restore reads: sets, wishlist, minifigs
// and Parts Checker progress. Older versions read only `sets`, so that key
// and its shape stay as they are.
import '../models/minifig.dart';
import '../models/wishlist_item.dart';
import '../providers/collection.dart';
import 'minifig_service.dart';
import 'part_check_service.dart';
import 'wishlist_service.dart';

typedef RestoreCount = ({int sets, int wishlist, int minifigs, int checks});

Future<Map<String, dynamic>> buildBackup(CollectionProvider col) async => {
      'sets': col.exportJson(),
      'wishlist': [for (final w in WishlistService.instance.items) w.toJson()],
      'minifigs': [for (final m in MinifigService.instance.items) m.toJson()],
      'parts': await PartCheckService.instance.exportAll(),
      'v': 'v2',
      'app': 'BrikStax',
      'date': DateTime.now().toIso8601String(),
    };

/// Merges a backup into what's here. Entries it can't read are skipped.
/// Takes a whole backup or just its list of sets.
Future<RestoreCount> restoreBackup(
    CollectionProvider col, dynamic backup) async {
  final map = backup is Map ? backup : {'sets': backup as List};
  List<T> read<T>(String key, T Function(Map<String, dynamic>) parse) {
    final out = <T>[];
    for (final e in map[key] as List? ?? const []) {
      try {
        out.add(parse(Map<String, dynamic>.from(e as Map)));
      } catch (_) {}
    }
    return out;
  }

  final wishes = read('wishlist', WishlistItem.fromJson);
  final figs = read('minifigs', Minifig.fromJson);
  final sets = map['sets'] as List? ?? const [];
  return (
    sets: sets.isEmpty ? 0 : await col.importJson(sets),
    wishlist: await WishlistService.instance.restore(wishes),
    minifigs: await MinifigService.instance.restore(figs),
    checks: await PartCheckService.instance.restore(map['parts']),
  );
}
