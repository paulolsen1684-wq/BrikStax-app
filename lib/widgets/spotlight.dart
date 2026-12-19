// lib/widgets/spotlight.dart — beam of light over a round stand. Used by the
// Showcase share card and the reward screens.
import 'package:flutter/material.dart';

class SpotlightPainter extends CustomPainter {
  final double standY; // top edge of the stand
  final bool pedestal;
  final bool beam;
  final double standWidth;
  final Color ring;
  const SpotlightPainter(this.standY, {this.pedestal = true, this.beam = true,
      this.standWidth = 304, this.ring = const Color(0xFFF5B942)});

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.width / 2, floor = standY + 30;
    if (beam) {
      final path = Path()
        ..moveTo(mid - 46, -30)..lineTo(mid + 46, -30)
        ..lineTo(mid + 190, floor)..lineTo(mid - 190, floor)
        ..close();
      canvas.drawPath(path, Paint()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7)
        ..shader = const LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0x2AFFE6A6), Color(0x00FFE6A6)],
        ).createShader(Rect.fromLTWH(0, -30, size.width, floor + 30)));
    }
    if (!pedestal) return;
    final top = Rect.fromLTWH(mid - standWidth / 2, standY,
        standWidth, standWidth * .19);
    canvas.drawOval(top.shift(const Offset(0, 13)),
        Paint()..color = ring.withValues(alpha: .4));
    canvas.drawOval(top.shift(const Offset(0, 11.5)),
        Paint()..color = const Color(0xFF0D131A));
    canvas.drawOval(top, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xFF2B3747), Color(0xFF141B24)],
    ).createShader(top));
  }

  @override
  bool shouldRepaint(SpotlightPainter o) => o.standY != standY ||
      o.pedestal != pedestal || o.beam != beam ||
      o.standWidth != standWidth || o.ring != ring;
}
