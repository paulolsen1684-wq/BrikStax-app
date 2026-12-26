// lib/modules/avatar/widgets/trophy_art.dart
//
// The Den's trophies and theme badges, drawn from blocks in code. Mockup:
// docs/redesign/den_mockups.html (same numbers).
import 'package:flutter/material.dart';
import '../../../theme/app_themes.dart';

enum TrophyTier {
  none('Locked', Color(0xFF8A99AD)), bronze('Bronze', Color(0xFFD08A4E)),
  silver('Silver', Color(0xFFC5D0DC)), gold('Gold', Color(0xFFFFD24A));

  final String label;
  final Color color;
  const TrophyTier(this.label, this.color);
}

enum TrophyShape { chest, bricks, coin, bars }

typedef _Block = (double x, double y, double w, double h, int tone);

const _stand = <_Block>[(7, 17, 10, 2, 2), (7, 17, 10, 1, 1),
  (4, 19, 16, 3, 1), (4, 19, 16, 1, 0), (4, 21, 16, 1, 2)];

const _shapes = <TrophyShape, List<_Block>>{
  TrophyShape.bricks: [(5, 11, 14, 5, 1), (5, 11, 14, 1, 0), (16, 12, 3, 4, 2),
    (7, 9, 3, 2, 1), (14, 9, 3, 2, 1), (7, 4, 10, 5, 1), (7, 4, 10, 1, 0),
    (15, 5, 2, 4, 2), (8, 2, 3, 2, 1), (13, 2, 3, 2, 1)],
  TrophyShape.chest: [(5, 4, 14, 12, 1), (5, 4, 14, 1, 0), (5, 5, 1, 11, 0),
    (17, 5, 2, 11, 2), (5, 8, 14, 1, 3), (10, 7, 4, 5, 0), (11, 9, 2, 2, 3)],
  TrophyShape.coin: [(8, 2, 8, 14, 1), (6, 4, 12, 10, 1), (5, 6, 14, 6, 1),
    (8, 2, 7, 1, 0), (6, 4, 2, 2, 0), (5, 6, 1, 5, 0), (16, 12, 2, 2, 2),
    (9, 15, 7, 1, 2), (18, 7, 1, 5, 2), (11, 4, 2, 1, 3), (10, 5, 5, 1, 3),
    (9, 6, 2, 2, 3), (10, 8, 4, 1, 3), (13, 9, 2, 2, 3), (9, 11, 5, 1, 3),
    (11, 12, 2, 1, 3)],
  TrophyShape.bars: [(4, 12, 4, 4, 1), (4, 12, 1, 4, 0), (7, 12, 1, 4, 2),
    (10, 8, 4, 8, 1), (10, 8, 1, 8, 0), (13, 8, 1, 8, 2), (16, 3, 4, 13, 1),
    (16, 3, 1, 13, 0), (19, 3, 1, 13, 2)],
};

/// Light, middle, dark, outline.
List<Color> _tones(TrophyTier t, BrikStaxColors bt) => switch (t) {
  TrophyTier.bronze => const [Color(0xFFF3C08E), Color(0xFFD08A4E),
      Color(0xFF9A5A2C), Color(0xFF4A2712)],
  TrophyTier.silver => const [Color(0xFFFFFFFF), Color(0xFFC5D0DC),
      Color(0xFF8593A5), Color(0xFF2E3947)],
  TrophyTier.gold => const [Color(0xFFFFF3B0), Color(0xFFFFD24A),
      Color(0xFFD0942A), Color(0xFF5A3A0C)],
  // Not earned: a faint cut-out in the theme's own greys.
  TrophyTier.none => [for (final a in const [.34, .24, .17, .10])
      Color.alphaBlend(bt.tx2.withValues(alpha: a), bt.cardBg)],
};

class TrophyArt extends StatelessWidget {
  final TrophyShape shape;
  final TrophyTier tier;
  final double size;
  const TrophyArt(this.shape, this.tier, {super.key, this.size = 56});

  @override
  Widget build(BuildContext context) => CustomPaint(
      size: Size.square(size),
      painter: _TrophyPainter(shape, _tones(tier, context.bt)));
}

class _TrophyPainter extends CustomPainter {
  final TrophyShape shape;
  final List<Color> tones;
  const _TrophyPainter(this.shape, this.tones);

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.height / 23; // drawn on a 20 x 23 grid starting at x = 2
    canvas.translate((size.width - 20 * u) / 2 - 2 * u, 0);
    final blocks = [..._shapes[shape]!, ..._stand];
    final paint = Paint()..isAntiAlias = false;
    Rect rect(_Block b, double e) => Rect.fromLTWH((b.$1 - e) * u,
        (b.$2 - e) * u, (b.$3 + 2 * e) * u, (b.$4 + 2 * e) * u);
    for (final b in blocks) {
      canvas.drawRect(rect(b, 1), paint..color = tones[3]);
    }
    for (final b in blocks) {
      canvas.drawRect(rect(b, 0), paint..color = tones[b.$5]);
    }
  }

  @override
  bool shouldRepaint(_TrophyPainter o) =>
      o.shape != shape || o.tones[1] != tones[1] || o.tones[3] != tones[3];
}

/// A theme badge: a hexagon with the theme's icon, grey until earned.
class BadgeArt extends StatelessWidget {
  final IconData icon;
  final Color color;
  final bool earned;
  final double size;
  const BadgeArt(this.icon, this.color, {super.key, required this.earned,
      this.size = 46});

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final c = earned ? color : bt.tx2.withValues(alpha: .45);
    return CustomPaint(
      painter: _HexPainter(earned ? color.withValues(alpha: .2)
          : bt.surfaceElevated, c),
      child: SizedBox.square(dimension: size,
          child: Icon(icon, size: size * .48, color: c)),
    );
  }
}

class _HexPainter extends CustomPainter {
  final Color fill, line;
  const _HexPainter(this.fill, this.line);

  @override
  void paint(Canvas canvas, Size s) {
    final u = s.width / 48;
    final path = Path()..addPolygon([for (final (x, y) in const [(24.0, 3.0),
        (42.0, 13.5), (42.0, 34.5), (24.0, 45.0), (6.0, 34.5), (6.0, 13.5)])
        Offset(x * u, y * u)], true);
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(path, Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * u
      ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_HexPainter o) => o.fill != fill || o.line != line;
}
