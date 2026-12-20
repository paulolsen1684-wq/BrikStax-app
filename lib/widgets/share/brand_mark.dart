// lib/widgets/share/brand_mark.dart — the Stacked B logo, drawn in code so it
// is sharp at any size and follows the theme. The same numbers are in
// docs/brand/export.html, which makes the app icons -- keep them in step.
import 'package:flutter/material.dart';

/// The logo's ten blocks, top row first, on a 268 x 338 canvas.
abstract final class BrikStaxBlocks {
  static const w = 268.0, h = 338.0;
  static const gain = 7; // the green one
  static const count = 10;

  // x, y, width, top-right radius, bottom-right radius
  static const _blocks = [
    (0.0, 0.0, 132.0, 9.0, 9.0), (140.0, 0.0, 90.0, 34.0, 9.0),
    (0.0, 69.0, 88.0, 9.0, 9.0), (164.0, 69.0, 88.0, 9.0, 9.0),
    (0.0, 138.0, 96.0, 9.0, 9.0), (104.0, 138.0, 128.0, 9.0, 9.0),
    (0.0, 207.0, 88.0, 9.0, 9.0), (180.0, 207.0, 88.0, 9.0, 9.0),
    (0.0, 276.0, 150.0, 9.0, 9.0), (158.0, 276.0, 94.0, 9.0, 34.0),
  ];

  static Rect rect(int i) =>
      Rect.fromLTWH(_blocks[i].$1, _blocks[i].$2, _blocks[i].$3, 62);

  static void paint(Canvas canvas, int i, Color color) {
    const r = Radius.circular(9);
    canvas.drawRRect(RRect.fromRectAndCorners(rect(i), topLeft: r,
            bottomLeft: r, topRight: Radius.circular(_blocks[i].$4),
            bottomRight: Radius.circular(_blocks[i].$5)),
        Paint()..color = color);
  }
}

class BrikStaxMark extends StatelessWidget {
  final double size; // height; a little narrower than tall
  final Color color, accent; // the stack, and its one "gain" block
  const BrikStaxMark({super.key, this.size = 30, required this.color,
      required this.accent});

  @override
  Widget build(BuildContext context) => CustomPaint(
      size: Size(size * BrikStaxBlocks.w / BrikStaxBlocks.h, size),
      painter: _MarkPainter(color, accent));
}

class _MarkPainter extends CustomPainter {
  final Color color, accent;
  const _MarkPainter(this.color, this.accent);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.height / BrikStaxBlocks.h);
    for (var i = 0; i < BrikStaxBlocks.count; i++) {
      BrikStaxBlocks.paint(canvas, i,
          i == BrikStaxBlocks.gain ? accent : color);
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.color != color || old.accent != accent;
}
