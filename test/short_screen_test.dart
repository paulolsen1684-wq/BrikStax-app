// Sheets must not run off the bottom of short screens (a Fold in landscape,
// split screen) or with larger text.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:brikstax/screens/scanner.dart';

void main() {
  for (final h in [480.0, 600.0, 750.0, 832.0]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('retail check fits ${h.toInt()} tall, text x$scale',
          (t) async {
        t.view.physicalSize = Size(750, h);
        t.view.devicePixelRatio = 1;
        t.view.padding = const FakeViewPadding(top: 30, bottom: 24);
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearAllTestValues);
        late BuildContext c;
        await t.pumpWidget(MaterialApp(home: Scaffold(
            body: Builder(builder: (x) { c = x; return const SizedBox(); }))));
        showModalBottomSheet<void>(
          context: c,
          isScrollControlled: true,
          builder: (_) => const RetailCheckSheet(setNum: '10497',
              setName: 'Galaxy Explorer', retail: 99.99, ebayPrice: 120),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);

        final again = find.text('Scan another');
        await t.ensureVisible(again);
        await t.pumpAndSettle();
        await t.tap(again);
        await t.pumpAndSettle();
        expect(find.byType(RetailCheckSheet), findsNothing);
      });
    }
  }
}
