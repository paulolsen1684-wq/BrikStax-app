// lib/screens/pick_look_screen.dart
//
// The new player's "Pick your look" step: four random common outfits, keep
// two, then choose which to wear. Mockup: docs/redesign/new_player/pick_two.png.
import 'package:flutter/material.dart';
import '../modules/avatar/data/pixel_cosmetics.dart';
import '../modules/avatar/services/achievement_service.dart';
import '../modules/avatar/widgets/base_avatar_figure.dart';
import '../services/first_steps_service.dart';
import '../theme/app_themes.dart';
import '../theme/tokens.dart';
import '../widgets/market.dart';

class PickLookScreen extends StatefulWidget {
  const PickLookScreen({super.key});
  @override State<PickLookScreen> createState() => _PickLookScreenState();
}

class _PickLookScreenState extends State<PickLookScreen> {
  static const _count = FirstStepsService.outfitsKept;
  final _svc = FirstStepsService.instance;
  late final _deal = _svc.deal();
  final _picked = <Outfit>[];
  bool _kept = false, _busy = false;
  int _wear = 0;

  void _tap(Outfit o) => setState(() {
    if (_picked.remove(o)) return;
    // A third tap swaps out the oldest choice.
    if (_picked.length == _count) _picked.removeAt(0);
    _picked.add(o);
  });

  Future<void> _keep() async {
    if (_busy) return;
    setState(() => _busy = true);
    await _svc.keep(_picked);
    if (mounted) setState(() { _busy = false; _kept = true; });
  }

  Future<void> _wearIt() async {
    if (_busy) return;
    _busy = true;
    final a = AchievementService.instance, o = _picked[_wear];
    await a.updateState(a.state.copyWith(
        hatId: o.hat, torsoId: o.torso, legsId: o.legs));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bt = context.bt;
    final ready = _picked.length == _count;
    return Scaffold(
      backgroundColor: bt.surface,
      body: Column(children: [
        MarketTopBar(_kept ? 'Looking good' : 'Pick two outfits'),
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.all(BrikSpace.lg),
          child: _narrow(Column(
              crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(_kept ? 'Mix the pieces any time in your Den.'
                : 'Yours to keep, hats and all. You can find more later.',
                style: BrikType.ui(size: 15, color: bt.tx2, height: 1.4)),
            const SizedBox(height: BrikSpace.lg),
            ..._kept ? _wearing(bt) : _choices(bt),
          ])),
        )),
        SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(BrikSpace.lg, BrikSpace.sm,
              BrikSpace.lg, BrikSpace.lg),
          child: _narrow(FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: bt.primary, foregroundColor: bt.onPrimary,
                disabledBackgroundColor: bt.surface2,
                disabledForegroundColor: bt.tx2,
                minimumSize: const Size.fromHeight(52),
                textStyle: BrikType.ui(size: 16, weight: FontWeight.w700),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(BrikRadius.control))),
            onPressed: _kept ? _wearIt : ready && !_busy ? _keep : null,
            child: Text(_kept ? 'Wear it'
                : ready ? 'Keep these two' : 'Pick two'),
          )),
        )),
      ]),
    );
  }

  Widget _narrow(Widget child) => Align(
      alignment: Alignment.topCenter, heightFactor: 1,
      child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440), child: child));

  List<Widget> _choices(BrikStaxColors bt) => [
    for (var i = 0; i < _deal.length; i += 2) ...[
      if (i > 0) const SizedBox(height: BrikSpace.md),
      Row(children: [
        Expanded(child: _tile(bt, _deal[i])),
        const SizedBox(width: BrikSpace.md),
        Expanded(child: _tile(bt, _deal[i + 1])),
      ]),
    ],
  ];

  List<Widget> _wearing(BrikStaxColors bt) => [
    Container(height: 380, decoration: _stage(bt, false),
        padding: const EdgeInsets.all(BrikSpace.xl),
        child: Center(child: _figure(_picked[_wear]))),
    const SizedBox(height: BrikSpace.md),
    SegmentedPills(
        values: [for (var i = 0; i < _count; i++) i],
        label: (i) => 'Outfit ${i + 1}', selected: _wear, onChanged: (i) => setState(() => _wear = i)),
  ];

  BoxDecoration _stage(BrikStaxColors bt, bool on) => bt.card().copyWith(
    gradient: RadialGradient(radius: .75,
        colors: [bt.surfaceElevated, bt.cardBg]),
    border: Border.all(color: on ? bt.primary : bt.cardBorder,
        width: on ? 2 : 1),
  );

  Widget _tile(BrikStaxColors bt, Outfit o) {
    final on = _picked.contains(o);
    return Semantics(
      button: true, selected: on, excludeSemantics: true,
      onTap: () => _tap(o),
      label: [o.hat, o.torso, o.legs]
          .map((id) => pixelCosmeticsById[id]?.name).join(', '),
      child: GestureDetector(
        onTap: () => _tap(o),
        child: Container(
          height: 232, decoration: _stage(bt, on),
          child: Stack(children: [
            Positioned.fill(child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Center(child: _figure(o)))),
            if (on) Positioned(right: 8, top: 8, child: Container(
              width: 24, height: 24,
              decoration: BoxDecoration(
                  color: bt.primary, shape: BoxShape.circle),
              child: Icon(Icons.check_rounded, size: 16, color: bt.onPrimary),
            )),
          ]),
        ),
      ),
    );
  }

  Widget _figure(Outfit o) => BaseAvatarFigure.of(
      headId: AchievementService.instance.state.headId ?? 'px_head_01',
      hatId: o.hat, torsoId: o.torso, legsId: o.legs) ?? const SizedBox();
}
