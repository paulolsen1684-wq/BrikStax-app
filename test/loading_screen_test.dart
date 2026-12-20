// The app must appear once loading AND the logo are done, whichever is last.
import 'dart:async';
import 'package:brikstax/widgets/loading_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final slow in [false, true]) {
    testWidgets(slow ? 'waits for slow loading' : 'finishes the logo first',
        (t) async {
      final ready = Completer<void>();
      await t.pumpWidget(LoadingGate(ready: ready.future,
          builder: (_) => const Text('app')));
      if (!slow) ready.complete();
      await t.pump(const Duration(milliseconds: 600)); // blocks still falling
      expect(find.text('app'), findsNothing);
      await t.pump(const Duration(seconds: 2));
      await t.pump();
      if (slow) {
        expect(find.text('app'), findsNothing);
        await t.pump(const Duration(seconds: 20));
        ready.complete();
        await t.pump();
        await t.pump();
      }
      // The app is there before the logo starts to fade: no black in between.
      expect(find.text('app'), findsOneWidget);
      expect(find.byType(FallingLogo), findsOneWidget);
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      await t.pump();
      expect(find.text('app'), findsOneWidget);
      expect(find.byType(FallingLogo), findsNothing);
      await t.pumpWidget(const SizedBox());
    });
  }
}
