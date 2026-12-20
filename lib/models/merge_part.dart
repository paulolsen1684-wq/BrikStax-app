// lib/models/merge_part.dart
//
// Several sets' piece lists added together, from Rebrickable's parts rows,
// and the BrickLink Wanted List they export to. Official sets only.

class MergedPart {
  final String partNum;
  final String blPartNum; // '' when Rebrickable has no BrickLink mapping
  final String colorId;
  final String blColorId; // '' when unmapped
  final String color;
  final int qty;
  final int spareQty;

  const MergedPart({
    required this.partNum,
    required this.blPartNum,
    required this.colorId,
    required this.blColorId,
    required this.color,
    required this.qty,
    required this.spareQty,
  });

  bool get hasBrickLinkIds => blPartNum.isNotEmpty && blColorId.isNotEmpty;
}

class MergeResult {
  final bool success;
  final List<MergedPart> parts;
  final int setCount;
  final List<String> warnings;
  final String? error; // set only when success is false

  const MergeResult._({
    required this.success,
    required this.parts,
    required this.setCount,
    required this.warnings,
    this.error,
  });

  factory MergeResult.success({
    required List<MergedPart> parts,
    required int setCount,
    required List<String> warnings,
  }) =>
      MergeResult._(
          success: true, parts: parts, setCount: setCount, warnings: warnings);

  factory MergeResult.failure(String error, {List<String> warnings = const []}) =>
      MergeResult._(
          success: false, parts: const [], setCount: 0, warnings: warnings, error: error);
}

/// One entry per part and color, with the spares counted separately.
/// BrickLink numbers parts and colors its own way; Rebrickable lists both,
/// and where it has no match the id stays empty rather than guessed.
List<MergedPart> mergePartsFrom(List<Map<String, dynamic>> rows) {
  final qty = <String, int>{}, spare = <String, int>{};
  final first = <String, Map<String, dynamic>>{};
  for (final r in rows) {
    final id = '${r['part']['part_num']}__${r['color']['id']}';
    final into = r['is_spare'] == true ? spare : qty;
    into[id] = (into[id] ?? 0) + (r['quantity'] as int);
    first[id] ??= r;
  }
  String firstId(dynamic ids) =>
      ids is List && ids.isNotEmpty && ids.first != null ? '${ids.first}' : '';
  return [
    for (final MapEntry(key: id, value: r) in first.entries)
      if (qty[id] != null)
        MergedPart(
          partNum: r['part']['part_num'] as String,
          blPartNum: firstId(r['part']['external_ids']?['BrickLink']),
          colorId: '${r['color']['id']}',
          blColorId:
              firstId(r['color']['external_ids']?['BrickLink']?['ext_ids']),
          color: r['color']['name'] as String? ?? 'Unknown',
          qty: qty[id]!,
          spareQty: spare[id] ?? 0,
        ),
  ]..sort((a, b) => a.partNum.compareTo(b.partNum));
}

// BrickLink's Wanted List upload format -- same schema as
// parts-merger.html's buildBrickLinkXml (confirmed against BrickLink's own
// docs, help.asp?helpID=2567/207): ITEMTYPE/ITEMID/COLOR/MINQTY, no XML
// declaration (BrickLink's uploader rejects one if present). Rows missing a
// BrickLink part or color id are skipped rather than guessed at -- caller
// surfaces `skipped` so the user knows why the count is lower than the
// merged part count, instead of it just quietly being smaller.
({String xml, int itemCount, int skipped}) buildBrickLinkXml(List<MergedPart> parts) {
  final buf = StringBuffer('<INVENTORY>\n');
  var itemCount = 0, skipped = 0;
  for (final p in parts) {
    if (!p.hasBrickLinkIds) {
      skipped++;
      continue;
    }
    itemCount++;
    buf.write('  <ITEM>\n');
    buf.write('    <ITEMTYPE>P</ITEMTYPE>\n');
    buf.write('    <ITEMID>${_xmlEscape(p.blPartNum)}</ITEMID>\n');
    buf.write('    <COLOR>${_xmlEscape(p.blColorId)}</COLOR>\n');
    buf.write('    <MINQTY>${p.qty}</MINQTY>\n');
    buf.write('    <CONDITION>N</CONDITION>\n');
    buf.write('  </ITEM>\n');
  }
  buf.write('</INVENTORY>');
  return (xml: buf.toString(), itemCount: itemCount, skipped: skipped);
}

String _xmlEscape(String s) =>
    s.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');
