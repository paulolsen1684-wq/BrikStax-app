// Lays out the collection and Den share cards in both formats, full and empty;
// an overflow or exception fails the test.
import 'package:brikstax/models/lego_set.dart';
import 'package:brikstax/providers/collection.dart';
import 'package:brikstax/theme/app_themes.dart';
import 'package:brikstax/widgets/share/collection_card.dart';
import 'package:brikstax/widgets/share/den_card.dart';
import 'package:brikstax/widgets/share/photo_backdrop.dart';
import 'package:brikstax/widgets/share/share_studio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  final sets = [
    for (final (i, theme) in ['Star Wars', 'Icons', 'Speed Champions',
        'Creator Expert', 'Friends'].indexed)
      LegoSet(id: '$i', num: '$i', addedAt: DateTime(2026), theme: theme,
          name: 'A Very Long Set Name That Needs More Than One Line',
          paid: 10, ebaySealed: 12345.0 * (i + 1)),
  ];

  for (final format in ShareFormat.values) {
    final options = ShareOptions(format, true, null);
    final cards = <String, Widget>{
      'full': CollectionShareCard(sets: sets, options: options,
          label: 'My Ultimate Collector Series sets'),
      'no themes': CollectionShareCard(options: options,
          label: 'My Ultimate Collector Series sets',
          sets: [for (final s in sets) LegoSet(id: s.id, num: s.num,
              addedAt: s.addedAt, name: s.name, paid: 10,
              ebaySealed: s.ebaySealed)]),
      'bare': CollectionShareCard(options: options,
          sets: [LegoSet(id: 'x', num: '1', addedAt: DateTime(2026))]),
      for (final style in DenCardStyle.values)
        style.name: DenShareCard(style: style, col: CollectionProvider(),
            options: options),
    };
    for (final MapEntry(key: name, value: card) in cards.entries) {
      testWidgets('$name ${format.name}', (t) async {
        t.view.physicalSize = const Size(800, 1400);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(MaterialApp(
          theme: ThemeData(extensions: const [BrikColors.slate]),
          home: Center(child: SizedBox(width: 360, height: format.height,
              child: card)),
        ));
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
