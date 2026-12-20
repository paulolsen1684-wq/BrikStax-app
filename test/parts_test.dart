// The parts tools add up Rebrickable's rows themselves.
import 'package:brikstax/models/checker_part.dart';
import 'package:brikstax/models/merge_part.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> row(String part, int color, int qty,
        {bool spare = false, List<dynamic>? bl = const ['b1']}) =>
    {'quantity': qty, 'is_spare': spare,
     'part': {'part_num': part, 'name': 'Brick', 'part_img_url': null,
         'external_ids': {if (bl != null) 'BrickLink': bl}},
     'color': {'id': color, 'name': 'Red', 'rgb': 'FF0000', 'external_ids':
         {'BrickLink': {'ext_ids': [color + 100]}}}};

void main() {
  final rows = [row('3001', 4, 2), row('3001', 4, 1, spare: true),
      row('3001', 5, 3), row('3001', 4, 4), row('x', 4, 1, bl: null),
      row('only_spare', 4, 1, spare: true)];

  test('checker adds up each part and color, spares included', () {
    final parts = {for (final p in checkerPartsFrom(rows)) p.id: p};
    expect(parts.keys, ['3001__4', '3001__5', 'x__4', 'only_spare__4']);
    expect((parts['3001__4']!.qty, parts['3001__4']!.colorHex), (7, '#FF0000'));
  });

  test('merger keeps spares apart and only exports known BrickLink ids', () {
    final parts = mergePartsFrom(rows);
    final brick = parts.firstWhere((p) => p.colorId == '4' && p.partNum == '3001');
    expect((brick.qty, brick.spareQty, brick.blPartNum, brick.blColorId),
        (6, 1, 'b1', '104'));
    expect(parts.map((p) => p.partNum), isNot(contains('only_spare')));
    final xml = buildBrickLinkXml(parts);
    expect((xml.itemCount, xml.skipped), (2, 1));
  });
}
