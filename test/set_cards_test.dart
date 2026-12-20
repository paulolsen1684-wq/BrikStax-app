// Lays out every set share card in both formats with awkward sets; an
// overflow or exception fails the test.
import 'package:brikstax/models/lego_set.dart';
import 'package:brikstax/theme/app_themes.dart';
import 'package:brikstax/widgets/share/photo_backdrop.dart';
import 'package:brikstax/widgets/share/set_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  final added = DateTime(2026);
  final sets = {
    'full': LegoSet(id: '1', num: '10497', addedAt: added,
        name: 'A Very Long Set Name That Needs More Than One Line To Fit',
        pieces: 12345, year: 2022, retired: true, exitDate: DateTime(2024, 12),
        paid: 10, ebaySealed: 1499),
    'loss': LegoSet(id: '2', num: '1', name: 'Loss', addedAt: added,
        paid: 100, ebaySealed: 60, year: 2020),
    'bare': LegoSet(id: '3', num: '2', addedAt: added),
  };
  test('a passed exit date counts as retired', () {
    LegoSet at(DateTime? exit) =>
        LegoSet(id: 'x', num: '1', addedAt: added, exitDate: exit);
    expect(at(DateTime(2024, 12)).isRetired, isTrue);
    expect(at(DateTime(2999)).isRetired, isFalse);
    expect(at(null).isRetired, isFalse);
  });

  for (final e in sets.entries) {
    for (final style in SetCardStyle.values) {
      for (final format in ShareFormat.values) {
        testWidgets('${e.key} ${style.name} ${format.name}', (t) async {
          t.view.physicalSize = const Size(800, 1400);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          await t.pumpWidget(MaterialApp(
            theme: ThemeData(extensions: const [BrikColors.slate]),
            home: Center(child: SizedBox(width: 360, height: format.height,
                child: SetShareCard(style: style, format: format,
                    set: e.value, showDollars: true))),
          ));
          expect(t.getSize(find.byType(SetShareCard)),
              Size(360, format == ShareFormat.story ? 640 : 450));
        });
      }
    }
  }
}
