// lib/models/checker_part.dart
//
// A set's piece list for the Parts Checker, built from Rebrickable's parts
// rows. `id` is "{partNum}__{colorId}"; PartCheckService saves progress
// against it, so it must not change.
//
// `qty` includes the spares LEGO puts in the box, unlike the Parts Merger.

class CheckerSetInfo {
  final String num;
  final String name;
  final int? year;
  final int? numParts;
  final String? imgUrl;

  const CheckerSetInfo({
    required this.num,
    required this.name,
    this.year,
    this.numParts,
    this.imgUrl,
  });
}

class CheckerPart {
  final String id; // "{partNum}__{colorId}"
  final String partNum;
  final String name;
  final String color;
  final String? colorHex;
  final int qty; // needed (spares included, see note above)
  final String? imgUrl;

  const CheckerPart({
    required this.id,
    required this.partNum,
    required this.name,
    required this.color,
    this.colorHex,
    required this.qty,
    this.imgUrl,
  });
}

/// One entry per part and color, quantities added up.
List<CheckerPart> checkerPartsFrom(List<Map<String, dynamic>> rows) {
  final qty = <String, int>{};
  final first = <String, Map<String, dynamic>>{};
  for (final r in rows) {
    final id = '${r['part']['part_num']}__${r['color']['id']}';
    qty[id] = (qty[id] ?? 0) + (r['quantity'] as int);
    first[id] ??= r;
  }
  return [
    for (final MapEntry(key: id, value: r) in first.entries)
      CheckerPart(
        id: id,
        partNum: r['part']['part_num'] as String,
        name: r['part']['name'] as String? ?? '',
        color: r['color']['name'] as String? ?? '',
        colorHex: r['color']['rgb'] == null ? null : '#${r['color']['rgb']}',
        qty: qty[id]!,
        imgUrl: r['part']['part_img_url'] as String?,
      ),
  ];
}

enum CheckerPartStatus { complete, partial, missing }

CheckerPartStatus checkerPartStatus(int have, int need) {
  if (have >= need) return CheckerPartStatus.complete;
  if (have > 0) return CheckerPartStatus.partial;
  return CheckerPartStatus.missing;
}
