// lib/widgets/share/set_cards.dart — the three Concept 2 set share cards
// (2026-12-19, mockup: docs/redesign/share_mockup_sets.png).
//
// Every card is laid out on a fixed canvas 360 wide (Story 640 tall, Post
// 450), so capturing at pixelRatio 3 gives exactly 1080x1920 / 1080x1350.
// Colors come from the slate palette directly: an exported image should look
// the same whatever theme the sender uses.
//
// Only real data is drawn. The Ticker line starts at what was paid, passes
// through the set's own saved price checks and ends at today's value, so it
// always agrees with the headline; with no saved checks it is a straight line.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../models/lego_set.dart';
import '../../screens/market_dashboard.dart' show fmtCount, fmtMoney;
import '../../theme/app_themes.dart';
import '../../theme/tokens.dart';
import '../market.dart';
import '../set_image.dart';
import 'brand_mark.dart';
import 'photo_backdrop.dart';

enum SetCardStyle {
  ticker('Ticker'),
  showcase('Showcase'),
  collector('Card');

  final String label;
  const SetCardStyle(this.label);
}

const _c = BrikColors.slate;

class SetShareCard extends StatelessWidget {
  static const double width = 360;
  static double heightFor(ShareFormat f) => f == ShareFormat.story ? 640 : 450;

  final SetCardStyle style;
  final ShareFormat format;
  final LegoSet set;
  final bool showDollars;
  final SetArt? art;
  final File? photo;
  const SetShareCard({super.key, required this.style, required this.format,
      required this.set, required this.showDollars, this.art, this.photo});

  bool get _story => format == ShareFormat.story;

  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
        child: SizedBox(
          width: width, height: heightFor(format),
          child: ClipRect(child: switch (style) {
            SetCardStyle.ticker    => _ticker(),
            SetCardStyle.showcase  => _showcase(),
            SetCardStyle.collector => _collector(),
          }),
        ),
      );

  // ── Facts ─────────────────────────────────────────────────────────────────

  String? get _gain {
    final r = set.roi;
    return r == null ? null : '${r >= 0 ? '+' : ''}${r.round()}%';
  }

  Color get _gainColor => _c.delta(set.roi ?? 0);

  String get _condition => set.status == 'sealed' ? 'Sealed' : 'Opened';

  String? get _pieces =>
      set.pieces == null ? null : fmtCount(set.pieces!);

  /// "$120 paid, $190 now" -- null when hidden or nothing is known.
  String? get _dollars {
    if (!showDollars) return null;
    final paid = set.effectivePaid, now = set.ebayAvg;
    final parts = [
      if (paid != null) '${fmtMoney(paid)} paid',
      if (now != null) '${fmtMoney(now)} now',
    ];
    return parts.isEmpty ? null : parts.join(', ');
  }

  String get _lifeLine => set.isRetired
      ? (set.exitDate != null ? 'retired ${set.exitDate!.year}' : 'retired')
      : (set.year != null ? 'released ${set.year}' : '');

  List<double> get _line {
    final start = set.effectivePaid, end = set.ebayAvg;
    if (set.roi == null || start == null || end == null) return const [];
    // Follow whichever condition the value itself came from.
    final sealed = (set.status == 'sealed') != set.ebayAvgIsFallback;
    final checks = (sealed ? set.phSealed : set.phOpen)
        .map((p) => p.avg).whereType<double>().toList();
    if (checks.isNotEmpty && checks.last == end) checks.removeLast();
    return [start, ...checks, end];
  }

  // ── A. Ticker ─────────────────────────────────────────────────────────────

  Widget _ticker() {
    final line = _line;
    final chartH = _story ? 270.0 : 150.0;
    final artW = _story ? 200.0 : 150.0;
    final artH = _story ? 190.0 : 118.0;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        stops: const [.46, 1],
        colors: [_c.surface, Color.lerp(_c.surface, _gainColor, .1)!],
      )),
      child: Stack(children: [
        if (line.length > 1)
          Positioned(left: 0, right: 0, bottom: 0, height: chartH + 48,
              child: CustomPaint(painter: _LinePainter(line, _gainColor))),
        Positioned(left: 18, bottom: 52, width: artW, height: artH,
            child: photo != null
                ? _Photo(photo!, radius: 14)
                : _Art(art, alignment: Alignment.bottomLeft)),
        Positioned(left: 24, right: 24, top: 24, child: Row(children: [
          const _Brand(),
          const Spacer(),
          ConditionTag(set.status),
        ])),
        Positioned(left: 24, right: 24, top: _story ? 84 : 66,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(set.name, maxLines: _story ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: BrikType.ui(size: 23, color: _c.tx,
                    weight: FontWeight.w700, height: 1.15)),
            const SizedBox(height: 4),
            Text(['Set ${set.num}', _lifeLine].where((s) => s.isNotEmpty).join(', '),
                style: BrikType.num(size: 14, color: _c.tx2,
                    weight: FontWeight.w500)),
            SizedBox(height: _story ? 22 : 8),
            _headline(_gain ?? _pieces ?? _condition,
                _gain == null ? _c.tx : _gainColor, _story ? 98 : 68),
            Text(_gain != null ? 'since I bought it'
                    : _pieces != null ? 'pieces' : 'in my collection',
                style: BrikType.ui(size: 16, color: _c.tx2)),
            if (_dollars != null) ...[
              const SizedBox(height: 4),
              Text(_dollars!, style: BrikType.num(size: 16, color: _c.tx)),
            ],
          ])),
        Positioned(left: 24, bottom: 22, child: Text('Made with BrikStax',
            style: BrikType.ui(size: 13, color: _c.tx2))),
      ]),
    );
  }

  Widget _headline(String text, Color color, double size) => FittedBox(
        fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
        child: Text(text, maxLines: 1,
            style: BrikType.num(size: size, color: color,
                weight: FontWeight.w800)
                .copyWith(height: 1.1, letterSpacing: -size * .05)),
      );

  // ── B. Showcase ───────────────────────────────────────────────────────────

  Widget _showcase() {
    final h = heightFor(format);
    final standY = _story ? 402.0 : 252.0; // top edge of the pedestal
    final onStand = photo == null && (art?.cutOut ?? false);
    return Stack(fit: StackFit.expand, children: [
      if (photo != null)
        _Photo(photo!)
      else ...[
        const DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(
          center: Alignment(0, -.12), radius: .95,
          colors: [Color(0xFF3B4B60), Color(0xFF1B2430), Color(0xFF0F141A)],
          stops: [0, .58, 1],
        ))),
        CustomPaint(painter: _SpotlightPainter(standY, pedestal: onStand)),
        if (onStand)
          Positioned(left: 34, right: 34, top: 66, height: standY + 34 - 66,
              child: _Art(art, alignment: Alignment.bottomCenter))
        else
          Positioned(left: 26, right: 26, top: 70, bottom: 120,
              child: _Art(art)),
      ],
      // Keeps the logo readable over a bright photo.
      if (photo != null)
        Positioned(left: 0, right: 0, top: 0, height: 90,
            child: DecoratedBox(decoration: BoxDecoration(
                gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [_c.surface.withValues(alpha: .8),
              _c.surface.withValues(alpha: 0)],
        )))),
      const Positioned(left: 24, top: 24, child: _Brand()),
      Positioned(left: 0, right: 0, bottom: 0, child: Container(
        constraints: BoxConstraints(maxHeight: h),
        padding: const EdgeInsets.fromLTRB(24, 36, 24, 24),
        decoration: BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          stops: const [0, .4],
          colors: [_c.surface.withValues(alpha: 0),
              _c.surface.withValues(alpha: .93)],
        )),
        child: Column(mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(set.name, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: BrikType.ui(size: 27, color: _c.tx,
                  weight: FontWeight.w800, height: 1.12)
                  .copyWith(letterSpacing: -.5)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: Text(
                _dollars ?? (_pieces == null ? _condition
                    : '$_pieces pieces, ${_condition.toLowerCase()}'),
                style: BrikType.num(size: 14, color: _c.tx2,
                    weight: FontWeight.w500))),
            if (_gain != null)
              Text(_gain!, style: BrikType.num(size: 25, color: _gainColor,
                  weight: FontWeight.w800)),
          ]),
        ]),
      )),
    ]);
  }

  // ── C. Collector card ─────────────────────────────────────────────────────

  Widget _collector() {
    final stats = [
      if (_gain != null) (_gain!, 'Gain', _gainColor),
      (_condition, 'Condition', _c.tx),
      if (_pieces != null) (_pieces!, 'Pieces', _c.tx),
      if (set.isRetired)
        (set.exitDate != null ? '${set.exitDate!.year}' : 'Yes', 'Retired', _c.tx)
      else if (set.year != null)
        ('${set.year}', 'Released', _c.tx),
    ];
    Widget stat((String, String, Color) s) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.$1, maxLines: 1, style: BrikType.num(size: 18, color: s.$3,
                weight: FontWeight.w700)),
            Text(s.$2, style: BrikType.ui(size: 12, color: _c.tx2)),
          ]),
        );
    // Story has room for two by two; Post puts everything on one line.
    final perRow = _story ? 2 : 4;
    return Container(
      color: const Color(0xFF0A0E13),
      padding: EdgeInsets.all(_story ? 18 : 12),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            stops: [0, .3, .55, .8, 1],
            colors: [Color(0xFFFFE6A6), Color(0xFFF5B942), Color(0xFF8A6220),
                Color(0xFFFFDB86), Color(0xFFB9862F)],
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: ColoredBox(color: _c.cardBg, child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 13, 16, 11),
              child: Row(children: [
                Expanded(child: Text(set.name, maxLines: _story ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: BrikType.ui(size: 18, color: _c.tx,
                        weight: FontWeight.w700, height: 1.15))),
                const SizedBox(width: 10),
                Text(set.num, style: BrikType.num(size: 14, color: _c.primary,
                    weight: FontWeight.w700)),
              ]),
            ),
            Expanded(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: photo != null
                    ? _Photo(photo!)
                    : Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: const BoxDecoration(gradient: LinearGradient(
                          begin: Alignment.topCenter, end: Alignment.bottomCenter,
                          colors: [Color(0xFF27506B), Color(0xFF5F95A6)],
                        )),
                        child: _Art(art),
                      ),
              ),
            )),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(children: [
                for (var i = 0; i < stats.length; i += perRow) ...[
                  if (i > 0) const SizedBox(height: 10),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (var j = i; j < i + perRow; j++)
                      if (j < stats.length) stat(stats[j])
                      else if (_story) const Spacer(),
                  ]),
                ],
                if (_dollars != null) ...[
                  const SizedBox(height: 10),
                  Align(alignment: Alignment.centerLeft,
                      child: Text(_dollars!,
                          style: BrikType.num(size: 14, color: _c.tx))),
                ],
              ]),
            ),
            Container(
              color: _c.surfaceElevated,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(children: [
                const _Brand(),
                const Spacer(),
                // Opens the set in BrikStax, see deep_link_service.dart.
                QrImageView(
                  data: 'brikstax://set/${set.num}',
                  size: _story ? 64 : 54,
                  padding: const EdgeInsets.all(5),
                  backgroundColor: Colors.white,
                ),
              ]),
            ),
          ])),
        ),
      ),
    );
  }
}

// ── Pieces ────────────────────────────────────────────────────────────────────

class _Brand extends StatelessWidget {
  const _Brand();
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min,
      children: [
        const BrikStaxMark(size: 23),
        const SizedBox(width: 7),
        Text('BrikStax', style: BrikType.ui(size: 14, color: _c.tx,
            weight: FontWeight.w700)),
      ]);
}

/// The set's product photo, cropped to the model itself.
class _Art extends StatelessWidget {
  final SetArt? art;
  final Alignment alignment;
  const _Art(this.art, {this.alignment = Alignment.center});

  @override
  Widget build(BuildContext context) {
    final a = art;
    if (a == null) return const SizedBox.expand();
    return CustomPaint(size: Size.infinite, painter: _ArtPainter(a, alignment));
  }
}

class _ArtPainter extends CustomPainter {
  final SetArt art;
  final Alignment alignment;
  _ArtPainter(this.art, this.alignment);

  @override
  void paint(Canvas canvas, Size size) {
    final src = art.bounds;
    final fit = applyBoxFit(BoxFit.contain, src.size, size).destination;
    final dst = alignment.inscribe(fit, Offset.zero & size);
    if (!art.cutOut) {
      canvas.clipRRect(RRect.fromRectAndRadius(dst, const Radius.circular(12)));
    }
    canvas.drawImageRect(art.image, src, dst,
        Paint()..filterQuality = FilterQuality.medium);
  }

  @override
  bool shouldRepaint(_ArtPainter o) => o.art != art || o.alignment != alignment;
}

/// The whole photo, never cropped: the leftover space is filled with a
/// blurred copy of it.
class _Photo extends StatelessWidget {
  final File file;
  final double radius;
  const _Photo(this.file, {this.radius = 0});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(fit: StackFit.expand, children: [
          ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18,
                tileMode: TileMode.clamp),
            child: Image.file(file, fit: BoxFit.cover),
          ),
          ColoredBox(color: _c.surface.withValues(alpha: .35)),
          Image.file(file, fit: BoxFit.contain),
        ]),
      );
}

class _LinePainter extends CustomPainter {
  final List<double> v;
  final Color color;
  _LinePainter(this.v, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final lo = v.reduce(math.min), hi = v.reduce(math.max);
    final top = size.height * .08, bottom = size.height * .72;
    Offset pt(int i) => Offset(
        i / (v.length - 1) * (size.width - 26),
        hi == lo ? (top + bottom) / 2
            : bottom - (v[i] - lo) / (hi - lo) * (bottom - top));
    final line = Path()..moveTo(0, pt(0).dy);
    for (var i = 1; i < v.length; i++) {
      line.lineTo(pt(i).dx, pt(i).dy);
    }
    final end = pt(v.length - 1);
    final area = Path.from(line)
      ..lineTo(size.width, end.dy)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(area, Paint()..shader = LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [color.withValues(alpha: .4), color.withValues(alpha: 0)],
    ).createShader(Offset.zero & size));
    canvas.drawPath(line, Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeJoin = StrokeJoin.round);
    canvas.drawCircle(end, 9.5, Paint()..color = _c.surface);
    canvas.drawCircle(end, 7, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_LinePainter o) => true;
}

class _SpotlightPainter extends CustomPainter {
  final double standY;
  final bool pedestal;
  _SpotlightPainter(this.standY, {required this.pedestal});

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.width / 2, floor = standY + 30;
    final beam = Path()
      ..moveTo(mid - 46, -30)..lineTo(mid + 46, -30)
      ..lineTo(mid + 190, floor)..lineTo(mid - 190, floor)
      ..close();
    canvas.drawPath(beam, Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7)
      ..shader = const LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0x2AFFE6A6), Color(0x00FFE6A6)],
      ).createShader(Rect.fromLTWH(0, -30, size.width, floor + 30)));
    if (!pedestal) return;
    final top = Rect.fromLTWH(28, standY, size.width - 56, 58);
    canvas.drawOval(top.shift(const Offset(0, 13)),
        Paint()..color = _c.primary.withValues(alpha: .4));
    canvas.drawOval(top.shift(const Offset(0, 11.5)),
        Paint()..color = const Color(0xFF0D131A));
    canvas.drawOval(top, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xFF2B3747), Color(0xFF141B24)],
    ).createShader(top));
  }

  @override
  bool shouldRepaint(_SpotlightPainter o) =>
      o.standY != standY || o.pedestal != pedestal;
}
