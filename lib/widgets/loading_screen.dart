// lib/widgets/loading_screen.dart — what shows while the app starts: the
// logo's blocks drop from the top and stack into the B, then the last one
// turns green. The phone's own splash is plain slate in the same color, so
// the two join up. Loading runs meanwhile; the app fades in when both are done.
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_themes.dart';
import 'share/brand_mark.dart';

class LoadingGate extends StatefulWidget {
  final Future<void> ready; // must not fail: see main.dart
  final WidgetBuilder builder;
  const LoadingGate({super.key, required this.ready, required this.builder});
  @override State<LoadingGate> createState() => _LoadingGateState();
}

class _LoadingGateState extends State<LoadingGate> {
  bool _loaded = false, _built = false;
  bool _fading = false, _gone = false;

  @override
  void initState() {
    super.initState();
    widget.ready.then((_) {
      _loaded = true;
      _next();
    });
  }

  /// The app's first frame is slow to draw, so it is drawn under the logo, and
  /// only then does the logo fade. Crossfading the two flashed black.
  void _next() {
    if (!mounted || !_loaded || !_built) return;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _fading = true);
    });
  }

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(fit: StackFit.expand, children: [
          if (_loaded && _built)
            KeyedSubtree(key: const ValueKey('app'),
                child: Builder(builder: widget.builder)),
          if (!_gone)
            IgnorePointer(key: const ValueKey('logo'), child: AnimatedOpacity(
              opacity: _fading ? 0 : 1,
              duration: const Duration(milliseconds: 260),
              onEnd: () => setState(() => _gone = true),
              child: FallingLogo(onBuilt: () {
                _built = true;
                _next();
              }),
            )),
        ]),
      );
}

class FallingLogo extends StatefulWidget {
  final VoidCallback onBuilt;
  const FallingLogo({super.key, required this.onBuilt});
  @override State<FallingLogo> createState() => _FallingLogoState();
}

class _FallingLogoState extends State<FallingLogo>
    with TickerProviderStateMixin {
  late final _drop = AnimationController(vsync: this,
      duration: const Duration(milliseconds: _LogoPainter.total));
  // Only seen when loading outlasts the drop, so the screen never looks stuck.
  late final _wait = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 900));

  @override
  void initState() {
    super.initState();
    if (WidgetsBinding.instance.platformDispatcher.accessibilityFeatures
        .disableAnimations) {
      _drop.value = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) => _done());
    } else {
      _drop.forward().whenComplete(_done);
    }
  }

  void _done() {
    if (!mounted) return;
    widget.onBuilt();
    _wait.repeat(reverse: true);
  }

  @override
  void dispose() {
    _drop.dispose();
    _wait.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'BrikStax is loading',
        child: ColoredBox(
          color: BrikColors.slate.surface,
          child: CustomPaint(size: Size.infinite,
              painter: _LogoPainter(_drop, _wait)),
        ),
      );
}

class _LogoPainter extends CustomPainter {
  final Animation<double> drop, wait;
  _LogoPainter(this.drop, this.wait)
      : super(repaint: Listenable.merge([drop, wait]));

  static const _fall = 360, _gap = 75, _settle = 130, _green = 240;
  static const total = _fall + _gap * 9 + _settle + _green; // ms

  // Bottom row first, so every block lands on something.
  static const _order = [8, 9, 6, 7, 4, 5, 2, 3, 0, 1];

  @override
  void paint(Canvas canvas, Size size) {
    const c = BrikColors.slate;
    final scale = 120 / BrikStaxBlocks.h;
    canvas.translate((size.width - BrikStaxBlocks.w * scale) / 2,
        (size.height - 120) / 2);
    canvas.scale(scale);
    final above = (size.height + 120) / 2 / scale + 62; // clear of the top edge
    final now = drop.value * total;
    final turn = ((now - (total - _green)) / _green).clamp(0.0, 1.0);

    for (final (i, block) in _order.indexed) {
      final t = (now - i * _gap) / _fall;
      if (t <= 0) continue;
      var y = 0.0;
      if (t < 1) {
        y = -above * (1 - t * t); // falls faster and faster
      } else {
        final s = (t - 1) * _fall / _settle; // one small hop on landing
        if (s < 1) y = -math.sin(s * math.pi) * 9;
      }
      canvas.save();
      canvas.translate(0, y);
      var color = c.primary;
      if (block == BrikStaxBlocks.gain) {
        color = Color.lerp(c.primary, c.positive, turn)!;
        if (wait.value > 0) {
          color = Color.lerp(color, Colors.white, wait.value * .3)!;
        }
        final r = BrikStaxBlocks.rect(block).center;
        final pop = 1 + math.sin(turn * math.pi) * .14;
        canvas.translate(r.dx, r.dy);
        canvas.scale(pop);
        canvas.translate(-r.dx, -r.dy);
      }
      BrikStaxBlocks.paint(canvas, block, color);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.drop != drop || old.wait != wait;
}
